-- Online payment with Midtrans Snap, used by the mobile app.
--
-- Flow (all money-related steps run on the server, in the "midtrans" Edge
-- Function, with the service role):
--   1. create_payment_order(user, items): the order is priced here and
--      saved as awaiting_payment, with a unique payment_ref (the Midtrans
--      order_id). No points yet.
--   2. The Edge Function asks Midtrans for a Snap payment page and saves
--      its URL in payment_url.
--   3. apply_payment(payment_ref, result): called with what the Midtrans
--      server says (webhook or status check). 'paid' adds the points, once.
--
-- The web app keeps using place_order (pay at the counter).

alter table public.orders
  add column if not exists payment_ref text unique,
  add column if not exists payment_url text,
  add column if not exists payment_type text,
  add column if not exists paid_at timestamptz;

-- Shared by place_order and create_payment_order: validates and prices the
-- items and saves the order. Returns the new order's id.
create or replace function public._create_order(
  p_user uuid, p_items jsonb, p_status public.order_status)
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

  update public.orders
     set total_rupiah = v_total, points_earned = v_total / 10000
   where id = v_order;
  return v_order;
end $$;

-- Web app: order paid at the counter, points added right away.
create or replace function public.place_order(p_items jsonb) returns bigint
language plpgsql security definer set search_path = ''
as $$
declare
  v_id bigint := public._create_order(auth.uid(), p_items, 'pending');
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
  p_user uuid, p_items jsonb)
returns bigint
language plpgsql security definer set search_path = ''
as $$
declare
  v_order bigint := public._create_order(p_user, p_items, 'awaiting_payment');
begin
  -- Unique at Midtrans even if the database is ever reset.
  update public.orders
     set payment_ref = 'GP-' || v_order || '-'
                       || public._random_text('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', 5)
   where id = v_order;
  return v_order;
end $$;

-- Mobile app, step 3 (service role only). p_result is what the Midtrans
-- server says: 'paid', 'pending' or 'failed'. Safe to call many times:
-- points are added only when the order first becomes paid.
-- Returns the order's status afterwards.
create or replace function public.apply_payment(
  p_payment_ref text, p_result text, p_payment_type text default null)
returns text
language plpgsql security definer set search_path = ''
as $$
declare
  v_order public.orders;
begin
  select * into v_order from public.orders
   where payment_ref = p_payment_ref
   for update;
  if v_order.id is null then
    raise exception 'Pesanan tidak ditemukan.' using errcode = 'P0002';
  end if;

  if p_payment_type is not null then
    update public.orders set payment_type = p_payment_type
     where id = v_order.id;
  end if;

  if p_result = 'paid' then
    -- A late payment after a cancel is still money received: honour it.
    if v_order.status in ('awaiting_payment', 'cancelled') then
      update public.orders set status = 'pending', paid_at = now()
       where id = v_order.id;
      if v_order.points_earned > 0 then
        perform public._add_points(
          v_order.user_id, v_order.points_earned,
          'Poin belanja #' || v_order.id);
      end if;
      return 'pending';
    end if;
  elsif p_result = 'failed' then
    if v_order.status = 'awaiting_payment' then
      update public.orders set status = 'cancelled' where id = v_order.id;
      return 'cancelled';
    end if;
  elsif p_result <> 'pending' then
    raise exception 'Hasil pembayaran tidak dikenal: %', p_result
      using errcode = '22023';
  end if;
  return v_order.status::text;
end $$;

revoke execute on function public._create_order(uuid, jsonb, public.order_status),
  public.create_payment_order(uuid, jsonb),
  public.apply_payment(text, text, text)
  from public, anon, authenticated;
grant execute on function public.create_payment_order(uuid, jsonb),
  public.apply_payment(text, text, text)
  to service_role;
grant execute on function public.place_order(jsonb) to authenticated;

-- The Edge Function works with the service role (server only), which
-- Supabase normally grants on every table; 0001 left it out.
grant select, insert, update, delete on all tables in schema public to service_role;
grant usage, select on all sequences in schema public to service_role;
