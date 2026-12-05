-- Demo data, the same as the app's mock data. Run once after
-- 0001_schema.sql. All names are fictional and the .test emails never reach
-- a real mailbox. Every demo account's password is demo1234.
--
-- Stops without changing anything if the demo building already exists.

do $$
declare
  v_building constant uuid := 'b0000000-0000-4000-8000-000000000001';
  v_cmp_a constant uuid := 'c0000000-0000-4000-8000-00000000000a';
  v_cmp_b constant uuid := 'c0000000-0000-4000-8000-00000000000b';
  v_cmp_c constant uuid := 'c0000000-0000-4000-8000-00000000000c';
  v_user record;
  v_id uuid;
  v_today date := (now() at time zone 'Asia/Jakarta')::date;
  v_monday date;
  v_day date;
begin
  if exists (select 1 from public.buildings where id = v_building) then
    raise notice 'Demo data already there, nothing to do.';
    return;
  end if;

  insert into public.buildings (id, name, latitude, longitude, radius_meters)
  values (v_building, 'Menara Demo', -6.2, 106.8, 100);

  insert into public.companies (id, building_id, name, floors, next_employee_number)
  values
    (v_cmp_a, v_building, 'PT Contoh Satu', '{3,4}', 3),
    (v_cmp_b, v_building, 'PT Contoh Dua', '{5}', 2),
    (v_cmp_c, v_building, 'PT Contoh Tiga', '{6,7}', 1);

  for v_user in
    select * from (values
      ('admin@menara-demo.test', 'Admin Gedung Demo', 'admin_gedung'::public.user_role, null::uuid, null::text),
      ('hr@contoh-satu.test',    'HR Demo Satu',      'hr',       v_cmp_a, 'HR-001'),
      ('a1@contoh-satu.test',    'Karyawan Demo A1',  'employee', v_cmp_a, 'EMP-001'),
      ('a2@contoh-satu.test',    'Karyawan Demo A2',  'employee', v_cmp_a, 'EMP-002'),
      ('hr@contoh-dua.test',     'HR Demo Dua',       'hr',       v_cmp_b, 'HR-001'),
      ('b1@contoh-dua.test',     'Karyawan Demo B1',  'employee', v_cmp_b, 'EMP-001')
    ) as u (email, name, role, company_id, employee_number)
  loop
    v_id := public._create_auth_user(v_user.email, 'demo1234');
    insert into public.profiles
      (id, building_id, company_id, role, name, email, employee_number)
    values
      (v_id, v_building, v_user.company_id, v_user.role, v_user.name,
       v_user.email, v_user.employee_number);
    -- Every company member gets a points account with a welcome bonus.
    if v_user.company_id is not null then
      insert into public.loyalty_accounts (user_id) values (v_id);
      perform public._add_points(v_id, 150, 'Bonus selamat datang');
    end if;
  end loop;

  insert into public.services (building_id, name, price_rupiah, category)
  values
    (v_building, 'Galon Air Mineral 19L', 20000, 'galon'),
    (v_building, 'Minuman Kaleng', 8000, 'vending'),
    (v_building, 'Snack Ringan', 5000, 'vending'),
    (v_building, 'Roti Isi', 12000, 'market'),
    (v_building, 'Cuci Kering per kg', 15000, 'laundry');

  insert into public.rewards
    (building_id, name, description, cost_points, category)
  values
    (v_building, 'Cuci Kering Gratis 1 kg', 'Senilai Rp15.000 di laundry gedung.', 100, 'laundry'),
    (v_building, 'Voucher Kopi', 'Senilai Rp25.000 di kafe lobi.', 150, 'food'),
    (v_building, 'Parkir Gratis 1 Hari', 'Berlaku untuk mobil atau motor.', 200, 'parking'),
    (v_building, 'Voucher Makan Siang', 'Senilai Rp50.000 di food court.', 300, 'food'),
    (v_building, 'Tumbler Gedung Pintar', 'Merchandise resmi gedung.', 500, 'merchandise');

  -- Check-ins on every workday of the last two weeks and this week before
  -- today, at 08:05 WIB, so the streak and its bonuses show in the demo.
  v_monday := v_today - (extract(isodow from v_today)::int - 1);
  for v_user in
    select id from public.profiles where company_id is not null
  loop
    v_day := v_monday - 14;
    while v_day < v_today loop
      if extract(isodow from v_day) <= 5 then
        perform public._record_check_in(
          v_user.id, (v_day + time '08:05') at time zone 'Asia/Jakarta');
      end if;
      v_day := v_day + 1;
    end loop;
  end loop;
end $$;
