-- Chạy một lần trong Supabase > SQL Editor (sau supabase.sql)
create or replace function public.book_online(p_name text, p_phone text, p_d date, p_t time, p_note text default '')
returns void language plpgsql security definer set search_path = '' as $$
declare
  now_vn timestamp := now() at time zone 'Asia/Ho_Chi_Minh';
  phone text := regexp_replace(coalesce(p_phone,''), '\D', '', 'g');
begin
  if length(trim(coalesce(p_name,''))) not between 1 and 60 or length(phone) not between 9 and 11
     or length(coalesce(p_note,'')) > 300 then raise exception 'INVALID'; end if;
  if p_d is null or p_t is null or p_d + p_t < now_vn or p_d > now_vn::date + 60 then raise exception 'BAD_DATE'; end if;
  if p_t < '09:00' or p_t > '20:00' then raise exception 'BAD_HOUR'; end if;
  if (select count(*) from public.settings where id like 'bk:%'
      and regexp_replace(data->>'phone', '\D', '', 'g') = phone and data->>'d' >= now_vn::date::text) >= 3
    then raise exception 'TOO_MANY'; end if;
  if (select count(*) from public.settings where id like 'bk:%'
      and (data->>'online_at')::timestamptz > now() - interval '1 hour') >= 30
    then raise exception 'BUSY'; end if;
  insert into public.settings (id, data) values ('bk:' || gen_random_uuid(), jsonb_build_object(
    'name', trim(p_name), 'phone', phone, 'd', p_d::text, 't', to_char(p_t, 'HH24:MI'),
    'note', 'Đặt online, cần xác nhận. ' || coalesce(p_note,''), 'online_at', now()));
end $$;
revoke all on function public.book_online(text,text,date,time,text) from public;
grant execute on function public.book_online(text,text,date,time,text) to anon, authenticated;
