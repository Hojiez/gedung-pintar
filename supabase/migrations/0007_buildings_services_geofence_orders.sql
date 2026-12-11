-- Towers (total_floors), Admin add building/company/service,
-- Geofence update, Order delivery info + receipt, and Geofenced check-in.

alter table public.buildings
  add column if not exists total_floors int not null default 10;

alter table public.orders
  add column if not exists recipient_name text,
  add column if not exists recipient_phone text,
  add column if not exists delivery_floor int,
  add column if not exists delivery_window text not null default '11:00 - 12:00 WIB';

-- Haversine distance in meters between two lat/lng points.
create or replace function public._distance_meters(
  p_lat1 double precision,
  p_lng1 double precision,
  p_lat2 double precision,
  p_lng2 double precision
) returns double precision
language sql immutable
as $$
  select 2 * 6371000 * asin(
    sqrt(
      power(sin(radians(p_lat2 - p_lat1) / 2), 2) +
      cos(radians(p_lat1)) * cos(radians(p_lat2)) *
      power(sin(radians(p_lng2 - p_lng1) / 2), 2)
    )
  );
$$;

-- Admin: update current building's geofence (and optional name / total_floors).
create or replace function public.admin_update_building_geofence(
  p_latitude double precision,
  p_longitude double precision,
  p_radius_meters double precision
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
  if p_radius_meters is null or p_radius_meters <= 0 then
    raise exception 'Radius harus lebih dari 0 meter.' using errcode = '22023';
  end if;

  update public.buildings
     set latitude = p_latitude,
         longitude = p_longitude,
         radius_meters = p_radius_meters
   where id = v_admin.building_id;
end $$;

-- Admin: create a new building/tower.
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
    raise exception 'Nama menara wajib diisi.' using errcode = '22023';
  end if;
  if p_total_floors is null or p_total_floors < 1 then
    raise exception 'Jumlah lantai minimal 1.' using errcode = '22023';
  end if;

  insert into public.buildings (name, total_floors, latitude, longitude, radius_meters)
  values (v_name, p_total_floors, p_latitude, p_longitude, coalesce(p_radius_meters, 100))
  returning id into v_id;

  return v_id;
end $$;

-- Admin: add a new service/product to the building catalog.
create or replace function public.admin_create_service(
  p_name text,
  p_price_rupiah int,
  p_category public.service_category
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
    raise exception 'Nama produk/layanan wajib diisi.' using errcode = '22023';
  end if;
  if p_price_rupiah is null or p_price_rupiah < 0 then
    raise exception 'Harga tidak boleh negatif.' using errcode = '22023';
  end if;

  insert into public.services (building_id, name, price_rupiah, category, is_active)
  values (v_admin.building_id, v_name, p_price_rupiah, p_category, true)
  returning id into v_id;

  return v_id;
end $$;

-- Check-in with optional GPS coordinates; when provided, enforces building geofence.
create or replace function public.check_in_at(
  p_latitude double precision default null,
  p_longitude double precision default null
) returns bigint
language plpgsql security definer set search_path = ''
as $$
declare
  v_user public.profiles;
  v_building public.buildings;
  v_dist double precision;
begin
  select * into v_user from public.profiles where id = auth.uid();
  if not found then
    raise exception 'Profil tidak ditemukan.' using errcode = 'P0002';
  end if;

  if p_latitude is not null and p_longitude is not null then
    select * into v_building from public.buildings where id = v_user.building_id;
    v_dist := public._distance_meters(
      p_latitude, p_longitude, v_building.latitude, v_building.longitude
    );
    if v_dist > v_building.radius_meters then
      raise exception 'Anda berada di luar area gedung (% m, maksimal % m).',
        round(v_dist)::int, round(v_building.radius_meters)::int
        using errcode = '22023';
    end if;
  end if;

  return public._record_check_in(auth.uid(), now());
end $$;

-- Seed Indonesian / Indomaret-style catalog items into existing buildings if not present.
insert into public.services (building_id, name, price_rupiah, category, is_active)
select b.id, s.name, s.price_rupiah, s.category::public.service_category, true
from public.buildings b
cross join (
  values
    ('Aqua Galon 19L', 22000, 'galon'),
    ('Le Minerale Galon 15L', 20000, 'galon'),
    ('Indomie Goreng', 4000, 'market'),
    ('Sari Roti Tawar', 16000, 'market'),
    ('SilverQueen 65g', 18000, 'market'),
    ('Chitato Sapi Panggang', 12000, 'market'),
    ('Teh Botol Sosro 450ml', 6500, 'vending'),
    ('Pocari Sweat 500ml', 9000, 'vending'),
    ('Kopi Kenangan Mantan', 18000, 'vending'),
    ('Cuci Kering Lipat / kg', 15000, 'laundry'),
    ('Setrika Uap / kg', 12000, 'laundry')
) as s(name, price_rupiah, category)
where not exists (
  select 1 from public.services existing
  where existing.building_id = b.id and existing.name = s.name
);

revoke execute on function
  public.admin_update_building_geofence(double precision, double precision, double precision),
  public.admin_create_building(text, int, double precision, double precision, double precision),
  public.admin_create_service(text, int, public.service_category),
  public.check_in_at(double precision, double precision)
  from public, anon;

grant execute on function
  public.admin_update_building_geofence(double precision, double precision, double precision),
  public.admin_create_building(text, int, double precision, double precision, double precision),
  public.admin_create_service(text, int, public.service_category),
  public.check_in_at(double precision, double precision)
  to authenticated;
