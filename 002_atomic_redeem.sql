-- Ya Rate AI — Migration 002: Atomic Redeem RPC with per-user advisory lock, FOR UPDATE,
-- expiry, max_uses, per_user_limit, billion-scale display_credits, and idempotent retry replay.

create or replace function redeem_display_code_atomic(
  p_user_id uuid,
  p_device_id uuid,
  p_code text,
  p_ip_hash text,
  p_idempotency_key uuid
) returns jsonb
language plpgsql
security definer
as $$
declare
  v_existing code_redemptions%rowtype;
  v_code redeem_codes%rowtype;
  v_user_used integer;
  v_device_used integer;
  v_new_balance bigint;
begin
  -- 0. Idempotent retry replay: if this exact idempotency_key already committed, return cached outcome
  select * into v_existing from code_redemptions where idempotency_key = p_idempotency_key;
  if found then
    return jsonb_build_object(
      'ok', true,
      'replayed', true,
      'ledger_type', v_existing.ledger_type,
      'credited', v_existing.credited_amount::text,
      'new_balance', v_existing.balance_after::text
    );
  end if;

  -- 1. Transaction-scoped per-user advisory lock prevents concurrent double-redemption races
  perform pg_advisory_xact_lock(hashtextextended(p_user_id::text, 0));

  -- 2. Lock redeem_codes row FOR UPDATE
  select * into v_code
  from redeem_codes
  where code = upper(trim(p_code))
  for update;

  if not found or not v_code.active then
    insert into audit_logs(user_id, device_id, event_type, severity, metadata, ip_hash)
    values (p_user_id, p_device_id, 'redeem_invalid', 'warn', jsonb_build_object('code', upper(trim(p_code))), p_ip_hash);
    return jsonb_build_object('ok', false, 'error', 'invalid_code');
  end if;

  -- 3. Expiry check
  if v_code.expires_at <= now() then
    insert into audit_logs(user_id, device_id, event_type, severity, metadata, ip_hash)
    values (p_user_id, p_device_id, 'redeem_expired', 'info', jsonb_build_object('code', v_code.code), p_ip_hash);
    return jsonb_build_object('ok', false, 'error', 'expired_code');
  end if;

  -- 4. Global max_uses check
  if v_code.used_count >= v_code.max_redemptions then
    return jsonb_build_object('ok', false, 'error', 'max_uses_reached');
  end if;

  -- 5. Per-user redemption check
  select count(*) into v_user_used
  from code_redemptions
  where redeem_code_id = v_code.id and user_id = p_user_id;
  if v_user_used >= v_code.per_user_limit then
    insert into audit_logs(user_id, device_id, event_type, severity, metadata, ip_hash)
    values (p_user_id, p_device_id, 'redeem_duplicate', 'warn', jsonb_build_object('code', v_code.code), p_ip_hash);
    return jsonb_build_object('ok', false, 'error', 'already_redeemed');
  end if;

  -- 6. Per-device anti-abuse check
  if p_device_id is not null then
    select count(*) into v_device_used
    from code_redemptions
    where redeem_code_id = v_code.id and device_id = p_device_id;
    if v_device_used >= v_code.per_device_limit then
      insert into audit_logs(user_id, device_id, event_type, severity, metadata, ip_hash)
      values (p_user_id, p_device_id, 'redeem_abuse_blocked', 'security', jsonb_build_object('code', v_code.code), p_ip_hash);
      return jsonb_build_object('ok', false, 'error', 'device_limit_reached');
    end if;
  end if;

  -- 7. Ensure wallet row exists and atomically credit BIGINT display_credits OR compute_balance
  insert into user_wallets (user_id) values (p_user_id) on conflict (user_id) do nothing;

  if v_code.ledger_type = 'promo_display' then
    update user_wallets
    set promo_display_balance = promo_display_balance + v_code.credit_amount,
        version = version + 1,
        updated_at = now()
    where user_id = p_user_id
    returning promo_display_balance into v_new_balance;
  else
    update user_wallets
    set compute_balance = compute_balance + v_code.credit_amount,
        version = version + 1,
        updated_at = now()
    where user_id = p_user_id
    returning compute_balance into v_new_balance;
  end if;

  update redeem_codes set used_count = used_count + 1 where id = v_code.id;

  insert into code_redemptions(
    redeem_code_id, user_id, device_id, ip_hash,
    ledger_type, credited_amount, balance_after, idempotency_key
  ) values (
    v_code.id, p_user_id, p_device_id, p_ip_hash,
    v_code.ledger_type, v_code.credit_amount, v_new_balance, p_idempotency_key
  );

  insert into audit_logs(user_id, device_id, event_type, severity, entity_type, entity_id, metadata, ip_hash)
  values (
    p_user_id, p_device_id, 'redeem_success', 'info', 'redeem_codes', v_code.id,
    jsonb_build_object('ledger_type', v_code.ledger_type, 'display_credits', v_code.credit_amount::text, 'new_balance', v_new_balance::text),
    p_ip_hash
  );

  return jsonb_build_object(
    'ok', true,
    'replayed', false,
    'ledger_type', v_code.ledger_type,
    'credited', v_code.credit_amount::text,
    'new_balance', v_new_balance::text
  );
end;
$$;
