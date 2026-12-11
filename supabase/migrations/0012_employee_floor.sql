-- The floor an employee works on. HR picks it (from the company's floors)
-- when adding an employee; the order form starts on it. Optional, so older
-- accounts and CSV imports without a floor keep working.
--
-- Replaces create_employees from 0005: each row may carry "floor", which is
-- checked against the company's floors.

alter table public.profiles add column if not exists floor int;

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
  v_floor int;
  v_floors int[];
begin
  select * into v_hr from public.profiles where id = auth.uid();
  if v_hr.role is distinct from 'hr' or v_hr.company_id is null then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;
  if p_rows is null or jsonb_typeof(p_rows) <> 'array'
     or jsonb_array_length(p_rows) = 0 then
    raise exception 'File tidak berisi data karyawan.' using errcode = '22023';
  end if;
  select floors into v_floors from public.companies where id = v_hr.company_id;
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
      -- A floor is optional, but when given it must be one of the company's.
      v_floor := case when jsonb_typeof(v_row -> 'floor') = 'number'
                      then (v_row ->> 'floor')::numeric::int end;
      v_error := case
        when v_row ? 'floor' and jsonb_typeof(v_row -> 'floor') <> 'null'
             and (v_floor is null or not (v_floor = any (v_floors)))
          then 'Lantai ' || coalesce(v_row ->> 'floor', '?')
               || ' bukan lantai perusahaan Anda.'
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
    v_floor := case when jsonb_typeof(v_row -> 'floor') = 'number'
                    then (v_row ->> 'floor')::numeric::int end;
    v_number := 'EMP-' || lpad(v_next::text, 3, '0');
    v_next := v_next + 1;
    v_password := public._random_text(
      'abcdefghjkmnpqrstuvwxyzABCDEFGHJKLMNPQRSTUVWXYZ23456789', 10);
    v_id := public._create_auth_user(v_email, v_password);
    insert into public.profiles
      (id, building_id, company_id, role, name, email, employee_number,
       must_change_password, floor)
    values
      (v_id, v_hr.building_id, v_hr.company_id, 'employee', v_name, v_email,
       v_number, true, v_floor);
    insert into public.employee_initial_passwords (user_id, initial_password)
    values (v_id, v_password);
    insert into public.loyalty_accounts (user_id) values (v_id);
    perform public._add_points(v_id, 150, 'Bonus selamat datang');
    v_accounts := v_accounts || jsonb_build_object(
      'id', v_id, 'name', v_name, 'email', v_email,
      'employee_number', v_number, 'password', v_password, 'floor', v_floor);
  end loop;
  return jsonb_build_object('accounts', v_accounts);
end $$;
