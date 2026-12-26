create table if not exists public.portfolio_profile (
  id text primary key check (id = 'main'),
  owner_id uuid not null,
  name text not null default 'Sooraj',
  headline text not null default 'A little space for everything I create.',
  intro text not null default 'Selected work, good ideas, and the things I am curious about.',
  instagram_url text not null default 'https://www.instagram.com/sooorajjjj',
  whatsapp_url text not null default 'https://wa.me/917356211870?text=From%20your%20website',
  github_url text not null default 'https://github.com/Sooorajjjj',
  contact_email text not null default 'soorajenzo1@gmail.com',
  assistant_title text not null default 'Ask AI',
  assistant_description text not null default 'A friendly assistant for your questions.',
  profile_photo_url text not null default '',
  agent_logo_url text not null default '',
  updated_at timestamptz not null default now()
);

alter table public.portfolio_profile enable row level security;
alter table public.portfolio_profile
  add column if not exists whatsapp_url text not null default '';
alter table public.portfolio_profile
  alter column name set default 'Sooraj';
alter table public.portfolio_profile
  alter column instagram_url set default 'https://www.instagram.com/sooorajjjj',
  alter column whatsapp_url set default 'https://wa.me/917356211870?text=From%20your%20website',
  alter column github_url set default 'https://github.com/Sooorajjjj',
  alter column contact_email set default 'soorajenzo1@gmail.com';
grant select on public.portfolio_profile to anon, authenticated;
grant update on public.portfolio_profile to authenticated;

drop policy if exists "Portfolio profile is public" on public.portfolio_profile;
create policy "Portfolio profile is public"
  on public.portfolio_profile for select
  to anon, authenticated
  using (true);

drop policy if exists "Only portfolio owner can update profile" on public.portfolio_profile;
create policy "Only portfolio owner can update profile"
  on public.portfolio_profile for update
  to authenticated
  using (auth.uid() = owner_id)
  with check (auth.uid() = owner_id);

insert into public.portfolio_profile (id, owner_id)
values ('main', gen_random_uuid())
on conflict (id) do nothing;

update public.portfolio_profile
set name = 'Sooraj'
where id = 'main' and name = 'Your Name';

update public.portfolio_profile
set instagram_url = 'https://www.instagram.com/sooorajjjj'
where id = 'main'
  and instagram_url in ('', 'https://www.instagram.com/sooorajjjjj');
update public.portfolio_profile
set whatsapp_url = 'https://wa.me/917356211870?text=From%20your%20website'
where id = 'main' and whatsapp_url = '';
update public.portfolio_profile
set github_url = 'https://github.com/Sooorajjjj'
where id = 'main' and github_url = '';
update public.portfolio_profile
set contact_email = 'soorajenzo1@gmail.com'
where id = 'main' and contact_email = '';

insert into storage.buckets (id, name, public)
values ('portfolio-media', 'portfolio-media', true)
on conflict (id) do update set public = true;

drop policy if exists "Portfolio images are public" on storage.objects;
create policy "Portfolio images are public"
  on storage.objects for select
  to public
  using (bucket_id = 'portfolio-media');

drop policy if exists "Portfolio owner can upload images" on storage.objects;
create policy "Portfolio owner can upload images"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'portfolio-media'
    and exists (
      select 1 from public.portfolio_profile p
      where p.id = 'main' and p.owner_id = auth.uid()
    )
  );

drop policy if exists "Portfolio owner can update images" on storage.objects;
create policy "Portfolio owner can update images"
  on storage.objects for update
  to authenticated
  using (
    bucket_id = 'portfolio-media'
    and exists (
      select 1 from public.portfolio_profile p
      where p.id = 'main' and p.owner_id = auth.uid()
    )
  )
  with check (
    bucket_id = 'portfolio-media'
    and exists (
      select 1 from public.portfolio_profile p
      where p.id = 'main' and p.owner_id = auth.uid()
    )
  );

drop policy if exists "Portfolio owner can delete images" on storage.objects;
create policy "Portfolio owner can delete images"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'portfolio-media'
    and exists (
      select 1 from public.portfolio_profile p
      where p.id = 'main' and p.owner_id = auth.uid()
    )
  );

create table if not exists public.portfolio_ai_rate_limits (
  ip_hash text primary key,
  window_started_at timestamptz not null,
  request_count integer not null
);
alter table public.portfolio_ai_rate_limits enable row level security;
revoke all on public.portfolio_ai_rate_limits from anon, authenticated;

create or replace function public.consume_portfolio_ai_quota(p_ip_hash text)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  current_count integer;
begin
  insert into public.portfolio_ai_rate_limits as current_limit (ip_hash, window_started_at, request_count)
  values (p_ip_hash, now(), 1)
  on conflict (ip_hash) do update
  set
    window_started_at = case
      when current_limit.window_started_at <= now() - interval '1 hour' then now()
      else current_limit.window_started_at
    end,
    request_count = case
      when current_limit.window_started_at <= now() - interval '1 hour' then 1
      else current_limit.request_count + 1
    end
  returning request_count into current_count;
  return current_count <= 15;
end;
$$;

revoke all on function public.consume_portfolio_ai_quota(text) from public, anon, authenticated;
grant execute on function public.consume_portfolio_ai_quota(text) to service_role;
