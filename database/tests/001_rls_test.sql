-- Run as postgres in a disposable database only.
BEGIN;
INSERT INTO public.negocios(id,codigo,nombre) VALUES
('10000000-0000-4000-8000-000000000001','TEST-RLS-A','Test A'),
('10000000-0000-4000-8000-000000000002','TEST-RLS-B','Test B');
SET LOCAL ROLE flux_ops_app;
SELECT set_config('app.negocio_id','',true);
DO $$ BEGIN
IF EXISTS (SELECT 1 FROM public.negocios) THEN RAISE EXCEPTION 'RLS: context missing'; END IF;
IF has_column_privilege(current_user,'public.usuarios','password_hash','SELECT') OR has_table_privilege(current_user,'public.productos','UPDATE') OR has_table_privilege(current_user,'public.auditoria','DELETE') THEN RAISE EXCEPTION 'Unexpected privileges'; END IF;
END $$;
SELECT set_config('app.negocio_id','10000000-0000-4000-8000-000000000001',true);
DO $$ BEGIN
IF (SELECT count(*) FROM public.negocios) <> 1 OR NOT EXISTS (SELECT 1 FROM public.negocios WHERE codigo='TEST-RLS-A') THEN RAISE EXCEPTION 'RLS: tenant A'; END IF;
END $$;
SELECT set_config('app.negocio_id','10000000-0000-4000-8000-000000000002',true);
DO $$ BEGIN
IF (SELECT count(*) FROM public.negocios) <> 1 OR NOT EXISTS (SELECT 1 FROM public.negocios WHERE codigo='TEST-RLS-B') THEN RAISE EXCEPTION 'RLS: tenant B'; END IF;
END $$;
ROLLBACK;
