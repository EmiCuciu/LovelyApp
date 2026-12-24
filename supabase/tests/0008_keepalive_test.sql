create extension if not exists pgtap;

begin;

select plan(4);

select is(
  (select prosecdef from pg_proc where oid = 'public.keepalive()'::regprocedure),
  false,
  'keepalive does not run with definer rights'
);

select is(
  (
    select count(*)::int
    from pg_proc p,
      aclexplode(coalesce(p.proacl, acldefault('f', p.proowner))) a
    where p.oid = 'public.keepalive()'::regprocedure
      and a.grantee = 0
      and a.privilege_type = 'EXECUTE'
  ),
  0,
  'PUBLIC cannot execute keepalive'
);

set local role anon;

select lives_ok('select public.keepalive()', 'anon can call keepalive');

select isnt(public.keepalive(), null, 'keepalive returns a value');

select * from finish();

rollback;
