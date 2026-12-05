-- Gedung Pintar database: tables, access rules (RLS) and the functions that
-- change data.
--
-- Rules of thumb:
-- * The app may only READ tables, and Row Level Security decides which rows.
--   Every change goes through a function below, which checks the caller and
--   the input on the server. Nobody can give themselves points from the app.
-- * Each company only sees its own data. "My" company, building and role
--   always come from the logged-in user's profile, never from the request.
--
-- Run once on a new project (SQL Editor -> paste -> Run), then 0002_seed.sql.

-- crypt() and gen_random_bytes(); Supabase keeps them in "extensions".
create extension if not exists pgcrypto with schema extensions;

-- ---------------------------------------------------------------- types

create type public.user_role as enum ('admin_gedung', 'hr', 'employee');
create type public.service_category as enum ('galon', 'vending', 'market', 'laundry');
create type public.reward_category as enum ('food', 'parking', 'laundry', 'merchandise');
create type public.order_status as enum ('pending', 'done');

-- ---------------------------------------------------------------- tables

create table public.buildings (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  latitude double precision not null,
  longitude double precision not null,
  radius_meters double precision not null default 100
);

create table public.companies (
  id uuid primary key default gen_random_uuid(),
  building_id uuid not null references public.buildings (id),
  name text not null,
  floors int[] not null default '{}',
  -- Next automatic employee number (EMP-001, EMP-002, ...).
  next_employee_number int not null default 1
);

-- One row per login (auth.users), with the person's role and company.
create table public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  building_id uuid not null references public.buildings (id),
  company_id uuid references public.companies (id),
  role public.user_role not null,
  name text not null check (char_length(name) between 1 and 60),
  email text not null unique,
  employee_number text,
  created_at timestamptz not null default now(),
  unique (company_id, employee_number),
  -- Only the building admin has no company.
  check ((role = 'admin_gedung') = (company_id is null))
);

create table public.loyalty_accounts (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  points int not null default 0 check (points >= 0)
);

create table public.loyalty_transactions (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  amount int not null check (amount <> 0),
  reason text not null,
  created_at timestamptz not null default now()
);
create index on public.loyalty_transactions (user_id, created_at desc);

create table public.services (
  id uuid primary key default gen_random_uuid(),
  building_id uuid not null references public.buildings (id),
  name text not null,
  price_rupiah int not null check (price_rupiah >= 0),
  category public.service_category not null,
  is_active boolean not null default true
);

create table public.orders (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  building_id uuid not null references public.buildings (id),
  status public.order_status not null default 'pending',
  total_rupiah int not null default 0,
  points_earned int not null default 0,
  created_at timestamptz not null default now()
);
create index on public.orders (user_id, created_at desc);
create index on public.orders (building_id, created_at desc);

-- Name and price are copied at order time, so old orders keep their price.
create table public.order_items (
  order_id bigint not null references public.orders (id) on delete cascade,
  line_no int not null,
  service_id uuid not null references public.services (id),
  name text not null,
  price_rupiah int not null,
  quantity int not null check (quantity between 1 and 50),
  primary key (order_id, line_no)
);

create table public.attendance (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  company_id uuid not null references public.companies (id),
  building_id uuid not null references public.buildings (id),
  check_in_at timestamptz not null default now(),
  -- The day in Indonesian (WIB) time: one check-in per person per day.
  work_date date not null,
  unique (user_id, work_date)
);
create index on public.attendance (company_id, check_in_at desc);

create table public.rewards (
  id uuid primary key default gen_random_uuid(),
  building_id uuid not null references public.buildings (id),
  name text not null,
  description text not null default '',
  cost_points int not null check (cost_points > 0),
  category public.reward_category not null,
  is_active boolean not null default true
);

create table public.redemptions (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles (id) on delete cascade,
  building_id uuid not null references public.buildings (id),
  reward_id uuid not null references public.rewards (id),
  reward_name text not null,
  cost_points int not null,
  voucher_code text not null unique,
  created_at timestamptz not null default now()
);
create index on public.redemptions (user_id, created_at desc);

-- ------------------------------------------------- who is the caller?
-- security definer: these read profiles without going through RLS, which
-- would otherwise call itself in a loop.

create function public.my_role() returns public.user_role
language sql stable security definer set search_path = ''
as $$ select role from public.profiles where id = auth.uid() $$;

create function public.my_company_id() returns uuid
language sql stable security definer set search_path = ''
as $$ select company_id from public.profiles where id = auth.uid() $$;

create function public.my_building_id() returns uuid
language sql stable security definer set search_path = ''
as $$ select building_id from public.profiles where id = auth.uid() $$;

-- ------------------------------------------------- read access (RLS)

alter table public.buildings enable row level security;
alter table public.companies enable row level security;
alter table public.profiles enable row level security;
alter table public.loyalty_accounts enable row level security;
alter table public.loyalty_transactions enable row level security;
alter table public.services enable row level security;
alter table public.orders enable row level security;
alter table public.order_items enable row level security;
alter table public.attendance enable row level security;
alter table public.rewards enable row level security;
alter table public.redemptions enable row level security;

create policy "own building" on public.buildings
  for select to authenticated using (id = public.my_building_id());

create policy "own company, or all companies for the building admin"
  on public.companies for select to authenticated
  using (
    id = public.my_company_id()
    or (public.my_role() = 'admin_gedung'
        and building_id = public.my_building_id())
  );

create policy "own profile, or the company's people for HR"
  on public.profiles for select to authenticated
  using (
    id = auth.uid()
    or (public.my_role() = 'hr' and company_id = public.my_company_id())
  );

create policy "own points" on public.loyalty_accounts
  for select to authenticated using (user_id = auth.uid());

create policy "own point history" on public.loyalty_transactions
  for select to authenticated using (user_id = auth.uid());

create policy "services in my building" on public.services
  for select to authenticated
  using (building_id = public.my_building_id() and is_active);

create policy "own orders, or all in the building for the building admin"
  on public.orders for select to authenticated
  using (
    user_id = auth.uid()
    or (public.my_role() = 'admin_gedung'
        and building_id = public.my_building_id())
  );

-- Items follow their order: the subquery is itself filtered by RLS.
create policy "items of orders I can see" on public.order_items
  for select to authenticated
  using (exists (select 1 from public.orders o where o.id = order_id));

create policy "own check-ins, or the company's for HR" on public.attendance
  for select to authenticated
  using (
    user_id = auth.uid()
    or (public.my_role() = 'hr' and company_id = public.my_company_id())
  );

create policy "rewards in my building" on public.rewards
  for select to authenticated
  using (building_id = public.my_building_id() and is_active);

create policy "own vouchers" on public.redemptions
  for select to authenticated using (user_id = auth.uid());

-- Logged-in users may read (RLS filters the rows); nobody may write directly.
revoke all on all tables in schema public from anon, authenticated;
grant select on all tables in schema public to authenticated;

-- ------------------------------------------------- internal helpers
-- Not callable from the app (execute is revoked at the end).

-- Adds (or with a negative amount, takes) points and records why.
create function public._add_points(p_user uuid, p_amount int, p_reason text)
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  update public.loyalty_accounts
     set points = points + p_amount
   where user_id = p_user;
  if not found then
    raise exception 'Akun poin tidak ditemukan.' using errcode = 'P0002';
  end if;
  insert into public.loyalty_transactions (user_id, amount, reason)
  values (p_user, p_amount, p_reason);
end $$;

-- Random text from an alphabet without look-alikes (0/O, 1/l/I).
create function public._random_text(p_alphabet text, p_length int)
returns text
language plpgsql volatile set search_path = ''
as $$
declare
  v_bytes bytea := extensions.gen_random_bytes(p_length);
  v_out text := '';
begin
  for i in 0 .. p_length - 1 loop
    v_out := v_out || substr(
      p_alphabet, get_byte(v_bytes, i) % char_length(p_alphabet) + 1, 1);
  end loop;
  return v_out;
end $$;

-- Creates a Supabase Auth login with a confirmed email and a password.
-- Same rows as an account created in the dashboard (Authentication -> Add
-- user). The empty strings matter: Supabase Auth cannot read NULL there.
create function public._create_auth_user(p_email text, p_password text)
returns uuid
language plpgsql security definer set search_path = ''
as $$
declare
  v_id uuid := gen_random_uuid();
begin
  insert into auth.users (
    instance_id, id, aud, role, email, encrypted_password,
    email_confirmed_at, raw_app_meta_data, raw_user_meta_data,
    created_at, updated_at,
    confirmation_token, recovery_token, email_change_token_new, email_change
  ) values (
    '00000000-0000-0000-0000-000000000000', v_id,
    'authenticated', 'authenticated', p_email,
    extensions.crypt(p_password, extensions.gen_salt('bf')),
    now(), '{"provider":"email","providers":["email"]}', '{}',
    now(), now(),
    '', '', '', ''
  );
  insert into auth.identities (
    id, user_id, provider_id, provider, identity_data,
    last_sign_in_at, created_at, updated_at
  ) values (
    gen_random_uuid(), v_id, v_id::text, 'email',
    jsonb_build_object('sub', v_id::text, 'email', p_email,
                       'email_verified', true),
    now(), now(), now()
  );
  return v_id;
end $$;

-- Saves a check-in at p_at and adds the streak bonus when it completes the
-- week (all five workdays, Monday to Friday, in WIB time).
-- Bonus: week 1 = 20, week 2 = 30, week 3 = 40, then 50 per week.
create function public._record_check_in(p_user uuid, p_at timestamptz)
returns bigint
language plpgsql security definer set search_path = ''
as $$
declare
  v_profile public.profiles;
  v_day date := (p_at at time zone 'Asia/Jakarta')::date;
  v_week date;
  v_weeks int := 0;
  v_id bigint;
begin
  select * into v_profile from public.profiles where id = p_user;
  if v_profile.company_id is null then
    raise exception 'Hanya karyawan perusahaan yang bisa absen.'
      using errcode = '42501';
  end if;
  insert into public.attendance
    (user_id, company_id, building_id, check_in_at, work_date)
  values
    (p_user, v_profile.company_id, v_profile.building_id, p_at, v_day)
  on conflict (user_id, work_date) do nothing
  returning id into v_id;
  if v_id is null then
    raise exception 'Anda sudah absen hari ini.' using errcode = '22023';
  end if;

  -- Weekend check-ins are allowed but do not count.
  if extract(isodow from v_day) > 5 then
    return v_id;
  end if;
  v_week := v_day - (extract(isodow from v_day)::int - 1);
  -- Count complete weeks back from this one. If this week is not complete
  -- yet, the first loop round stops and there is no bonus.
  loop
    exit when (
      select count(*) from public.attendance
       where user_id = p_user
         and work_date between v_week and v_week + 4
    ) < 5;
    v_weeks := v_weeks + 1;
    v_week := v_week - 7;
  end loop;
  if v_weeks > 0 then
    perform public._add_points(
      p_user, least(20 + 10 * (v_weeks - 1), 50),
      'Bonus streak minggu ke-' || v_weeks);
  end if;
  return v_id;
end $$;

-- ------------------------------------------------- functions for the app
-- Errors use SQLSTATE codes the app maps to messages:
--   22023 invalid input, P0002 not found, 42501 no access,
--   GP001 not enough points (detail holds {"required":..,"available":..}).

-- Buys services. p_items: [{"service_id": "...", "quantity": 2}, ...].
-- Prices come from the services table, never from the app.
-- Payment is still simulated, so the order is paid right away and earns
-- 1 point per Rp10.000.
create function public.place_order(p_items jsonb) returns bigint
language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_profile public.profiles;
  v_service public.services;
  v_line jsonb;
  v_qty int;
  v_no int := 0;
  v_total int := 0;
  v_points int;
  v_order bigint;
begin
  select * into v_profile from public.profiles where id = v_user;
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
  if not exists (select 1 from public.loyalty_accounts where user_id = v_user)
  then
    raise exception 'Akun poin tidak ditemukan.' using errcode = 'P0002';
  end if;

  insert into public.orders (user_id, building_id)
  values (v_user, v_profile.building_id)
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
    -- Only active services of the caller's own building.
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

  v_points := v_total / 10000;
  update public.orders
     set total_rupiah = v_total, points_earned = v_points
   where id = v_order;
  if v_points > 0 then
    perform public._add_points(v_user, v_points, 'Poin belanja #' || v_order);
  end if;
  return v_order;
end $$;

-- Spends points on a reward and returns the new voucher's id.
create function public.redeem_reward(p_reward_id uuid) returns bigint
language plpgsql security definer set search_path = ''
as $$
declare
  v_user uuid := auth.uid();
  v_building uuid := public.my_building_id();
  v_reward public.rewards;
  v_points int;
  v_id bigint;
begin
  select * into v_reward from public.rewards
   where id = p_reward_id and building_id = v_building and is_active;
  if v_reward.id is null then
    raise exception 'Hadiah tidak ditemukan.' using errcode = 'P0002';
  end if;
  -- Lock the balance so two redemptions at once cannot both pass.
  select points into v_points from public.loyalty_accounts
   where user_id = v_user for update;
  if v_points is null then
    raise exception 'Akun poin tidak ditemukan.' using errcode = 'P0002';
  end if;
  if v_points < v_reward.cost_points then
    raise exception 'Poin tidak cukup.' using
      errcode = 'GP001',
      detail = jsonb_build_object('required', v_reward.cost_points,
                                  'available', v_points)::text;
  end if;

  perform public._add_points(v_user, -v_reward.cost_points,
                             'Tukar: ' || v_reward.name);
  insert into public.redemptions
    (user_id, building_id, reward_id, reward_name, cost_points, voucher_code)
  values
    (v_user, v_building, v_reward.id, v_reward.name, v_reward.cost_points,
     'GP-' || public._random_text('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', 6))
  returning id into v_id;
  return v_id;
end $$;

-- Today's check-in (placeholder: no GPS or face check yet).
create function public.check_in() returns bigint
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'Silakan masuk dulu.' using errcode = '42501';
  end if;
  return public._record_check_in(auth.uid(), now());
end $$;

-- HR creates employee accounts in their own company: one from the form, or
-- many from a CSV file. p_rows: [{"name": "...", "email": "..."}, ...].
-- All or nothing: if any row is invalid, nothing is saved and the result is
--   {"errors": [{"row": 3, "message": "..."}]}   (row 2 = first data line)
-- otherwise
--   {"accounts": [{"id", "name", "email", "employee_number", "password"}]}
-- Employee numbers are automatic (EMP-001, EMP-002, ... per company) and
-- each account starts with a 150-point welcome bonus.
create function public.create_employees(p_rows jsonb) returns jsonb
language plpgsql security definer set search_path = ''
as $$
declare
  v_hr public.profiles;
  v_row jsonb;
  v_index int := 0;
  v_name text;
  v_email text;
  v_seen text[] := '{}';
  v_errors jsonb := '[]';
  v_accounts jsonb := '[]';
  v_count int;
  v_next int;
  v_number text;
  v_password text;
  v_id uuid;
begin
  select * into v_hr from public.profiles where id = auth.uid();
  if v_hr.role is distinct from 'hr' or v_hr.company_id is null then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;
  if p_rows is null or jsonb_typeof(p_rows) <> 'array'
     or jsonb_array_length(p_rows) = 0 then
    raise exception 'File tidak berisi data karyawan.' using errcode = '22023';
  end if;
  v_count := jsonb_array_length(p_rows);
  if v_count > 500 then
    raise exception 'Maksimal 500 karyawan per file.' using errcode = '22023';
  end if;

  -- 1. Check every row first, without saving anything.
  for v_row in select * from jsonb_array_elements(p_rows) loop
    v_index := v_index + 1;
    v_name := btrim(coalesce(v_row ->> 'name', ''));
    v_email := lower(btrim(coalesce(v_row ->> 'email', '')));
    declare
      v_error text;
    begin
      v_error := case
        when v_name = '' then 'Nama wajib diisi.'
        when char_length(v_name) > 60 then 'Nama maksimal 60 karakter.'
        when v_email !~ '^[^@\s]+@[^@\s]+\.[^@\s]+$'
          then 'Format email tidak valid.'
        when v_email = any (v_seen)
          or exists (select 1 from auth.users u where lower(u.email) = v_email)
          then 'Email ' || v_email || ' sudah dipakai.'
      end;
      if v_error is not null then
        v_errors := v_errors || jsonb_build_object(
          'row', v_index + 1, 'message', v_error);
      end if;
    end;
    v_seen := v_seen || v_email;
  end loop;
  if jsonb_array_length(v_errors) > 0 then
    return jsonb_build_object('errors', v_errors);
  end if;

  -- 2. Reserve the employee numbers in one step.
  update public.companies
     set next_employee_number = next_employee_number + v_count
   where id = v_hr.company_id
  returning next_employee_number - v_count into v_next;

  -- 3. Create every account.
  for v_row in select * from jsonb_array_elements(p_rows) loop
    v_name := btrim(v_row ->> 'name');
    v_email := lower(btrim(v_row ->> 'email'));
    v_number := 'EMP-' || lpad(v_next::text, 3, '0');
    v_next := v_next + 1;
    v_password := public._random_text(
      'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789', 10);
    v_id := public._create_auth_user(v_email, v_password);
    insert into public.profiles
      (id, building_id, company_id, role, name, email, employee_number)
    values
      (v_id, v_hr.building_id, v_hr.company_id, 'employee', v_name, v_email,
       v_number);
    insert into public.loyalty_accounts (user_id) values (v_id);
    perform public._add_points(v_id, 150, 'Bonus selamat datang');
    v_accounts := v_accounts || jsonb_build_object(
      'id', v_id, 'name', v_name, 'email', v_email,
      'employee_number', v_number, 'password', v_password);
  end loop;
  return jsonb_build_object('accounts', v_accounts);
end $$;

-- ------------------------------------------------- who may call what

revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function
  public.my_role(), public.my_company_id(), public.my_building_id(),
  public.place_order(jsonb), public.redeem_reward(uuid), public.check_in(),
  public.create_employees(jsonb)
  to authenticated;

-- Points update live in the app (Supabase Realtime, filtered by RLS).
do $$
begin
  if exists (select 1 from pg_publication where pubname = 'supabase_realtime')
  then
    alter publication supabase_realtime add table public.loyalty_accounts;
  end if;
end $$;
