-- Delivery choice per order: a free one hour slot in office hours (regular),
-- or instant for a fee with a minimum purchase. The fee is part of
-- orders.total_rupiah (what Midtrans charges); points come from the
-- products only. Keep the rules in sync with lib/core/delivery/delivery_rules.dart.
--
-- p_delivery (optional): {"mode": "regular" | "instant", "slot": "<timestamptz>"}
-- Without it, an order behaves as before (older app versions keep working).

alter table public.orders
  add column if not exists delivery_mode text not null default 'regular'
    check (delivery_mode in ('regular', 'instant')),
  add column if not exists delivery_slot timestamptz,
  add column if not exists delivery_fee int not null default 0
    check (delivery_fee >= 0);

-- The old signatures would make a call with fewer arguments ambiguous.
drop function if exists public.place_order(jsonb);
drop function if exists public.create_payment_order(uuid, jsonb);
drop function if exists public._create_order(uuid, jsonb, public.order_status);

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

  -- A regular slot: weekday, on the hour, 09.00-16.00 WIB, in the future.
  if v_mode = 'regular' and p_delivery ->> 'slot' is not null then
    v_slot := (p_delivery ->> 'slot')::timestamptz;
    v_local := v_slot at time zone 'Asia/Jakarta';
    if v_slot <= now()
       or extract(isodow from v_local) > 5
       or extract(hour from v_local) not between 9 and 16
       or extract(minute from v_local) <> 0 then
      raise exception 'Jadwal pengiriman tidak tersedia.' using errcode = '22023';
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

  -- Instant: a fee, and only for a big enough purchase (before the fee).
  if v_mode = 'instant' then
    if v_total < 50000 then
      raise exception 'Pengiriman Instan butuh belanja minimal Rp50.000.'
        using errcode = '22023';
    end if;
    v_fee := 10000;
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

-- Web app: order paid at the counter, points added right away.
create or replace function public.place_order(
  p_items jsonb, p_delivery jsonb default null) returns bigint
language plpgsql security definer set search_path = ''
as $$
declare
  v_id bigint := public._create_order(auth.uid(), p_items, 'pending', p_delivery);
  v_order public.orders;
begin
  select * into v_order from public.orders where id = v_id;
  if v_order.points_earned > 0 then
    perform public._add_points(
      v_order.user_id, v_order.points_earned, 'Poin belanja #' || v_order.id);
  end if;
  return v_order.id;
end $$;

-- Mobile app, step 1 (service role only): an order waiting for payment.
create or replace function public.create_payment_order(
  p_user uuid, p_items jsonb, p_delivery jsonb default null)
returns bigint
language plpgsql security definer set search_path = ''
as $$
declare
  v_order bigint := public._create_order(p_user, p_items, 'awaiting_payment', p_delivery);
begin
  -- Unique at Midtrans even if the database is ever reset.
  update public.orders
     set payment_ref = 'GP-' || v_order || '-'
                       || public._random_text('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', 5)
   where id = v_order;
  return v_order;
end $$;

revoke execute on function
  public._create_order(uuid, jsonb, public.order_status, jsonb),
  public.create_payment_order(uuid, jsonb, jsonb),
  public.place_order(jsonb, jsonb)
  from public, anon, authenticated;
grant execute on function public.create_payment_order(uuid, jsonb, jsonb)
  to service_role;
grant execute on function public.place_order(jsonb, jsonb) to authenticated;
