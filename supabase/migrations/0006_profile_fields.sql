-- Profile customization: optional avatar URL and phone number, editable by
-- the logged-in user via RPC.

alter table public.profiles
  add column if not exists avatar_url text,
  add column if not exists phone text;

create or replace function public.update_my_profile(
  p_name text,
  p_phone text default null,
  p_avatar_url text default null
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_name text := btrim(coalesce(p_name, ''));
  v_phone text := nullif(btrim(coalesce(p_phone, '')), '');
  v_avatar text := nullif(btrim(coalesce(p_avatar_url, '')), '');
begin
  if auth.uid() is null then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;

  if v_name = '' then
    raise exception 'Nama wajib diisi.' using errcode = '22023';
  end if;
  if char_length(v_name) > 60 then
    raise exception 'Nama maksimal 60 karakter.' using errcode = '22023';
  end if;

  if v_avatar is not null and v_avatar !~ '^https?://' then
    raise exception 'Link foto profil harus diawali http:// atau https://.'
      using errcode = '22023';
  end if;

  update public.profiles
     set name = v_name,
         phone = v_phone,
         avatar_url = v_avatar
   where id = auth.uid();
end $$;

revoke execute on function public.update_my_profile(text, text, text)
  from public, anon;
grant execute on function public.update_my_profile(text, text, text)
  to authenticated;
