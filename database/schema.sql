-- Appointments made by the WhatsApp assistant (mirror of Google Calendar events)
create table if not exists appointments (
  id uuid primary key default gen_random_uuid(),
  phone text not null,
  customer_name text,
  service text not null,
  start_at timestamptz not null,
  end_at timestamptz not null,
  gcal_event_id text,
  status text not null default 'booked' check (status in ('booked','confirmed','cancelled')),
  reminder_sent_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  -- the database itself refuses two active appointments at the same time
  constraint no_overlapping_appointments exclude using gist (tstzrange(start_at, end_at) with &&) where (status <> 'cancelled')
);
create index if not exists appointments_phone_idx on appointments (phone);
create index if not exists appointments_start_idx on appointments (start_at);
alter table appointments enable row level security;

-- One row per WhatsApp customer: handoff state and opt-out
create table if not exists contacts (
  phone text primary key,
  name text,
  first_seen_at timestamptz not null default now(),
  last_message_at timestamptz,
  handoff_active boolean not null default false,
  handoff_started_at timestamptz,
  handoff_reason text,
  opted_out boolean not null default false
);
alter table contacts enable row level security;

-- Message IDs already processed (Meta can deliver the same message twice); rows older than 7 days are deleted by the Inbound Router
create table if not exists processed_messages (
  wamid text primary key,
  received_at timestamptz not null default now()
);
alter table processed_messages enable row level security;

-- n8n_chat_histories is created automatically by n8n's Postgres Chat Memory node
