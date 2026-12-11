-- Delivery rules, round two (replaces the order rules of 0010):
--   * Instant is always allowed: Rp10.000 fee below Rp50.000 of products,
--     free from Rp50.000.
--   * A regular slot holds at most 10 orders; at most 3 instant orders are
--     "live" at once (paid in the last hour, or waiting for payment).
--   * A regular slot must start at least 30 minutes from now.
-- Keep the numbers in sync with lib/core/delivery/delivery_rules.dart.

-- Does an order still take a place in its slot / the instant queue?
-- Unpaid orders hold their place only for the 10 minute payment window.
create or replace function public._order_holds_place(
  p_status public.order_status, p_created timestamptz)
returns boolean language sql stable
as $$
  select p_status in ('pending', 'done')
      or (p_status = 'awaiting_payment' and p_created > now() - interval '10 minutes');
$$;

create or replace function public._create_order(
  p_user uuid, p_items jsonb, p_status public.order_status,
  p_delivery jsonb default null)
returns bigint
language plpgsql security definer set search_path = ''
as $$
declare
  v_profile public.profiles;
  v_service public.services;
  v_line jsonb;
  v_qty int;
  v_no int := 0;
  v_total int := 0;
  v_order bigint;
  v_mode text := coalesce(p_delivery ->> 'mode', 'regular');
  v_slot timestamptz;
  v_local timestamp;
  v_fee int := 0;
begin
  select * into v_profile from public.profiles where id = p_user;
  if v_profile.id is null then
    raise exception 'Akun tidak ditemukan.' using errcode = 'P0002';
  end if;
  if p_items is null or jsonb_typeof(p_items) <> 'array'
     or jsonb_array_length(p_items) = 0 then
    raise exception 'Keranjang masih kosong.' using errcode = '22023';
  end if;
  if jsonb_array_length(p_items) > 20 then
    raise exception 'Terlalu banyak jenis layanan.' using errcode = '22023';
  end if;
  if not exists (select 1 from public.loyalty_accounts where user_id = p_user)
  then
    raise exception 'Akun poin tidak ditemukan.' using errcode = 'P0002';
  end if;
  if v_mode not in ('regular', 'instant') then
    raise exception 'Tipe pengiriman tidak dikenal.' using errcode = '22023';
  end if;

  -- One order at a time past the capacity checks, so two buyers cannot take
  -- the last place together.
  perform pg_advisory_xact_lock(7011);

  if v_mode = 'regular' and p_delivery ->> 'slot' is not null then
    -- Weekday, on the hour, 09.00-16.00 WIB, at least 30 minutes ahead.
    v_slot := (p_delivery ->> 'slot')::timestamptz;
    v_local := v_slot at time zone 'Asia/Jakarta';
    if v_slot < now() + interval '30 minutes'
       or extract(isodow from v_local) > 5
       or extract(hour from v_local) not between 9 and 16
       or extract(minute from v_local) <> 0 then
      raise exception 'Jadwal pengiriman tidak tersedia.' using errcode = '22023';
    end if;
    if (select count(*) from public.orders o
         where o.building_id = v_profile.building_id
           and o.delivery_mode = 'regular'
           and o.delivery_slot = v_slot
           and public._order_holds_place(o.status, o.created_at)) >= 10 then
      raise exception 'Jadwal ini sudah penuh. Pilih jam lain.' using errcode = '22023';
    end if;
  end if;
  if v_mode = 'instant' then
    if (select count(*) from public.orders o
         where o.building_id = v_profile.building_id
           and o.delivery_mode = 'instant'
           and o.created_at > now() - interval '1 hour'
           and public._order_holds_place(o.status, o.created_at)) >= 3 then
      raise exception 'Pengiriman Instan sedang penuh. Pilih Reguler.' using errcode = '22023';
    end if;
  end if;

  insert into public.orders (user_id, building_id, status)
  values (p_user, v_profile.building_id, p_status)
  returning id into v_order;

  for v_line in select * from jsonb_array_elements(p_items) loop
    v_qty := case when jsonb_typeof(v_line -> 'quantity') = 'number'
                  then (v_line ->> 'quantity')::numeric::int end;
    if v_qty is null or v_qty <= 0 then
      raise exception 'Jumlah harus lebih dari 0.' using errcode = '22023';
    end if;
    if v_qty > 50 then
      raise exception 'Jumlah maksimal 50.' using errcode = '22023';
    end if;
    -- Only active services of the user's own building.
    select * into v_service from public.services
     where id::text = v_line ->> 'service_id'
       and building_id = v_profile.building_id
       and is_active;
    if v_service.id is null then
      raise exception 'Layanan tidak ditemukan.' using errcode = 'P0002';
    end if;
    v_no := v_no + 1;
    insert into public.order_items
      (order_id, line_no, service_id, name, price_rupiah, quantity)
    values
      (v_order, v_no, v_service.id, v_service.name, v_service.price_rupiah,
       v_qty);
    v_total := v_total + v_service.price_rupiah * v_qty;
  end loop;

  -- Instant: free from Rp50.000 of products, otherwise a Rp10.000 fee.
  if v_mode = 'instant' then
    v_fee := case when v_total >= 50000 then 0 else 10000 end;
    v_slot := null;
  end if;

  update public.orders
     set total_rupiah = v_total + v_fee,
         points_earned = v_total / 10000,
         delivery_mode = v_mode,
         delivery_slot = v_slot,
         delivery_fee = v_fee
   where id = v_order;
  return v_order;
end $$;

-- How full the slots are, for the buyer's building only, so the app can grey
-- out full ones. Counts only: no names or orders are exposed.
-- Returns {"slots": {"<slot start, UTC>": count, ...}, "instant": count}.
create or replace function public.delivery_load(p_from timestamptz, p_to timestamptz)
returns jsonb
language sql stable security definer set search_path = ''
as $$
  with me as (select building_id from public.profiles where id = auth.uid())
  select jsonb_build_object(
    'slots', coalesce((
      select jsonb_object_agg(
               to_char(s.delivery_slot at time zone 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'),
               s.n)
        from (
          select o.delivery_slot, count(*) as n
            from public.orders o, me
           where o.building_id = me.building_id
             and o.delivery_mode = 'regular'
             and o.delivery_slot >= p_from and o.delivery_slot < p_to
             and public._order_holds_place(o.status, o.created_at)
           group by o.delivery_slot
        ) s), '{}'::jsonb),
    'instant', (
      select count(*)
        from public.orders o, me
       where o.building_id = me.building_id
         and o.delivery_mode = 'instant'
         and o.created_at > now() - interval '1 hour'
         and public._order_holds_place(o.status, o.created_at))
  );
$$;

revoke execute on function public._order_holds_place(public.order_status, timestamptz)
  from public, anon, authenticated;
revoke execute on function public.delivery_load(timestamptz, timestamptz)
  from public, anon;
grant execute on function public.delivery_load(timestamptz, timestamptz)
  to authenticated;
