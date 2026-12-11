BEGIN;
INSERT INTO public.roles(id,codigo,nombre,descripcion) OVERRIDING SYSTEM VALUE VALUES
(1,'ADMIN','Administrador','Acceso total al negocio'),(2,'VENDEDOR','Vendedor','Acceso comercial limitado');
INSERT INTO public.permisos(id,codigo,modulo,descripcion) OVERRIDING SYSTEM VALUE VALUES
(1,'POS_OPERAR','VENTAS','Operar punto de venta'),
(2,'INVENTARIO_CONSULTAR','INVENTARIO','Consultar existencias'),
(3,'VENTAS_PROPIAS','VENTAS','Consultar ventas propias'),
(4,'VENTAS_TODAS','VENTAS','Consultar todas las ventas'),
(5,'INVENTARIO_ENTRADA','INVENTARIO','Registrar entradas'),
(6,'INVENTARIO_SALIDA','INVENTARIO','Registrar salidas manuales'),
(7,'PRODUCTOS_CREAR','PRODUCTOS','Crear productos'),
(8,'PRODUCTOS_EDITAR','PRODUCTOS','Editar productos'),
(9,'PRECIOS_MODIFICAR','PRODUCTOS','Modificar precios'),
(10,'PROVEEDORES_GESTIONAR','PROVEEDORES','Gestionar proveedores'),
(11,'CORTE_CAJA','CAJA','Consultar corte de caja'),
(12,'REPORTES_CONSULTAR','REPORTES','Consultar reportes generales'),
(13,'PERSONAL_GESTIONAR','PERSONAL','Gestionar usuarios y personal'),
(14,'CONFIGURACION_GESTIONAR','CONFIGURACION','Administrar configuración'),
(15,'COMPRAS_CONSULTAR','COMPRAS','Consultar compras de mercancía'),
(16,'COMPRAS_GESTIONAR','COMPRAS','Registrar y gestionar compras de mercancía'),
(17,'VENTAS_CANCELAR','VENTAS','Autorizar y cancelar ventas'),
(18,'AUDITORIA_CONSULTAR','AUDITORIA','Consultar historial de operaciones del negocio');
INSERT INTO public.roles_permisos(rol_id,permiso_id) SELECT 1,id FROM public.permisos WHERE id BETWEEN 1 AND 18;
INSERT INTO public.roles_permisos(rol_id,permiso_id) VALUES (2,1),(2,2),(2,3);
INSERT INTO public.unidades_medida(id,codigo,nombre,abreviatura,permite_fraccion) OVERRIDING SYSTEM VALUE VALUES
(1,'PZA','Pieza','pza',false),
(2,'KG','Kilogramo','kg',true),
(3,'G','Gramo','g',true),
(4,'L','Litro','L',true),
(5,'ML','Mililitro','ml',true),
(6,'PAQ','Paquete','paq',false),
(7,'CAJ','Caja','caja',false),
(8,'DOC','Docena','doc',false);
ALTER TABLE public.roles ALTER COLUMN id RESTART WITH 3;
ALTER TABLE public.permisos ALTER COLUMN id RESTART WITH 19;
ALTER TABLE public.unidades_medida ALTER COLUMN id RESTART WITH 9;
COMMIT;
