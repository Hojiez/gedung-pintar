-- HR: reset an employee's check-in for today (WIB), useful for live demos.
create or replace function public.hr_reset_today_attendance(p_employee_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_hr public.profiles;
  v_target public.profiles;
  v_today date := (now() at time zone 'Asia/Jakarta')::date;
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

  delete from public.attendance
   where user_id = p_employee_id
     and work_date = v_today;
end $$;

revoke execute on function public.hr_reset_today_attendance(uuid)
  from public, anon;
grant execute on function public.hr_reset_today_attendance(uuid)
  to authenticated;
