-- 0010: raise the request-log breaker in cache_log from 4 GiB to 8 GiB.
-- Apply after 0009, to the cache's own project. Idempotent.
--
-- The 4 GiB stop (0005) assumed the spend cap was on, which holds the disk to
-- the plan's included 8 GB. The cap has been off since at least 2026-11-12 and
-- the database is past 8 GB by design (entries are archived, not expired), so
-- the stop now only ends measurement early. On 2026-12-29 the log held
-- 3,313 MB and grew about 39 MB a day, which would have tripped the stop in
-- mid-January, in the middle of the Hotels and Jobs record-only week.
-- At 8 GiB the log lasts to roughly late April 2027; extra disk is about
-- $0.50 a month. Nothing is deleted.
--
-- Only the number changes: the live function body is read back and the one
-- literal replaced, so whatever later migrations changed in cache_log stays.
-- create or replace keeps the function's grants.
-- Revert: the same block with the two literals swapped.

do $$
declare
    v_def text;
begin
    v_def := pg_get_functiondef('public.cache_log(jsonb)'::regprocedure);
    if position('> 8::bigint * 1024 * 1024 * 1024' in v_def) > 0 then
        return;  -- already applied
    end if;
    if position('> 4::bigint * 1024 * 1024 * 1024' in v_def) = 0 then
        raise exception 'cache_log breaker not found; check the live definition before applying';
    end if;
    execute replace(v_def, '> 4::bigint * 1024 * 1024 * 1024', '> 8::bigint * 1024 * 1024 * 1024');
end
$$;
