-- Open Answer text rules must behave the same under every locale provider. Production uses ICU (PostgreSQL 17), where
-- Arabic vowel marks are not [:alnum:]; CI runs this suite on an ICU database for that reason.
-- Pure functions only: no rooms, no data.
create temp table t(name text, ok boolean, detail text);
insert into t
select 'locale: ' || label, (pp._open_key(a) = pp._open_key(b)) = same, pp._open_key(a) || ' / ' || pp._open_key(b) from (values
  ('Arabic-Indic digits are kept',            'فريق ١٢٣', 'فريق ١٢٣', true),
  ('different Arabic-Indic numbers stay apart', 'فريق ١٢٣', 'فريق ٤٥٦', false),
  ('Eastern Arabic-Indic digits are kept',    'سنة ۲۰۲۶', 'سنة ۲۰۲۶', true),
  ('harakat and shadda ignored for grouping', 'مُتَحَمِّس', 'متحمس', true),
  ('tanween ignored for grouping',            'شكراً', 'شكرا', true),
  ('sukun ignored for grouping',              'مَسْؤُول', 'مسؤول', true),
  ('superscript alef ignored for grouping',   'هٰذا', 'هذا', true),
  ('tatweel ignored for grouping',            'جمـــيل', 'جميل', true),
  ('mixed Arabic/Latin grouped',              'Happy سعيد!', 'happy سعيد', true),
  ('case and punctuation ignored',            '  CALM. ', 'calm', true),
  ('different Arabic words stay apart',       'سعيد', 'سعيدة', false),
  ('Latin and Arabic-Indic digits not merged', 'team 42', 'team ٤٢', false)
) v(label, a, b, same);
insert into t values
  ('locale: key keeps Arabic-Indic digits', pp._open_key('فريق ١٢٣') = 'فريق ١٢٣', pp._open_key('فريق ١٢٣')),
  ('locale: blocked Arabic word flagged', pp._open_flag('حقير'), null),
  ('locale: blocked Arabic word with vowel marks flagged', pp._open_flag('حَقِير'), null),
  ('locale: blocked Arabic word with tanween/sukun flagged', pp._open_flag('قَحْبَة'), null),
  ('locale: blocked Arabic word with tatweel flagged', pp._open_flag('حقـــير'), null),
  ('locale: blocked word inside a mixed sentence flagged', pp._open_flag('you are حَقِير'), null),
  ('locale: leetspeak still flagged', pp._open_flag('sh1t'), null),
  ('locale: ordinary Arabic with vowel marks not flagged', not pp._open_flag('كَلْب') and not pp._open_flag('مُتَحَمِّس جداً'), null),
  ('locale: Arabic-Indic digits not flagged', not pp._open_flag('فريق ١٢٣'), null),
  ('locale: no false positive inside longer Latin words', not pp._open_flag('Shitake') and not pp._open_flag('Scunthorpe'), null),
  ('locale: flag reason is word for vowel-marked blocked word', coalesce(pp._open_reason('حَقِير') = 'word', false), pp._open_reason('حَقِير'));
select case when ok then 'PASS' else 'FAIL' end || '  ' || name || coalesce('  [' || detail || ']', '') from t order by ok, name;
select count(*) filter (where ok) || ' passed, ' || count(*) filter (where not ok) || ' failed' from t;
