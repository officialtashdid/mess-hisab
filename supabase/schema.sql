-- মেস হিসাব — Supabase স্কিমা
-- Supabase Dashboard → SQL Editor → New query → পুরোটা পেস্ট করে RUN

-- ১) ডেটা টেবিল (প্রতি রুমে একটি JSONB ডকুমেন্ট)
create table if not exists public.mess_state (
  id text primary key,
  data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

-- ২) সরাসরি টেবিল অ্যাক্সেস বন্ধ (RLS চালু, কোনো পলিসি নেই)
alter table public.mess_state enable row level security;
drop policy if exists "mess read"   on public.mess_state;
drop policy if exists "mess insert" on public.mess_state;
drop policy if exists "mess update" on public.mess_state;
drop policy if exists "mess delete" on public.mess_state;

-- ৩) শুধু রুম কোড জানা থাকলে পড়া/লেখা যায় (security definer)
create or replace function public.mess_get(p_room text)
returns table (data jsonb, updated_at timestamptz)
language sql
security definer
set search_path = public
as $$
  select s.data, s.updated_at
  from public.mess_state s
  where s.id = p_room;
$$;

create or replace function public.mess_put(p_room text, p_data jsonb)
returns timestamptz
language plpgsql
security definer
set search_path = public
as $$
declare v_ts timestamptz := now();
begin
  insert into public.mess_state (id, data, updated_at)
  values (p_room, p_data, v_ts)
  on conflict (id) do update
    set data = excluded.data, updated_at = excluded.updated_at;
  return v_ts;
end;
$$;

grant execute on function public.mess_get(text) to anon, authenticated;
grant execute on function public.mess_put(text, jsonb) to anon, authenticated;
