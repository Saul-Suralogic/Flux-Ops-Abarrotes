BEGIN;
DO $$ BEGIN
EXECUTE format('REVOKE ALL ON DATABASE %I FROM PUBLIC',current_database());
EXECUTE format('GRANT CONNECT ON DATABASE %I TO flux_ops_app',current_database());
END $$;
REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA public TO flux_ops_app;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC, flux_ops_app;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC, flux_ops_app;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, flux_ops_app;
GRANT EXECUTE ON FUNCTION public.negocio_actual(), public.usuario_actual() TO flux_ops_app;
GRANT SELECT ON public.auditoria, public.categorias, public.codigos_barras, public.compras, public.detalle_compras, public.detalle_ventas, public.inventario, public.movimientos_inventario, public.negocios, public.pagos_ventas, public.permisos, public.productos, public.proveedores, public.roles, public.roles_permisos, public.sucursales, public.unidades_medida, public.ventas TO flux_ops_app;
GRANT SELECT (activo,id,negocio_id,nombre,rol_id,sucursal_id,username) ON public.usuarios TO flux_ops_app;
COMMIT;
