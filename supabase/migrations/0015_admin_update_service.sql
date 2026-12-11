-- Building admin: edit a product/service of the active building (name, price,
-- category). Past orders keep the name and price they were bought at, because
-- order_items stores its own copy.

create or replace function public.admin_update_service(
  p_id uuid,
  p_name text,
  p_price_rupiah int,
  p_category public.service_category
) returns void
language plpgsql security definer set search_path = ''
as $$
declare
  v_admin public.profiles;
  v_name text := btrim(coalesce(p_name, ''));
begin
  select * into v_admin from public.profiles where id = auth.uid();
  if v_admin.role is distinct from 'admin_gedung' then
    raise exception 'Anda tidak memiliki akses.' using errcode = '42501';
  end if;
  if v_name = '' then
    raise exception 'Nama produk/layanan wajib diisi.' using errcode = '22023';
  end if;
  if p_price_rupiah is null or p_price_rupiah < 0 then
    raise exception 'Harga tidak boleh negatif.' using errcode = '22023';
  end if;

  update public.services
     set name = v_name, price_rupiah = p_price_rupiah, category = p_category
   where id = p_id and building_id = v_admin.building_id;
  if not found then
    raise exception 'Produk tidak ditemukan di gedung ini.' using errcode = 'P0002';
  end if;
end $$;

revoke execute on function
  public.admin_update_service(uuid, text, int, public.service_category)
  from public, anon;
grant execute on function
  public.admin_update_service(uuid, text, int, public.service_category)
  to authenticated;
