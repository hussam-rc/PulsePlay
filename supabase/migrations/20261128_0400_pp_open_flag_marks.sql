-- Open Answer: offensive-word flag must not depend on the database locale.
-- Found in the post-release reproducibility check (28 Nov 2026): production runs PostgreSQL 17 with the ICU locale
-- provider, where Arabic vowel marks (harakat) are not [:alnum:]. pp._open_flag split the text into words BEFORE
-- removing the marks, so a blocked Arabic word written with vowel marks (e.g. حَقِير) was split into fragments and
-- not held back for the host. libc locales (CI, local) treat the marks as letters, so tests did not see it.
-- Fix: remove Arabic vowel marks and tatweel first, then split. Same blocklist; no other behaviour changes.
-- The mark class is written with \u escapes (ASCII only) so no tool can reorder the combining characters.
create or replace function pp._open_flag(t text) returns boolean language sql immutable set search_path = pp as $$
  with bl(w) as (select _open_fold(x) from unnest(array[
    'fuck','fucking','shit','bitch','bastard','asshole','cunt','whore','slut','nigger','nigga','faggot','retard','rape',
    'scheisse','scheiße','arschloch','fotze','hure','wichser','schlampe','hurensohn','missgeburt','schwuchtel','spast','kanake',
    'merde','putain','connard','connasse','salope','encule','enculé','pute','batard','bâtard','nique','bougnoule',
    'شرموط','شرموطة','عاهرة','قحبة','منيوك','زب','كس','خول','يلعن','حقير','زبالة']) x),
  words(w) as (select _open_fold(x) from regexp_split_to_table(regexp_replace(lower(_open_clean(t)), '[\u064B-\u065F\u0670\u0640]', '', 'g'), '[^[:alnum:]@$!|]+') x where x <> '')
  select exists(select 1 from words join bl on bl.w = words.w or bl.w = regexp_replace(words.w, '(.)\1+', '\1', 'g'))
$$;
