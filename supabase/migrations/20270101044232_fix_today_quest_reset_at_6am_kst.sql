-- 하루의 시작을 한국 시간 오전 6시로 본다 (기존: UTC 자정 = 한국 시간 오전 9시)
create or replace function public.get_today_quest()
returns setof quests
language sql
as $function$
    select *
    from public.quests
    order by date
    offset (
        extract(doy from (now() at time zone 'Asia/Seoul') - interval '6 hours')::int %
        (select count(*) from public.quests)
    )
    limit 1;
$function$;
