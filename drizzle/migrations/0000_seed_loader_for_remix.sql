create table if not exists public._seed_loader (
  id bigint generated always as identity primary key,
  sql text not null
);

grant all on public._seed_loader to service_role;
alter table public._seed_loader enable row level security;

create or replace function public._run_seed_loader()
returns text
language plpgsql
security definer
set search_path = public
as $$
declare
  stmt text;
begin
  for stmt in select sql from public._seed_loader order by id loop
    execute stmt;
  end loop;
  return 'ok';
end;
$$;

revoke execute on function public._run_seed_loader() from public, anon, authenticated;
grant execute on function public._run_seed_loader() to service_role;