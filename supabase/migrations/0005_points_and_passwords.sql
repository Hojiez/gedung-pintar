-- Admin manual points adjustment, HR initial-password view, mandatory first
-- password change, and HR-triggered in-app password reset notification.

alter table public.profiles
  add column if not exists must_change_password boolean not null default false,
  add column if not exists password_reset_requested_at timestamptz;

-- Initial temporary passwords stored separately from profiles so employees
-- cannot read anyone else's and HR can only inspect them via RPC while
-- must_change_password is still true.
create table if not exists public.employee_initial_passwords (
  user_id uuid primary key references public.profiles (id) on delete cascade,
  initial_password text not null,
  created_at timestamptz not null default now()
);

alter table public.employee_initial_passwords enable row level security;
revoke all on public.employee_initial_passwords from anon, authenticated;

-- Update create_employees so newly created accounts require password change
-- on first login and save their initial password for HR to view.
create or replace function public.create_employees(p_rows jsonb) returns jsonb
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
      (id, building_id, company_id, role, name, email, employee_number,
       must_change_password)
    values
      (v_id, v_hr.building_id, v_hr.company_id, 'employee', v_name, v_email,
       v_number, true);
    insert into public.employee_initial_passwords (user_id, initial_password)
    values (v_id, v_password);
    insert into public.loyalty_accounts (user_id) values (v_id);
    perform public._add_points(v_id, 150, 'Bonus selamat datang');
    v_accounts := v_accounts || jsonb_build_object(
      'id', v_id, 'name', v_name, 'email', v_email,
      'employee_number', v_number, 'password', v_password);
  end loop;
  return jsonb_build_object('accounts', v_accounts);
end $$;

-- Building admin: list all employees in the admin's building with their
-- company name and current points balance.
create or replace function public.list_building_employee_points()
returns table (
  user_id uuid,
  name text,
  email text,
  employee_number text,
  company_id uuid,
  company_name text,
  points int
)
language plpgsql security definer set search_path = ''
as $$
declare
  v_admin public.profiles;
begin
  select * into v_admin from public.profiles where id = auth.uid();
  if v_admin.role is distinct from 'admin_gedung' then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;

  return query
  select
    p.id,
    p.name,
    p.email,
    p.employee_number,
    p.company_id,
    coalesce(c.name, ''),
    coalesce(la.points, 0)
  from public.profiles p
  left join public.companies c on c.id = p.company_id
  left join public.loyalty_accounts la on la.user_id = p.id
  where p.building_id = v_admin.building_id
    and p.role = 'employee'
  order by c.name, p.employee_number, p.name;
end $$;

-- Building admin: add, subtract, or set an employee's points with a reason.
create or replace function public.admin_adjust_points(
  p_user_id uuid,
  p_mode text,
  p_amount int,
  p_reason text
) returns int
language plpgsql security definer set search_path = ''
as $$
declare
  v_admin public.profiles;
  v_target public.profiles;
  v_reason text := btrim(coalesce(p_reason, ''));
  v_current int;
  v_delta int;
  v_next int;
begin
  select * into v_admin from public.profiles where id = auth.uid();
  if v_admin.role is distinct from 'admin_gedung' then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;

  if v_reason = '' then
    raise exception 'Alasan wajib diisi.' using errcode = '22023';
  end if;

  select * into v_target from public.profiles where id = p_user_id;
  if not found or v_target.role <> 'employee'
     or v_target.building_id <> v_admin.building_id then
    raise exception 'Karyawan tidak ditemukan.' using errcode = 'P0002';
  end if;

  select points into v_current
    from public.loyalty_accounts
   where user_id = p_user_id
   for update;
  if not found then
    raise exception 'Akun poin tidak ditemukan.' using errcode = 'P0002';
  end if;

  if p_mode = 'add' then
    if p_amount is null or p_amount <= 0 then
      raise exception 'Jumlah poin harus lebih dari 0.' using errcode = '22023';
    end if;
    v_delta := p_amount;
  elsif p_mode = 'subtract' then
    if p_amount is null or p_amount <= 0 then
      raise exception 'Jumlah poin harus lebih dari 0.' using errcode = '22023';
    end if;
    v_delta := -p_amount;
  elsif p_mode = 'set' then
    if p_amount is null or p_amount < 0 then
      raise exception 'Target poin tidak boleh kurang dari 0.' using errcode = '22023';
    end if;
    v_delta := p_amount - v_current;
  else
    raise exception 'Mode penyesuaian poin tidak valid.' using errcode = '22023';
  end if;

  v_next := v_current + v_delta;
  if v_next < 0 then
    raise exception 'Poin tidak boleh kurang dari 0.' using errcode = '22023';
  end if;

  if v_delta <> 0 then
    perform public._add_points(p_user_id, v_delta, v_reason);
  end if;

  return v_next;
end $$;

-- HR: view the initial password of a single employee in their company,
-- only while must_change_password is still true.
create or replace function public.get_employee_initial_password(p_employee_id uuid)
returns text
language plpgsql security definer set search_path = ''
as $$
declare
  v_hr public.profiles;
  v_target public.profiles;
  v_password text;
begin
  select * into v_hr from public.profiles where id = auth.uid();
  if v_hr.role is distinct from 'hr' or v_hr.company_id is null then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;

  select * into v_target from public.profiles where id = p_employee_id;
  if not found or v_target.role <> 'employee'
     or v_target.company_id <> v_hr.company_id then
    raise exception 'Karyawan tidak ditemukan.' using errcode = 'P0002';
  end if;

  if not v_target.must_change_password then
    return null;
  end if;

  select initial_password into v_password
    from public.employee_initial_passwords
   where user_id = p_employee_id;

  return v_password;
end $$;

-- HR: flag an employee account so their mobile app notifies and requires them
-- to reset their password.
create or replace function public.request_employee_password_reset(p_employee_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_hr public.profiles;
  v_target public.profiles;
begin
  select * into v_hr from public.profiles where id = auth.uid();
  if v_hr.role is distinct from 'hr' or v_hr.company_id is null then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;

  select * into v_target from public.profiles where id = p_employee_id;
  if not found or v_target.role <> 'employee'
     or v_target.company_id <> v_hr.company_id then
    raise exception 'Karyawan tidak ditemukan.' using errcode = 'P0002';
  end if;

  update public.profiles
     set password_reset_requested_at = now()
   where id = p_employee_id;
end $$;

-- Logged-in user: clears mandatory password change and reset request flags
-- after updating their password in Supabase Auth.
create or replace function public.complete_password_change()
returns void
language plpgsql security definer set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;

  update public.profiles
     set must_change_password = false,
         password_reset_requested_at = null
   where id = auth.uid();

  delete from public.employee_initial_passwords
   where user_id = auth.uid();
end $$;

revoke execute on function
  public.list_building_employee_points(),
  public.admin_adjust_points(uuid, text, int, text),
  public.get_employee_initial_password(uuid),
  public.request_employee_password_reset(uuid),
  public.complete_password_change()
  from public, anon;

grant execute on function
  public.list_building_employee_points(),
  public.admin_adjust_points(uuid, text, int, text),
  public.get_employee_initial_password(uuid),
  public.request_employee_password_reset(uuid),
  public.complete_password_change()
  to authenticated;
