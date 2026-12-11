-- Building admin: add a company (PT) to the active building together with its
-- first HR login, and copy the services and rewards of a building into a new
-- one when it is created.
--
-- A company without an HR account could not be used by anyone (only HR adds
-- employees), so the HR login is created in the same step. It gets a
-- temporary password, shown once and changed at first login, exactly like an
-- employee added by HR.

create or replace function public.admin_create_company(
  p_name text,
  p_floors int[],
  p_hr_name text,
  p_hr_email text
) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  v_admin public.profiles;
  v_building public.buildings;
  v_name text := btrim(coalesce(p_name, ''));
  v_hr_name text := btrim(coalesce(p_hr_name, ''));
  v_email text := lower(btrim(coalesce(p_hr_email, '')));
  v_floors int[];
  v_company uuid;
  v_password text;
  v_id uuid;
begin
  select * into v_admin from public.profiles where id = auth.uid();
  if v_admin.role is distinct from 'admin_gedung' then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;
  select * into v_building from public.buildings where id = v_admin.building_id;

  if v_name = '' or char_length(v_name) > 80 then
    raise exception 'Nama perusahaan wajib diisi (maksimal 80 karakter).'
      using errcode = '22023';
  end if;
  if exists (
    select 1 from public.companies
     where building_id = v_building.id and lower(name) = lower(v_name)
  ) then
    raise exception 'Perusahaan "%" sudah ada di gedung ini.', v_name
      using errcode = '22023';
  end if;

  -- Sorted, without duplicates.
  select coalesce(array_agg(distinct f order by f), '{}') into v_floors
    from unnest(coalesce(p_floors, '{}')) as f;
  if cardinality(v_floors) = 0 then
    raise exception 'Pilih minimal satu lantai.' using errcode = '22023';
  end if;
  if v_floors[1] < 1 or v_floors[cardinality(v_floors)] > v_building.total_floors then
    raise exception 'Lantai harus antara 1 dan %.', v_building.total_floors
      using errcode = '22023';
  end if;

  if v_hr_name = '' or char_length(v_hr_name) > 60 then
    raise exception 'Nama HR wajib diisi (maksimal 60 karakter).'
      using errcode = '22023';
  end if;
  if v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'Format email HR tidak valid.' using errcode = '22023';
  end if;
  if exists (select 1 from auth.users u where lower(u.email) = v_email) then
    raise exception 'Email % sudah dipakai.', v_email using errcode = '22023';
  end if;

  insert into public.companies (building_id, name, floors)
  values (v_building.id, v_name, v_floors)
  returning id into v_company;

  v_password := public._random_text(
    'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789', 10);
  v_id := public._create_auth_user(v_email, v_password);
  insert into public.profiles
    (id, building_id, company_id, role, name, email, employee_number,
     must_change_password)
  values
    (v_id, v_building.id, v_company, 'hr', v_hr_name, v_email, 'HR-001', true);
  insert into public.employee_initial_passwords (user_id, initial_password)
  values (v_id, v_password);
  insert into public.loyalty_accounts (user_id) values (v_id);
  perform public._add_points(v_id, 150, 'Bonus selamat datang');

  return jsonb_build_object(
    'company_id', v_company,
    'hr_id', v_id,
    'hr_name', v_hr_name,
    'hr_email', v_email,
    'password', v_password
  );
end $$;

-- Copy services and rewards from one managed building into another. Skips
-- names the target already has, so it is safe to run twice. The copies are
-- independent afterwards: editing one building never changes the other.
create or replace function public._copy_catalog(
  p_from uuid,
  p_to uuid
) returns void
language sql security definer set search_path = ''
as $$
  insert into public.services (building_id, name, price_rupiah, category, is_active)
  select p_to, s.name, s.price_rupiah, s.category, s.is_active
    from public.services s
   where s.building_id = p_from
     and not exists (
       select 1 from public.services t
        where t.building_id = p_to and t.name = s.name
     );

  insert into public.rewards (building_id, name, description, cost_points, category, is_active)
  select p_to, r.name, r.description, r.cost_points, r.category, r.is_active
    from public.rewards r
   where r.building_id = p_from
     and not exists (
       select 1 from public.rewards t
        where t.building_id = p_to and t.name = r.name
     );
$$;

-- Admin: copy the catalog of a managed building into another managed one
-- (for a building created earlier without a catalog).
create or replace function public.admin_copy_catalog(
  p_from uuid,
  p_to uuid
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_admin public.profiles;
begin
  select * into v_admin from public.profiles where id = auth.uid();
  if v_admin.role is distinct from 'admin_gedung' then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;
  if (
    select count(*) from public.building_admins
     where admin_id = v_admin.id and building_id in (p_from, p_to)
  ) < 2 or p_from = p_to then
    raise exception 'Anda tidak mengelola kedua gedung ini.'
      using errcode = '42501';
  end if;
  perform public._copy_catalog(p_from, p_to);
end $$;

-- admin_create_building gets an optional p_copy_from. The old signature is
-- dropped first: two overloads would make PostgREST refuse 5-argument calls
-- ("could not choose the best candidate"). Calls that send the old five named
-- arguments still work and copy nothing.
drop function if exists public.admin_create_building(
  text, int, double precision, double precision, double precision
);

create function public.admin_create_building(
  p_name text,
  p_total_floors int,
  p_latitude double precision,
  p_longitude double precision,
  p_radius_meters double precision default 100,
  p_copy_from uuid default null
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
  if p_copy_from is not null and not exists (
    select 1 from public.building_admins
     where admin_id = v_admin.id and building_id = p_copy_from
  ) then
    raise exception 'Anda tidak mengelola gedung sumber.' using errcode = '42501';
  end if;

  insert into public.buildings (name, total_floors, latitude, longitude, radius_meters)
  values (v_name, p_total_floors, p_latitude, p_longitude, coalesce(p_radius_meters, 100))
  returning id into v_id;

  insert into public.building_admins (admin_id, building_id)
  values (v_admin.id, v_id);

  if p_copy_from is not null then
    perform public._copy_catalog(p_copy_from, v_id);
  end if;

  return v_id;
end $$;

revoke execute on function
  public.admin_create_company(text, int[], text, text),
  public.admin_copy_catalog(uuid, uuid),
  public.admin_create_building(text, int, double precision, double precision, double precision, uuid),
  public._copy_catalog(uuid, uuid)
  from public, anon, authenticated;

grant execute on function
  public.admin_create_company(text, int[], text, text),
  public.admin_copy_catalog(uuid, uuid),
  public.admin_create_building(text, int, double precision, double precision, double precision, uuid)
  to authenticated;

-- ----------------------------------------------------------------------------
-- A building created earlier has an empty catalog (Binus @MALANG, for
-- example). Copy it from another one in the SQL editor. Run it as many times
-- as you like; names that already exist are skipped:
--
--   select public._copy_catalog(
--     (select id from public.buildings where name = 'Menara Demo'),
--     (select id from public.buildings where name = 'Binus @MALANG'));
