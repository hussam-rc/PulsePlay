-- Production record of migration `pp_open_answers_arabic_marks` (applied 28 Nov 2026, version 20261128192221).
-- During the production apply, transcription reordered the Arabic combining characters in two functions, which widened
-- the vowel-mark class to U+064B..U+0670 and so also removed Arabic-Indic digits (U+0660..U+0669). This migration
-- restored the reviewed definitions. Here it repeats them byte for byte from 20261128_0200 so a fresh database built
-- from the full history ends with the same functions as production. Re-applying it is harmless.
-- Class: U+064B..U+065F (harakat), U+0670 (superscript alef), U+0640 (tatweel). Digits are kept.
create or replace function pp._open_key(t text) returns text language sql immutable set search_path = pp as $$
  select regexp_replace(regexp_replace(lower(_open_clean(t)), '[ً-ٰٟـ]', '', 'g'),
    '^[[:punct:][:space:]$+<=>^`|~]+|[[:punct:][:space:]$+<=>^`|~]+$', '', 'g')
$$;
create or replace function pp._open_fold(w text) returns text language sql immutable set search_path = '' as $$
  select regexp_replace(translate(regexp_replace(lower(w), '[ً-ٰٟـ]', '', 'g'),
    'àâäáãåéèêëíìîïóòôöõúùûüçñ@41!|03$5', 'aaaaaaeeeeiiiiooooouuuucnaaiiioess'), '(.)\1{2,}', '\1\1', 'g')
$$;
