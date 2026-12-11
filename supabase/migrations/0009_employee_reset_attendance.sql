-- Employee: reset own check-in for today (demo purpose only)
create or replace function public.reset_today_attendance(p_employee_id uuid)
returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_user public.profiles;
  v_target public.profiles;
  v_today date := (now() at time zone 'Asia/Jakarta')::date;
begin
  select * into v_user from public.profiles where id = auth.uid();
  
  -- Employees can reset their own attendance for demo
  if v_user.id = p_employee_id and v_user.role = 'employee' then
    delete from public.attendance
     where user_id = p_employee_id
       and work_date = v_today;
    return;
  end if;
  
  -- HR can reset any employee in their company
  if v_user.role = 'hr' and v_user.company_id is not null then
    select * into v_target from public.profiles where id = p_employee_id;
    if found and v_target.role = 'employee'
       and v_target.company_id = v_user.company_id then
      delete from public.attendance
       where user_id = p_employee_id
         and work_date = v_today;
      return;
    end if;
  end if;
  
  raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
end $$;

revoke execute on function public.reset_today_attendance(uuid)
  from public, anon;
grant execute on function public.reset_today_attendance(uuid)
  to authenticated;

