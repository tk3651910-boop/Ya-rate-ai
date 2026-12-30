-- Ya Rate AI — PostgreSQL Schema (replica-architect)
-- Core tables: users, devices, user_wallets, redeem_codes, code_redemptions, agents, tasks, audit_logs
-- Dual-ledger balances use BIGINT (serialized as strings to avoid JS float precision loss at billion scale).

create extension if not exists pgcrypto;

-- 1. users
create table if not exists users (
  id uuid primary key default gen_random_uuid(),
  email text not null unique,
  display_name text not null,
  locale text not null default 'bn' check (locale in ('bn', 'en')),
  preferred_model text not null default 'gpt-6.3-astra',
  auto_fallback_enabled boolean not null default true,
  privacy_opt_out_training boolean not null default true,
  role text not null default 'user' check (role in ('user', 'admin')),
  deleted_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- 2. devices (auth token binding, push tokens, anti-abuse fingerprinting)
create table if not exists devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  device_fingerprint_hash text not null,
  platform text not null check (platform in ('ios', 'android', 'web_pwa')),
  push_token text,
  app_version text,
  refresh_token_hash text,
  risk_score smallint not null default 0 check (risk_score between 0 and 100),
  last_ip_hash text,
  last_seen_at timestamptz not null default now(),
  revoked_at timestamptz,
  created_at timestamptz not null default now(),
  unique (user_id, device_fingerprint_hash)
);
create index if not exists idx_devices_user_active on devices (user_id) where revoked_at is null;
create index if not exists idx_devices_fingerprint on devices (device_fingerprint_hash);

-- 3. user_wallets (Dual-ledger: strictly separate billion-scale promo_display vs real compute credits)
create table if not exists user_wallets (
  user_id uuid primary key references users(id) on delete cascade,
  promo_display_balance bigint not null default 0 check (promo_display_balance >= 0),
  compute_balance bigint not null default 0 check (compute_balance >= 0),
  currency_label text not null default 'CREDITS',
  version integer not null default 1,
  updated_at timestamptz not null default now()
);

-- 4. redeem_codes
create table if not exists redeem_codes (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  ledger_type text not null check (ledger_type in ('promo_display', 'compute')),
  credit_amount bigint not null check (credit_amount > 0),
  max_redemptions integer not null check (max_redemptions > 0),
  used_count integer not null default 0 check (used_count >= 0 and used_count <= max_redemptions),
  per_user_limit integer not null default 1 check (per_user_limit > 0),
  per_device_limit integer not null default 1 check (per_device_limit > 0),
  expires_at timestamptz not null,
  active boolean not null default true,
  created_at timestamptz not null default now()
);
create index if not exists idx_redeem_codes_active on redeem_codes (code) where active = true;

-- 5. code_redemptions (atomic redemption record + idempotency + abuse trace)
create table if not exists code_redemptions (
  id uuid primary key default gen_random_uuid(),
  redeem_code_id uuid not null references redeem_codes(id) on delete restrict,
  user_id uuid not null references users(id) on delete cascade,
  device_id uuid references devices(id) on delete set null,
  ip_hash text not null,
  ledger_type text not null check (ledger_type in ('promo_display', 'compute')),
  credited_amount bigint not null check (credited_amount > 0),
  balance_after bigint not null check (balance_after >= 0),
  idempotency_key uuid not null unique,
  created_at timestamptz not null default now(),
  unique (redeem_code_id, user_id)
);
create index if not exists idx_redemptions_user_time on code_redemptions (user_id, created_at desc);
create index if not exists idx_redemptions_ip_time on code_redemptions (ip_hash, created_at desc);

-- 6. agents (proactive agent configs & Model Router policy)
create table if not exists agents (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  name text not null,
  primary_model text not null default 'gpt-6.3-astra',
  fallback_model text not null default 'ya-lite-free',
  auto_fallback_enabled boolean not null default true,
  connector_scopes jsonb not null default '{"gmail":"approve_required","google_calendar":"draft_only","shopping":"read_only","files":"approve_required"}'::jsonb,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists idx_agents_user on agents (user_id);

-- 7. tasks (background jobs + human-in-the-loop approval state machine)
create table if not exists tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  agent_id uuid not null references agents(id) on delete cascade,
  action_type text not null check (action_type in ('chat', 'email', 'calendar', 'shopping', 'file', 'research')),
  title_en text not null,
  title_bn text not null,
  status text not null default 'queued'
    check (status in ('queued', 'running', 'awaiting_approval', 'approved', 'rejected', 'completed', 'failed', 'paused', 'expired')),
  risk_level text not null default 'low' check (risk_level in ('low', 'medium', 'high', 'critical')),
  progress smallint not null default 0 check (progress between 0 and 100),
  model_used text not null default 'gpt-6.3-astra',
  fallback_reason text,
  approval_payload jsonb,
  approval_expires_at timestamptz,
  idempotency_key uuid not null unique,
  scheduled_for timestamptz,
  decided_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists idx_tasks_user_status on tasks (user_id, status, created_at desc);
create index if not exists idx_tasks_pending_approval on tasks (user_id) where status = 'awaiting_approval';

-- 8. audit_logs (immutable trail for approvals, wallet changes, auth, rate-limits & anti-abuse)
create table if not exists audit_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references users(id) on delete cascade,
  device_id uuid references devices(id) on delete set null,
  event_type text not null,
  actor text not null default 'user' check (actor in ('user', 'agent', 'system')),
  severity text not null default 'info' check (severity in ('info', 'warn', 'security')),
  entity_type text,
  entity_id uuid,
  metadata jsonb not null default '{}'::jsonb,
  ip_hash text,
  created_at timestamptz not null default now()
);
create index if not exists idx_audit_user_created on audit_logs (user_id, created_at desc);
create index if not exists idx_audit_rate_check on audit_logs (user_id, event_type, created_at desc);

-- Atomic server-side promo redeem function (FOR UPDATE lock + rate limit + anti-abuse)
create or replace function redeem_code_atomic(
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
  v_code redeem_codes%rowtype;
  v_recent_attempts integer;
  v_device_used integer;
  v_new_balance bigint;
begin
  -- 1. Rate-limit: max 5 redeem attempts per 60s per user
  select count(*) into v_recent_attempts
  from audit_logs
  where user_id = p_user_id
    and event_type like 'redeem_%'
    and created_at > now() - interval '60 seconds';

  if v_recent_attempts >= 5 then
    insert into audit_logs(user_id, device_id, event_type, severity, metadata, ip_hash)
    values (p_user_id, p_device_id, 'redeem_rate_limited', 'security', jsonb_build_object('code', upper(trim(p_code))), p_ip_hash);
    return jsonb_build_object('ok', false, 'error', 'rate_limited', 'retry_after_sec', 60);
  end if;

  -- 2. Lock redeem code row
  select * into v_code from redeem_codes where code = upper(trim(p_code)) for update;
  if not found or not v_code.active then
    insert into audit_logs(user_id, device_id, event_type, severity, metadata, ip_hash)
    values (p_user_id, p_device_id, 'redeem_invalid', 'warn', jsonb_build_object('code', upper(trim(p_code))), p_ip_hash);
    return jsonb_build_object('ok', false, 'error', 'invalid_code');
  end if;

  if v_code.expires_at <= now() then
    insert into audit_logs(user_id, device_id, event_type, severity, metadata, ip_hash)
    values (p_user_id, p_device_id, 'redeem_expired', 'info', jsonb_build_object('code', v_code.code), p_ip_hash);
    return jsonb_build_object('ok', false, 'error', 'expired_code');
  end if;

  if v_code.used_count >= v_code.max_redemptions then
    return jsonb_build_object('ok', false, 'error', 'exhausted_code');
  end if;

  -- 3. Per-device anti-abuse check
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

  -- 4. Ensure wallet row exists & update dual-ledger atomically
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

  insert into code_redemptions(redeem_code_id, user_id, device_id, ip_hash, ledger_type, credited_amount, balance_after, idempotency_key)
  values (v_code.id, p_user_id, p_device_id, p_ip_hash, v_code.ledger_type, v_code.credit_amount, v_new_balance, p_idempotency_key);

  insert into audit_logs(user_id, device_id, event_type, severity, entity_type, entity_id, metadata, ip_hash)
  values (p_user_id, p_device_id, 'redeem_success', 'info', 'redeem_codes', v_code.id,
          jsonb_build_object('ledger_type', v_code.ledger_type, 'amount', v_code.credit_amount::text), p_ip_hash);

  return jsonb_build_object('ok', true, 'ledger_type', v_code.ledger_type, 'credited', v_code.credit_amount::text, 'new_balance', v_new_balance::text);
end;
$$;

-- Row-Level Security (RLS)
alter table users enable row level security;
alter table devices enable row level security;
alter table user_wallets enable row level security;
alter table code_redemptions enable row level security;
alter table agents enable row level security;
alter table tasks enable row level security;
alter table audit_logs enable row level security;

create policy own_user on users for all using (auth.uid() = id);
create policy own_devices on devices for all using (auth.uid() = user_id);
create policy own_wallet on user_wallets for select using (auth.uid() = user_id);
create policy own_redemptions on code_redemptions for select using (auth.uid() = user_id);
create policy own_agents on agents for all using (auth.uid() = user_id);
create policy own_tasks on tasks for all using (auth.uid() = user_id);
create policy own_audit_logs on audit_logs for select using (auth.uid() = user_id);
