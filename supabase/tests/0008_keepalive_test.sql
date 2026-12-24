create extension if not exists pgtap;

begin;

select plan(3);

select is(
  (select prosecdef from pg_proc where oid = 'public.keepalive()'::regprocedure),
  false,
  'keepalive does not run with definer rights'
);

set local role anon;

select lives_ok('select public.keepalive()', 'anon can call keepalive');

select isnt(public.keepalive(), null, 'keepalive returns a value');

select * from finish();

rollback;
