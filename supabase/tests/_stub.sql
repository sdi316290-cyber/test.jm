-- 로컬 Postgres에서 schema.sql을 검증하기 위한 Supabase 환경 스텁.
--
-- Supabase 프로젝트에는 이미 존재하는 것들이라, 실제 Supabase에는 절대 실행하지 않는다.
-- rls_test.sql 을 로컬에서 돌릴 때만 쓴다.

create schema if not exists auth;

create table if not exists auth.users (
  id uuid primary key,
  email text unique
);

-- 실제 Supabase의 auth.uid()와 동일하게 JWT 클레임의 sub를 읽는다.
create or replace function auth.uid()
returns uuid
language sql
stable
as $$
  select nullif(current_setting('request.jwt.claims', true)::json ->> 'sub', '')::uuid;
$$;

do $$
begin
  if not exists (select from pg_roles where rolname = 'anon') then
    create role anon nologin;
  end if;
  if not exists (select from pg_roles where rolname = 'authenticated') then
    create role authenticated nologin;
  end if;
end
$$;

grant usage on schema public to anon, authenticated;
grant usage on schema auth to anon, authenticated;
grant select on auth.users to authenticated;
