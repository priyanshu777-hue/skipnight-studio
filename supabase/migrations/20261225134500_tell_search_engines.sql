-- Tells Bing and the other search engines that use IndexNow about new, changed and removed pages, once an hour.
-- It compares the site's own sitemap with the one from an hour before. The key is public on purpose: it only proves the site is ours.
create table public.search_pings (url text primary key, lastmod text not null, gone boolean not null default false, sent_at timestamptz not null default now());
alter table public.search_pings enable row level security;
revoke all on public.search_pings from anon, authenticated;

create or replace function public.tell_search_engines() returns integer language plpgsql security definer set search_path to '' as $$
declare map text; list text[];
begin
  select h.content into map from net._http_response h join public.search_pings p on p.url = '#request' and h.id = p.lastmod::bigint where h.status_code = 200 and h.content like '%</urlset>%';
  if map is not null then
    with pages as (select m[1] as url, m[2] as d from regexp_matches(map, '<loc>([^<]+)</loc><lastmod>([0-9-]+)</lastmod>', 'g') m),
    fresh as (insert into public.search_pings as s (url, lastmod) select url, d from pages on conflict (url) do update set lastmod = excluded.lastmod, gone = false, sent_at = now() where s.lastmod <> excluded.lastmod or s.gone returning url),
    removed as (update public.search_pings s set gone = true, sent_at = now() where not s.gone and s.url <> '#request' and not exists (select 1 from pages p where p.url = s.url) returning url)
    select array_agg(url) into list from (select url from fresh union all select url from removed) x;
    if list is not null then
      perform net.http_post(url := 'https://api.indexnow.org/indexnow', headers := '{"Content-Type":"application/json; charset=utf-8"}'::jsonb,
        body := jsonb_build_object('host', 'skipnight.com', 'key', '6ffdd6ae17e484b4f8bfc16dfb1acfe4', 'keyLocation', 'https://skipnight.com/6ffdd6ae17e484b4f8bfc16dfb1acfe4.txt', 'urlList', to_jsonb(list[1:10000])));
    end if;
  end if;
  insert into public.search_pings (url, lastmod) values ('#request', net.http_get('https://skipnight.com/sitemap.xml')::text) on conflict (url) do update set lastmod = excluded.lastmod, sent_at = now();
  return coalesce(array_length(list, 1), 0);
end $$;
revoke all on function public.tell_search_engines() from public, anon, authenticated;
select cron.schedule('skipnight-search-engines', '17 * * * *', 'select public.tell_search_engines()');
