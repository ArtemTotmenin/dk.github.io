create extension if not exists pgcrypto;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 full_name text not null default ''
);
create table if not exists public.events (
 id uuid primary key default gen_random_uuid(),
 title text not null,
 venue text not null default '',
 start_date date not null,
 end_date date not null,
 start_time text not null default '',
 responsible text not null default '',
 created_by uuid references auth.users(id),
 created_at timestamptz not null default now(),
 check (end_date >= start_date)
);
alter table public.profiles enable row level security;
alter table public.events enable row level security;
create policy "profile read signed in" on public.profiles for select to authenticated using (true);
create policy "own profile update" on public.profiles for update to authenticated using (auth.uid()=id) with check (auth.uid()=id);
create policy "profile insert self" on public.profiles for insert to authenticated with check (auth.uid()=id);
create policy "read events" on public.events for select to authenticated using (true);
create policy "insert events" on public.events for insert to authenticated with check (auth.uid()=created_by);
create policy "edit events" on public.events for update to authenticated using (true) with check (true);
create policy "delete events" on public.events for delete to authenticated using (true);
create or replace function public.new_profile() returns trigger language plpgsql security definer set search_path=public as $$
begin insert into public.profiles(id,full_name) values(new.id,coalesce(new.raw_user_meta_data->>'full_name','')); return new; end; $$;
drop trigger if exists auth_user_profile on auth.users;
create trigger auth_user_profile after insert on auth.users for each row execute procedure public.new_profile();
