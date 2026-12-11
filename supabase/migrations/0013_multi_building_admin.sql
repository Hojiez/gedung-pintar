-- One building admin can manage several buildings.
--
-- The admin's profiles.building_id stays the ACTIVE building: every policy,
-- RPC and query already scopes by it, so they keep working unchanged.
-- building_admins lists which buildings an admin may switch to.

create table public.building_admins (
  admin_id uuid not null references public.profiles (id) on delete cascade,
  building_id uuid not null references public.buildings (id) on delete cascade,
  primary key (admin_id, building_id)
);

alter table public.building_admins enable row level security;

create policy "own memberships" on public.building_admins
  for select to authenticated using (admin_id = (select auth.uid()));

revoke all on public.building_admins from anon, authenticated;
grant select on public.building_admins to authenticated;

-- Every existing admin keeps the building they already have.
insert into public.building_admins (admin_id, building_id)
select id, building_id from public.profiles where role = 'admin_gedung'
on conflict do nothing;

-- Admins also see the other buildings they manage (policies are OR'ed, so
-- employees and HR are unaffected).
create policy "buildings I administer" on public.buildings
  for select to authenticated using (
    exists (
      select 1 from public.building_admins ba
       where ba.building_id = buildings.id
         and ba.admin_id = (select auth.uid())
    )
  );

-- Same signature as 0007, so its grants stay; the creator now manages it.
create or replace function public.admin_create_building(
  p_name text,
  p_total_floors int,
  p_latitude double precision,
  p_longitude double precision,
  p_radius_meters double precision default 100
) returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_admin public.profiles;
  v_name text := btrim(coalesce(p_name, ''));
  v_id uuid;
begin
  select * into v_admin from public.profiles where id = auth.uid();
  if v_admin.role is distinct from 'admin_gedung' then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;
  if v_name = '' then
    raise exception 'Nama gedung wajib diisi.' using errcode = '22023';
  end if;
  if p_total_floors is null or p_total_floors < 1 then
    raise exception 'Jumlah lantai minimal 1.' using errcode = '22023';
  end if;

  insert into public.buildings (name, total_floors, latitude, longitude, radius_meters)
  values (v_name, p_total_floors, p_latitude, p_longitude, coalesce(p_radius_meters, 100))
  returning id into v_id;

  insert into public.building_admins (admin_id, building_id)
  values (v_admin.id, v_id);

  return v_id;
end $$;

-- Admin: make another managed building the active one.
create or replace function public.admin_switch_building(p_building_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_admin public.profiles;
begin
  select * into v_admin from public.profiles where id = auth.uid();
  if v_admin.role is distinct from 'admin_gedung' then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.building_admins
     where admin_id = v_admin.id and building_id = p_building_id
  ) then
    raise exception 'Anda tidak mengelola gedung ini.' using errcode = '42501';
  end if;

  update public.profiles set building_id = p_building_id where id = v_admin.id;
end $$;

-- Admin: edit one of the managed buildings (name, floors, location).
create or replace function public.admin_update_building(
  p_building_id uuid,
  p_name text,
  p_total_floors int,
  p_latitude double precision,
  p_longitude double precision,
  p_radius_meters double precision
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_admin public.profiles;
  v_name text := btrim(coalesce(p_name, ''));
  v_top_floor int;
begin
  select * into v_admin from public.profiles where id = auth.uid();
  if v_admin.role is distinct from 'admin_gedung' then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.building_admins
     where admin_id = v_admin.id and building_id = p_building_id
  ) then
    raise exception 'Anda tidak mengelola gedung ini.' using errcode = '42501';
  end if;
  if v_name = '' then
    raise exception 'Nama gedung wajib diisi.' using errcode = '22023';
  end if;
  if p_total_floors is null or p_total_floors < 1 then
    raise exception 'Jumlah lantai minimal 1.' using errcode = '22023';
  end if;
  if p_radius_meters is null or p_radius_meters <= 0 then
    raise exception 'Radius harus lebih dari 0 meter.' using errcode = '22023';
  end if;

  -- Do not leave a company on a floor that would no longer exist.
  select max(f) into v_top_floor
    from public.companies c, unnest(c.floors) as f
   where c.building_id = p_building_id;
  if v_top_floor is not null and p_total_floors < v_top_floor then
    raise exception 'Ada perusahaan di lantai %. Jumlah lantai minimal %.',
      v_top_floor, v_top_floor using errcode = '22023';
  end if;

  update public.buildings
     set name = v_name,
         total_floors = p_total_floors,
         latitude = p_latitude,
         longitude = p_longitude,
         radius_meters = p_radius_meters
   where id = p_building_id;
end $$;

revoke execute on function
  public.admin_switch_building(uuid),
  public.admin_update_building(uuid, text, int, double precision, double precision, double precision)
  from public, anon;

grant execute on function
  public.admin_switch_building(uuid),
  public.admin_update_building(uuid, text, int, double precision, double precision, double precision)
  to authenticated;

-- ----------------------------------------------------------------------------
-- Left on purpose (nothing records who made them): buildings created before
-- this migration by "Tambah Menara" are not linked to any admin. To use one,
-- run this in the SQL editor with the admin's e-mail and the building's id:
--
--   insert into public.building_admins (admin_id, building_id)
--   select id, '<building id>' from public.profiles where email = '<admin email>';
