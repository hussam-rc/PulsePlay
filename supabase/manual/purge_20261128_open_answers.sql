-- APPROVAL REQUIRED. Permanently removes Open Answer storage after a rollback. Deletes every stored answer text.
-- Run only if the rollback is final and the retention owner has approved deleting the remaining answers.
drop function if exists pp.open_submit(text, text, text, uuid);
drop function if exists pp.screen_token(text, text);
drop function if exists pp.screen_state(text, text);
drop function if exists pp._open_command(pp.sessions, text, jsonb);
drop function if exists pp._open_view(pp.sessions, jsonb, boolean);
drop function if exists pp._open_reason(text);
drop function if exists pp._open_markup(text);
drop function if exists pp._open_flag(text);
drop function if exists pp._open_fold(text);
drop function if exists pp._open_link(text);
drop function if exists pp._open_key(text);
drop function if exists pp._open_clean(text);
drop function if exists pp._activity_by_id(jsonb, text);
drop table if exists pp.screen_tokens;
drop table if exists pp.open_answers;
