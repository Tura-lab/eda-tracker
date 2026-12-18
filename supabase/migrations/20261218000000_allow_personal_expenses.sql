-- Allow personal expenses: rows where payer_id = recipient_id.
--
-- Inserting an expense with yourself as the other person fails with a 500.
-- The app code allows it, so the database rejects it. The likely cause is a
-- CHECK constraint that requires payer_id <> recipient_id.
--
-- This drops every CHECK constraint on public.expenses that compares
-- payer_id and recipient_id. It does nothing if there is none.
-- Run it in the Supabase SQL editor.

do $$
declare
  c record;
begin
  for c in
    select conname, pg_get_constraintdef(oid) as def
    from pg_constraint
    where conrelid = 'public.expenses'::regclass
      and contype = 'c'
      and pg_get_constraintdef(oid) ilike '%payer_id%'
      and pg_get_constraintdef(oid) ilike '%recipient_id%'
  loop
    raise notice 'dropping constraint %: %', c.conname, c.def;
    execute format('alter table public.expenses drop constraint %I', c.conname);
  end loop;
end $$;

-- If the insert still fails after this, the new error message from the API
-- shows the real cause. These queries list what else could block it:
--
--   select conname, pg_get_constraintdef(oid)
--   from pg_constraint where conrelid = 'public.expenses'::regclass;
--
--   select tgname, pg_get_triggerdef(oid)
--   from pg_trigger where tgrelid = 'public.expenses'::regclass and not tgisinternal;
