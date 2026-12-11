BEGIN;
SET LOCAL search_path = pg_catalog, public;
CREATE FUNCTION public.actualizar_fecha() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$;



CREATE FUNCTION public.negocio_actual() RETURNS uuid
    LANGUAGE sql STABLE
    AS $$
    SELECT NULLIF(
        current_setting('app.negocio_id', TRUE),
        ''
    )::UUID;
$$;



CREATE FUNCTION public.proteger_auditoria() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
    RAISE EXCEPTION
        'No se permite modificar o eliminar registros de auditoría';
END;
$$;



CREATE FUNCTION public.usuario_actual() RETURNS uuid
    LANGUAGE sql STABLE
    AS $$
    SELECT NULLIF(
        current_setting('app.usuario_id', TRUE),
        ''
    )::UUID;
$$;





CREATE TABLE public.auditoria (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    sucursal_id uuid,
    usuario_id uuid,
    operacion_id uuid,
    modulo character varying(50) NOT NULL,
    accion character varying(50) NOT NULL,
    entidad character varying(80),
    entidad_id uuid,
    datos_anteriores jsonb,
    datos_nuevos jsonb,
    descripcion text NOT NULL,
    resultado character varying(20) DEFAULT 'EXITOSO'::character varying NOT NULL,
    origen character varying(20) NOT NULL,
    direccion_ip inet,
    dispositivo character varying(200),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT auditoria_accion_check CHECK ((length(TRIM(BOTH FROM accion)) > 0)),
    CONSTRAINT auditoria_descripcion_check CHECK ((length(TRIM(BOTH FROM descripcion)) > 0)),
    CONSTRAINT auditoria_origen_check CHECK (((origen)::text = ANY ((ARRAY['PC'::character varying, 'TABLET'::character varying, 'CELULAR'::character varying, 'SISTEMA'::character varying])::text[]))),
    CONSTRAINT auditoria_resultado_check CHECK (((resultado)::text = ANY ((ARRAY['EXITOSO'::character varying, 'RECHAZADO'::character varying, 'ERROR'::character varying])::text[])))
);

ALTER TABLE ONLY public.auditoria FORCE ROW LEVEL SECURITY;



CREATE TABLE public.categorias (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    nombre character varying(100) NOT NULL,
    descripcion text,
    activo boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY public.categorias FORCE ROW LEVEL SECURITY;



CREATE TABLE public.codigos_barras (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    producto_id uuid NOT NULL,
    codigo character varying(100) NOT NULL,
    principal boolean DEFAULT false NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT codigos_barras_codigo_check CHECK ((length(TRIM(BOTH FROM codigo)) > 0))
);

ALTER TABLE ONLY public.codigos_barras FORCE ROW LEVEL SECURITY;



CREATE TABLE public.compras (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    operacion_id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    sucursal_id uuid NOT NULL,
    proveedor_id uuid NOT NULL,
    usuario_id uuid NOT NULL,
    folio character varying(50) NOT NULL,
    referencia_proveedor character varying(100),
    fecha_compra timestamp with time zone DEFAULT now() NOT NULL,
    fecha_recepcion timestamp with time zone,
    subtotal numeric(16,2) DEFAULT 0 NOT NULL,
    descuento numeric(16,2) DEFAULT 0 NOT NULL,
    impuestos numeric(16,2) DEFAULT 0 NOT NULL,
    total numeric(16,2) GENERATED ALWAYS AS (((subtotal - descuento) + impuestos)) STORED,
    estatus character varying(20) DEFAULT 'BORRADOR'::character varying NOT NULL,
    observaciones text,
    origen character varying(20) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT compras_check CHECK (((descuento >= (0)::numeric) AND (descuento <= subtotal))),
    CONSTRAINT compras_check1 CHECK ((((estatus)::text <> 'RECIBIDA'::text) OR (fecha_recepcion IS NOT NULL))),
    CONSTRAINT compras_estatus_check CHECK (((estatus)::text = ANY ((ARRAY['BORRADOR'::character varying, 'PENDIENTE'::character varying, 'RECIBIDA'::character varying, 'CANCELADA'::character varying])::text[]))),
    CONSTRAINT compras_impuestos_check CHECK ((impuestos >= (0)::numeric)),
    CONSTRAINT compras_origen_check CHECK (((origen)::text = ANY ((ARRAY['PC'::character varying, 'TABLET'::character varying, 'CELULAR'::character varying, 'SISTEMA'::character varying])::text[]))),
    CONSTRAINT compras_subtotal_check CHECK ((subtotal >= (0)::numeric))
);

ALTER TABLE ONLY public.compras FORCE ROW LEVEL SECURITY;



CREATE TABLE public.detalle_compras (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    compra_id uuid NOT NULL,
    producto_id uuid NOT NULL,
    cantidad numeric(16,3) NOT NULL,
    costo_unitario numeric(14,4) NOT NULL,
    importe numeric(16,2) GENERATED ALWAYS AS (round((cantidad * costo_unitario), 2)) STORED,
    descuento numeric(16,2) DEFAULT 0 NOT NULL,
    impuestos numeric(16,2) DEFAULT 0 NOT NULL,
    total numeric(16,2) GENERATED ALWAYS AS (((round((cantidad * costo_unitario), 2) - descuento) + impuestos)) STORED,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT detalle_compras_cantidad_check CHECK ((cantidad > (0)::numeric)),
    CONSTRAINT detalle_compras_check CHECK ((descuento <= round((cantidad * costo_unitario), 2))),
    CONSTRAINT detalle_compras_costo_unitario_check CHECK ((costo_unitario >= (0)::numeric)),
    CONSTRAINT detalle_compras_descuento_check CHECK ((descuento >= (0)::numeric)),
    CONSTRAINT detalle_compras_impuestos_check CHECK ((impuestos >= (0)::numeric))
);

ALTER TABLE ONLY public.detalle_compras FORCE ROW LEVEL SECURITY;



CREATE TABLE public.detalle_ventas (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    venta_id uuid NOT NULL,
    producto_id uuid NOT NULL,
    sku_producto character varying(50) NOT NULL,
    nombre_producto character varying(200) NOT NULL,
    unidad_medida character varying(15) NOT NULL,
    cantidad numeric(16,3) NOT NULL,
    precio_unitario numeric(14,2) NOT NULL,
    costo_unitario numeric(14,4) NOT NULL,
    importe numeric(16,2) GENERATED ALWAYS AS (round((cantidad * precio_unitario), 2)) STORED,
    descuento numeric(16,2) DEFAULT 0 NOT NULL,
    impuestos numeric(16,2) DEFAULT 0 NOT NULL,
    total numeric(16,2) GENERATED ALWAYS AS (((round((cantidad * precio_unitario), 2) - descuento) + impuestos)) STORED,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT detalle_ventas_cantidad_check CHECK ((cantidad > (0)::numeric)),
    CONSTRAINT detalle_ventas_check CHECK ((descuento <= round((cantidad * precio_unitario), 2))),
    CONSTRAINT detalle_ventas_costo_unitario_check CHECK ((costo_unitario >= (0)::numeric)),
    CONSTRAINT detalle_ventas_descuento_check CHECK ((descuento >= (0)::numeric)),
    CONSTRAINT detalle_ventas_impuestos_check CHECK ((impuestos >= (0)::numeric)),
    CONSTRAINT detalle_ventas_precio_unitario_check CHECK ((precio_unitario >= (0)::numeric))
);

ALTER TABLE ONLY public.detalle_ventas FORCE ROW LEVEL SECURITY;



CREATE TABLE public.inventario (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    sucursal_id uuid NOT NULL,
    producto_id uuid NOT NULL,
    existencia numeric(16,3) DEFAULT 0 NOT NULL,
    stock_minimo numeric(16,3) DEFAULT 0 NOT NULL,
    stock_maximo numeric(16,3),
    ubicacion character varying(100),
    version bigint DEFAULT 0 NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT inventario_check CHECK (((stock_maximo IS NULL) OR (stock_maximo >= stock_minimo))),
    CONSTRAINT inventario_existencia_check CHECK ((existencia >= (0)::numeric)),
    CONSTRAINT inventario_stock_minimo_check CHECK ((stock_minimo >= (0)::numeric)),
    CONSTRAINT inventario_version_check CHECK ((version >= 0))
);

ALTER TABLE ONLY public.inventario FORCE ROW LEVEL SECURITY;



CREATE TABLE public.movimientos_inventario (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    operacion_id uuid NOT NULL,
    negocio_id uuid NOT NULL,
    sucursal_id uuid NOT NULL,
    producto_id uuid NOT NULL,
    usuario_id uuid NOT NULL,
    tipo_movimiento character varying(30) NOT NULL,
    cantidad numeric(16,3) NOT NULL,
    existencia_anterior numeric(16,3) NOT NULL,
    existencia_nueva numeric(16,3) NOT NULL,
    costo_unitario numeric(14,4),
    motivo text NOT NULL,
    referencia_tipo character varying(30),
    referencia_id uuid,
    origen character varying(20) NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT movimientos_inventario_cantidad_check CHECK ((cantidad > (0)::numeric)),
    CONSTRAINT movimientos_inventario_check CHECK (((((tipo_movimiento)::text = ANY ((ARRAY['INICIAL'::character varying, 'ENTRADA'::character varying, 'COMPRA'::character varying, 'DEVOLUCION_VENTA'::character varying, 'AJUSTE_POSITIVO'::character varying, 'TRASPASO_ENTRADA'::character varying])::text[])) AND (existencia_nueva = (existencia_anterior + cantidad))) OR (((tipo_movimiento)::text = ANY ((ARRAY['SALIDA'::character varying, 'VENTA'::character varying, 'DEVOLUCION_COMPRA'::character varying, 'AJUSTE_NEGATIVO'::character varying, 'MERMA'::character varying, 'TRASPASO_SALIDA'::character varying])::text[])) AND (existencia_nueva = (existencia_anterior - cantidad))))),
    CONSTRAINT movimientos_inventario_costo_unitario_check CHECK ((costo_unitario >= (0)::numeric)),
    CONSTRAINT movimientos_inventario_existencia_anterior_check CHECK ((existencia_anterior >= (0)::numeric)),
    CONSTRAINT movimientos_inventario_existencia_nueva_check CHECK ((existencia_nueva >= (0)::numeric)),
    CONSTRAINT movimientos_inventario_motivo_check CHECK ((length(TRIM(BOTH FROM motivo)) > 0)),
    CONSTRAINT movimientos_inventario_origen_check CHECK (((origen)::text = ANY ((ARRAY['PC'::character varying, 'TABLET'::character varying, 'CELULAR'::character varying, 'SISTEMA'::character varying])::text[]))),
    CONSTRAINT movimientos_inventario_tipo_movimiento_check CHECK (((tipo_movimiento)::text = ANY ((ARRAY['INICIAL'::character varying, 'ENTRADA'::character varying, 'SALIDA'::character varying, 'VENTA'::character varying, 'COMPRA'::character varying, 'DEVOLUCION_VENTA'::character varying, 'DEVOLUCION_COMPRA'::character varying, 'AJUSTE_POSITIVO'::character varying, 'AJUSTE_NEGATIVO'::character varying, 'MERMA'::character varying, 'TRASPASO_ENTRADA'::character varying, 'TRASPASO_SALIDA'::character varying])::text[])))
);

ALTER TABLE ONLY public.movimientos_inventario FORCE ROW LEVEL SECURITY;



CREATE TABLE public.negocios (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    codigo character varying(30) NOT NULL,
    nombre character varying(150) NOT NULL,
    razon_social character varying(200),
    rfc character varying(13),
    telefono character varying(25),
    correo character varying(150),
    moneda character(3) DEFAULT 'MXN'::bpchar NOT NULL,
    zona_horaria character varying(60) DEFAULT 'America/Mexico_City'::character varying NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY public.negocios FORCE ROW LEVEL SECURITY;



CREATE TABLE public.pagos_ventas (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    venta_id uuid NOT NULL,
    metodo_pago character varying(20) NOT NULL,
    importe numeric(16,2) NOT NULL,
    monto_recibido numeric(16,2) NOT NULL,
    cambio numeric(16,2) GENERATED ALWAYS AS ((monto_recibido - importe)) STORED,
    referencia character varying(100),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT pagos_ventas_check CHECK ((monto_recibido >= importe)),
    CONSTRAINT pagos_ventas_check1 CHECK ((((metodo_pago)::text = 'EFECTIVO'::text) OR (monto_recibido = importe))),
    CONSTRAINT pagos_ventas_importe_check CHECK ((importe > (0)::numeric)),
    CONSTRAINT pagos_ventas_metodo_pago_check CHECK (((metodo_pago)::text = ANY ((ARRAY['EFECTIVO'::character varying, 'TARJETA'::character varying, 'TRANSFERENCIA'::character varying])::text[])))
);

ALTER TABLE ONLY public.pagos_ventas FORCE ROW LEVEL SECURITY;



CREATE TABLE public.permisos (
    id integer NOT NULL,
    codigo character varying(80) NOT NULL,
    modulo character varying(50) NOT NULL,
    descripcion text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);



ALTER TABLE public.permisos ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.permisos_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);



CREATE TABLE public.productos (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    categoria_id uuid,
    unidad_medida_id smallint NOT NULL,
    sku character varying(50) NOT NULL,
    nombre character varying(200) NOT NULL,
    descripcion text,
    marca character varying(100),
    presentacion character varying(100),
    precio_compra numeric(14,4) DEFAULT 0 NOT NULL,
    precio_venta numeric(14,2) DEFAULT 0 NOT NULL,
    imagen_url text,
    activo boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT productos_precio_compra_check CHECK ((precio_compra >= (0)::numeric)),
    CONSTRAINT productos_precio_venta_check CHECK ((precio_venta >= (0)::numeric))
);

ALTER TABLE ONLY public.productos FORCE ROW LEVEL SECURITY;



CREATE TABLE public.proveedores (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    codigo character varying(30) NOT NULL,
    nombre character varying(150) NOT NULL,
    razon_social character varying(200),
    rfc character varying(13),
    contacto character varying(150),
    telefono character varying(25),
    correo character varying(150),
    direccion text,
    notas text,
    activo boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY public.proveedores FORCE ROW LEVEL SECURITY;



CREATE TABLE public.roles (
    id smallint NOT NULL,
    codigo character varying(30) NOT NULL,
    nombre character varying(80) NOT NULL,
    descripcion text,
    activo boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);



ALTER TABLE public.roles ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.roles_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);



CREATE TABLE public.roles_permisos (
    rol_id smallint NOT NULL,
    permiso_id integer NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);



CREATE TABLE public.sucursales (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    codigo character varying(30) NOT NULL,
    nombre character varying(150) NOT NULL,
    direccion text,
    telefono character varying(25),
    activo boolean DEFAULT true NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY public.sucursales FORCE ROW LEVEL SECURITY;



CREATE TABLE public.unidades_medida (
    id smallint NOT NULL,
    codigo character varying(15) NOT NULL,
    nombre character varying(60) NOT NULL,
    abreviatura character varying(10) NOT NULL,
    permite_fraccion boolean DEFAULT false NOT NULL,
    activo boolean DEFAULT true NOT NULL
);



ALTER TABLE public.unidades_medida ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.unidades_medida_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);



CREATE TABLE public.usuarios (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    negocio_id uuid NOT NULL,
    sucursal_id uuid,
    rol_id smallint NOT NULL,
    username character varying(60) NOT NULL,
    nombre character varying(150) NOT NULL,
    correo character varying(150),
    telefono character varying(25),
    password_hash text NOT NULL,
    requiere_cambio_password boolean DEFAULT true NOT NULL,
    activo boolean DEFAULT true NOT NULL,
    ultimo_acceso timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY public.usuarios FORCE ROW LEVEL SECURITY;



CREATE VIEW public.v_inventario_actual WITH (security_invoker='true') AS
 SELECT i.id AS inventario_id,
    i.negocio_id,
    i.sucursal_id,
    s.nombre AS sucursal,
    p.id AS producto_id,
    p.sku,
    p.nombre AS producto,
    c.nombre AS categoria,
    um.abreviatura AS unidad_medida,
    i.existencia,
    i.stock_minimo,
    i.stock_maximo,
    p.precio_compra,
    p.precio_venta,
    round((i.existencia * p.precio_compra), 2) AS valor_inventario_costo,
    round((i.existencia * p.precio_venta), 2) AS valor_inventario_venta,
        CASE
            WHEN (i.existencia = (0)::numeric) THEN 'AGOTADO'::text
            WHEN (i.existencia <= i.stock_minimo) THEN 'BAJO'::text
            WHEN ((i.stock_maximo IS NOT NULL) AND (i.existencia > i.stock_maximo)) THEN 'EXCEDENTE'::text
            ELSE 'DISPONIBLE'::text
        END AS estatus_stock,
    i.ubicacion,
    p.activo AS producto_activo,
    i.updated_at
   FROM ((((public.inventario i
     JOIN public.productos p ON (((i.negocio_id = p.negocio_id) AND (i.producto_id = p.id))))
     JOIN public.sucursales s ON (((i.negocio_id = s.negocio_id) AND (i.sucursal_id = s.id))))
     JOIN public.unidades_medida um ON ((p.unidad_medida_id = um.id)))
     LEFT JOIN public.categorias c ON (((p.negocio_id = c.negocio_id) AND (p.categoria_id = c.id))));



CREATE TABLE public.ventas (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    operacion_id uuid NOT NULL,
    negocio_id uuid NOT NULL,
    sucursal_id uuid NOT NULL,
    usuario_id uuid NOT NULL,
    folio character varying(50) NOT NULL,
    subtotal numeric(16,2) DEFAULT 0 NOT NULL,
    descuento numeric(16,2) DEFAULT 0 NOT NULL,
    impuestos numeric(16,2) DEFAULT 0 NOT NULL,
    total numeric(16,2) GENERATED ALWAYS AS (((subtotal - descuento) + impuestos)) STORED,
    estatus character varying(20) DEFAULT 'PENDIENTE'::character varying NOT NULL,
    origen character varying(20) NOT NULL,
    observaciones text,
    fecha_venta timestamp with time zone DEFAULT now() NOT NULL,
    fecha_cancelacion timestamp with time zone,
    usuario_cancelacion_id uuid,
    motivo_cancelacion text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ventas_check CHECK (((descuento >= (0)::numeric) AND (descuento <= subtotal))),
    CONSTRAINT ventas_check1 CHECK ((((estatus)::text <> 'CANCELADA'::text) OR ((fecha_cancelacion IS NOT NULL) AND (usuario_cancelacion_id IS NOT NULL) AND (motivo_cancelacion IS NOT NULL) AND (length(TRIM(BOTH FROM motivo_cancelacion)) > 0)))),
    CONSTRAINT ventas_estatus_check CHECK (((estatus)::text = ANY ((ARRAY['PENDIENTE'::character varying, 'COMPLETADA'::character varying, 'CANCELADA'::character varying])::text[]))),
    CONSTRAINT ventas_impuestos_check CHECK ((impuestos >= (0)::numeric)),
    CONSTRAINT ventas_origen_check CHECK (((origen)::text = ANY ((ARRAY['PC'::character varying, 'TABLET'::character varying, 'CELULAR'::character varying, 'SISTEMA'::character varying])::text[]))),
    CONSTRAINT ventas_subtotal_check CHECK ((subtotal >= (0)::numeric))
);

ALTER TABLE ONLY public.ventas FORCE ROW LEVEL SECURITY;



CREATE VIEW public.v_ventas_resumen WITH (security_invoker='true') AS
 SELECT v.id AS venta_id,
    v.negocio_id,
    v.sucursal_id,
    s.nombre AS sucursal,
    v.usuario_id,
    u.username AS vendedor,
    u.nombre AS nombre_vendedor,
    v.folio,
    v.fecha_venta,
    v.estatus,
    v.origen,
    v.subtotal,
    v.descuento,
    v.impuestos,
    v.total,
    COALESCE(p.efectivo, (0)::numeric) AS pago_efectivo,
    COALESCE(p.tarjeta, (0)::numeric) AS pago_tarjeta,
    COALESCE(p.transferencia, (0)::numeric) AS pago_transferencia,
    COALESCE(p.cambio, (0)::numeric) AS cambio,
    COALESCE(p.total_pagado, (0)::numeric) AS total_pagado
   FROM (((public.ventas v
     JOIN public.sucursales s ON (((v.negocio_id = s.negocio_id) AND (v.sucursal_id = s.id))))
     JOIN public.usuarios u ON (((v.negocio_id = u.negocio_id) AND (v.usuario_id = u.id))))
     LEFT JOIN LATERAL ( SELECT sum(p_1.importe) FILTER (WHERE ((p_1.metodo_pago)::text = 'EFECTIVO'::text)) AS efectivo,
            sum(p_1.importe) FILTER (WHERE ((p_1.metodo_pago)::text = 'TARJETA'::text)) AS tarjeta,
            sum(p_1.importe) FILTER (WHERE ((p_1.metodo_pago)::text = 'TRANSFERENCIA'::text)) AS transferencia,
            sum(p_1.cambio) AS cambio,
            sum(p_1.importe) AS total_pagado
           FROM public.pagos_ventas p_1
          WHERE ((p_1.negocio_id = v.negocio_id) AND (p_1.venta_id = v.id))) p ON (true));



ALTER TABLE ONLY public.auditoria
    ADD CONSTRAINT auditoria_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_negocio_id_id_key UNIQUE (negocio_id, id);



ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.codigos_barras
    ADD CONSTRAINT codigos_barras_negocio_id_codigo_key UNIQUE (negocio_id, codigo);



ALTER TABLE ONLY public.codigos_barras
    ADD CONSTRAINT codigos_barras_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_negocio_id_folio_key UNIQUE (negocio_id, folio);



ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_negocio_id_id_key UNIQUE (negocio_id, id);



ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_negocio_id_operacion_id_key UNIQUE (negocio_id, operacion_id);



ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.detalle_compras
    ADD CONSTRAINT detalle_compras_negocio_id_id_key UNIQUE (negocio_id, id);



ALTER TABLE ONLY public.detalle_compras
    ADD CONSTRAINT detalle_compras_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.detalle_ventas
    ADD CONSTRAINT detalle_ventas_negocio_id_id_key UNIQUE (negocio_id, id);



ALTER TABLE ONLY public.detalle_ventas
    ADD CONSTRAINT detalle_ventas_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.inventario
    ADD CONSTRAINT inventario_negocio_id_sucursal_id_producto_id_key UNIQUE (negocio_id, sucursal_id, producto_id);



ALTER TABLE ONLY public.inventario
    ADD CONSTRAINT inventario_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_negocio_id_operacion_id_key UNIQUE (negocio_id, operacion_id);



ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.negocios
    ADD CONSTRAINT negocios_codigo_key UNIQUE (codigo);



ALTER TABLE ONLY public.negocios
    ADD CONSTRAINT negocios_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.pagos_ventas
    ADD CONSTRAINT pagos_ventas_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.permisos
    ADD CONSTRAINT permisos_codigo_key UNIQUE (codigo);



ALTER TABLE ONLY public.permisos
    ADD CONSTRAINT permisos_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_negocio_id_id_key UNIQUE (negocio_id, id);



ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.proveedores
    ADD CONSTRAINT proveedores_negocio_id_codigo_key UNIQUE (negocio_id, codigo);



ALTER TABLE ONLY public.proveedores
    ADD CONSTRAINT proveedores_negocio_id_id_key UNIQUE (negocio_id, id);



ALTER TABLE ONLY public.proveedores
    ADD CONSTRAINT proveedores_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_codigo_key UNIQUE (codigo);



ALTER TABLE ONLY public.roles_permisos
    ADD CONSTRAINT roles_permisos_pkey PRIMARY KEY (rol_id, permiso_id);



ALTER TABLE ONLY public.roles
    ADD CONSTRAINT roles_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.sucursales
    ADD CONSTRAINT sucursales_negocio_id_codigo_key UNIQUE (negocio_id, codigo);



ALTER TABLE ONLY public.sucursales
    ADD CONSTRAINT sucursales_negocio_id_id_key UNIQUE (negocio_id, id);



ALTER TABLE ONLY public.sucursales
    ADD CONSTRAINT sucursales_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.unidades_medida
    ADD CONSTRAINT unidades_medida_codigo_key UNIQUE (codigo);



ALTER TABLE ONLY public.unidades_medida
    ADD CONSTRAINT unidades_medida_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_negocio_id_id_key UNIQUE (negocio_id, id);



ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_pkey PRIMARY KEY (id);



ALTER TABLE ONLY public.ventas
    ADD CONSTRAINT ventas_negocio_id_folio_key UNIQUE (negocio_id, folio);



ALTER TABLE ONLY public.ventas
    ADD CONSTRAINT ventas_negocio_id_id_key UNIQUE (negocio_id, id);



ALTER TABLE ONLY public.ventas
    ADD CONSTRAINT ventas_negocio_id_operacion_id_key UNIQUE (negocio_id, operacion_id);



ALTER TABLE ONLY public.ventas
    ADD CONSTRAINT ventas_pkey PRIMARY KEY (id);



CREATE INDEX idx_auditoria_entidad ON public.auditoria USING btree (negocio_id, entidad, entidad_id);



CREATE INDEX idx_auditoria_fecha ON public.auditoria USING btree (negocio_id, created_at DESC);



CREATE INDEX idx_auditoria_modulo ON public.auditoria USING btree (negocio_id, modulo, created_at DESC);



CREATE INDEX idx_auditoria_operacion ON public.auditoria USING btree (negocio_id, operacion_id);



CREATE INDEX idx_auditoria_usuario ON public.auditoria USING btree (negocio_id, usuario_id, created_at DESC);



CREATE INDEX idx_codigos_barras_producto ON public.codigos_barras USING btree (negocio_id, producto_id);



CREATE INDEX idx_compras_estatus ON public.compras USING btree (negocio_id, estatus);



CREATE INDEX idx_compras_proveedor ON public.compras USING btree (negocio_id, proveedor_id, fecha_compra DESC);



CREATE INDEX idx_compras_sucursal ON public.compras USING btree (negocio_id, sucursal_id, fecha_compra DESC);



CREATE INDEX idx_detalle_compras_compra ON public.detalle_compras USING btree (negocio_id, compra_id);



CREATE INDEX idx_detalle_compras_producto ON public.detalle_compras USING btree (negocio_id, producto_id);



CREATE INDEX idx_detalle_ventas_producto ON public.detalle_ventas USING btree (negocio_id, producto_id);



CREATE INDEX idx_detalle_ventas_venta ON public.detalle_ventas USING btree (negocio_id, venta_id);



CREATE INDEX idx_inventario_producto ON public.inventario USING btree (negocio_id, producto_id);



CREATE INDEX idx_movimientos_producto ON public.movimientos_inventario USING btree (negocio_id, sucursal_id, producto_id, created_at DESC);



CREATE INDEX idx_movimientos_referencia ON public.movimientos_inventario USING btree (negocio_id, referencia_tipo, referencia_id);



CREATE INDEX idx_movimientos_usuario ON public.movimientos_inventario USING btree (negocio_id, usuario_id, created_at DESC);



CREATE INDEX idx_pagos_ventas_venta ON public.pagos_ventas USING btree (negocio_id, venta_id);



CREATE INDEX idx_productos_categoria ON public.productos USING btree (negocio_id, categoria_id);



CREATE INDEX idx_productos_nombre ON public.productos USING btree (negocio_id, nombre);



CREATE INDEX idx_proveedores_nombre ON public.proveedores USING btree (negocio_id, nombre);



CREATE INDEX idx_usuarios_rol ON public.usuarios USING btree (rol_id);



CREATE INDEX idx_usuarios_sucursal ON public.usuarios USING btree (negocio_id, sucursal_id);



CREATE INDEX idx_ventas_estatus ON public.ventas USING btree (negocio_id, estatus);



CREATE INDEX idx_ventas_sucursal ON public.ventas USING btree (negocio_id, sucursal_id, fecha_venta DESC);



CREATE INDEX idx_ventas_usuario ON public.ventas USING btree (negocio_id, usuario_id, fecha_venta DESC);



CREATE UNIQUE INDEX ux_categorias_nombre ON public.categorias USING btree (negocio_id, lower((nombre)::text));



CREATE UNIQUE INDEX ux_codigo_barra_principal ON public.codigos_barras USING btree (negocio_id, producto_id) WHERE ((principal = true) AND (activo = true));



CREATE UNIQUE INDEX ux_productos_sku ON public.productos USING btree (negocio_id, upper((sku)::text));



CREATE UNIQUE INDEX ux_usuarios_username ON public.usuarios USING btree (negocio_id, lower((username)::text));



CREATE TRIGGER trg_categorias_updated_at BEFORE UPDATE ON public.categorias FOR EACH ROW EXECUTE FUNCTION public.actualizar_fecha();



CREATE TRIGGER trg_compras_updated_at BEFORE UPDATE ON public.compras FOR EACH ROW EXECUTE FUNCTION public.actualizar_fecha();



CREATE TRIGGER trg_inventario_updated_at BEFORE UPDATE ON public.inventario FOR EACH ROW EXECUTE FUNCTION public.actualizar_fecha();



CREATE TRIGGER trg_negocios_updated_at BEFORE UPDATE ON public.negocios FOR EACH ROW EXECUTE FUNCTION public.actualizar_fecha();



CREATE TRIGGER trg_productos_updated_at BEFORE UPDATE ON public.productos FOR EACH ROW EXECUTE FUNCTION public.actualizar_fecha();



CREATE TRIGGER trg_proteger_auditoria BEFORE DELETE OR UPDATE ON public.auditoria FOR EACH ROW EXECUTE FUNCTION public.proteger_auditoria();



CREATE TRIGGER trg_proteger_auditoria_truncate BEFORE TRUNCATE ON public.auditoria FOR EACH STATEMENT EXECUTE FUNCTION public.proteger_auditoria();



CREATE TRIGGER trg_proveedores_updated_at BEFORE UPDATE ON public.proveedores FOR EACH ROW EXECUTE FUNCTION public.actualizar_fecha();



CREATE TRIGGER trg_sucursales_updated_at BEFORE UPDATE ON public.sucursales FOR EACH ROW EXECUTE FUNCTION public.actualizar_fecha();



CREATE TRIGGER trg_usuarios_updated_at BEFORE UPDATE ON public.usuarios FOR EACH ROW EXECUTE FUNCTION public.actualizar_fecha();



CREATE TRIGGER trg_ventas_updated_at BEFORE UPDATE ON public.ventas FOR EACH ROW EXECUTE FUNCTION public.actualizar_fecha();



ALTER TABLE ONLY public.auditoria
    ADD CONSTRAINT auditoria_negocio_id_fkey FOREIGN KEY (negocio_id) REFERENCES public.negocios(id);



ALTER TABLE ONLY public.auditoria
    ADD CONSTRAINT auditoria_negocio_id_sucursal_id_fkey FOREIGN KEY (negocio_id, sucursal_id) REFERENCES public.sucursales(negocio_id, id);



ALTER TABLE ONLY public.auditoria
    ADD CONSTRAINT auditoria_negocio_id_usuario_id_fkey FOREIGN KEY (negocio_id, usuario_id) REFERENCES public.usuarios(negocio_id, id);



ALTER TABLE ONLY public.categorias
    ADD CONSTRAINT categorias_negocio_id_fkey FOREIGN KEY (negocio_id) REFERENCES public.negocios(id);



ALTER TABLE ONLY public.codigos_barras
    ADD CONSTRAINT codigos_barras_negocio_id_producto_id_fkey FOREIGN KEY (negocio_id, producto_id) REFERENCES public.productos(negocio_id, id);



ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_negocio_id_proveedor_id_fkey FOREIGN KEY (negocio_id, proveedor_id) REFERENCES public.proveedores(negocio_id, id);



ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_negocio_id_sucursal_id_fkey FOREIGN KEY (negocio_id, sucursal_id) REFERENCES public.sucursales(negocio_id, id);



ALTER TABLE ONLY public.compras
    ADD CONSTRAINT compras_negocio_id_usuario_id_fkey FOREIGN KEY (negocio_id, usuario_id) REFERENCES public.usuarios(negocio_id, id);



ALTER TABLE ONLY public.detalle_compras
    ADD CONSTRAINT detalle_compras_negocio_id_compra_id_fkey FOREIGN KEY (negocio_id, compra_id) REFERENCES public.compras(negocio_id, id);



ALTER TABLE ONLY public.detalle_compras
    ADD CONSTRAINT detalle_compras_negocio_id_producto_id_fkey FOREIGN KEY (negocio_id, producto_id) REFERENCES public.productos(negocio_id, id);



ALTER TABLE ONLY public.detalle_ventas
    ADD CONSTRAINT detalle_ventas_negocio_id_producto_id_fkey FOREIGN KEY (negocio_id, producto_id) REFERENCES public.productos(negocio_id, id);



ALTER TABLE ONLY public.detalle_ventas
    ADD CONSTRAINT detalle_ventas_negocio_id_venta_id_fkey FOREIGN KEY (negocio_id, venta_id) REFERENCES public.ventas(negocio_id, id);



ALTER TABLE ONLY public.inventario
    ADD CONSTRAINT inventario_negocio_id_producto_id_fkey FOREIGN KEY (negocio_id, producto_id) REFERENCES public.productos(negocio_id, id);



ALTER TABLE ONLY public.inventario
    ADD CONSTRAINT inventario_negocio_id_sucursal_id_fkey FOREIGN KEY (negocio_id, sucursal_id) REFERENCES public.sucursales(negocio_id, id);



ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_negocio_id_sucursal_id_producto_id_fkey FOREIGN KEY (negocio_id, sucursal_id, producto_id) REFERENCES public.inventario(negocio_id, sucursal_id, producto_id);



ALTER TABLE ONLY public.movimientos_inventario
    ADD CONSTRAINT movimientos_inventario_negocio_id_usuario_id_fkey FOREIGN KEY (negocio_id, usuario_id) REFERENCES public.usuarios(negocio_id, id);



ALTER TABLE ONLY public.pagos_ventas
    ADD CONSTRAINT pagos_ventas_negocio_id_venta_id_fkey FOREIGN KEY (negocio_id, venta_id) REFERENCES public.ventas(negocio_id, id);



ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_negocio_id_categoria_id_fkey FOREIGN KEY (negocio_id, categoria_id) REFERENCES public.categorias(negocio_id, id);



ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_negocio_id_fkey FOREIGN KEY (negocio_id) REFERENCES public.negocios(id);



ALTER TABLE ONLY public.productos
    ADD CONSTRAINT productos_unidad_medida_id_fkey FOREIGN KEY (unidad_medida_id) REFERENCES public.unidades_medida(id);



ALTER TABLE ONLY public.proveedores
    ADD CONSTRAINT proveedores_negocio_id_fkey FOREIGN KEY (negocio_id) REFERENCES public.negocios(id);



ALTER TABLE ONLY public.roles_permisos
    ADD CONSTRAINT roles_permisos_permiso_id_fkey FOREIGN KEY (permiso_id) REFERENCES public.permisos(id);



ALTER TABLE ONLY public.roles_permisos
    ADD CONSTRAINT roles_permisos_rol_id_fkey FOREIGN KEY (rol_id) REFERENCES public.roles(id);



ALTER TABLE ONLY public.sucursales
    ADD CONSTRAINT sucursales_negocio_id_fkey FOREIGN KEY (negocio_id) REFERENCES public.negocios(id);



ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_negocio_id_fkey FOREIGN KEY (negocio_id) REFERENCES public.negocios(id);



ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_negocio_id_sucursal_id_fkey FOREIGN KEY (negocio_id, sucursal_id) REFERENCES public.sucursales(negocio_id, id);



ALTER TABLE ONLY public.usuarios
    ADD CONSTRAINT usuarios_rol_id_fkey FOREIGN KEY (rol_id) REFERENCES public.roles(id);



ALTER TABLE ONLY public.ventas
    ADD CONSTRAINT ventas_negocio_id_sucursal_id_fkey FOREIGN KEY (negocio_id, sucursal_id) REFERENCES public.sucursales(negocio_id, id);



ALTER TABLE ONLY public.ventas
    ADD CONSTRAINT ventas_negocio_id_usuario_cancelacion_id_fkey FOREIGN KEY (negocio_id, usuario_cancelacion_id) REFERENCES public.usuarios(negocio_id, id);



ALTER TABLE ONLY public.ventas
    ADD CONSTRAINT ventas_negocio_id_usuario_id_fkey FOREIGN KEY (negocio_id, usuario_id) REFERENCES public.usuarios(negocio_id, id);



CREATE POLICY aislamiento_negocio ON public.auditoria TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.categorias TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.codigos_barras TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.compras TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.detalle_compras TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.detalle_ventas TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.inventario TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.movimientos_inventario TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.negocios TO flux_ops_app USING ((id = public.negocio_actual())) WITH CHECK ((id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.pagos_ventas TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.productos TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.proveedores TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.sucursales TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.usuarios TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



CREATE POLICY aislamiento_negocio ON public.ventas TO flux_ops_app USING ((negocio_id = public.negocio_actual())) WITH CHECK ((negocio_id = public.negocio_actual()));



ALTER TABLE public.auditoria ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.categorias ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.codigos_barras ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.compras ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.detalle_compras ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.detalle_ventas ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.inventario ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.movimientos_inventario ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.negocios ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.pagos_ventas ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.productos ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.proveedores ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.sucursales ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.usuarios ENABLE ROW LEVEL SECURITY;


ALTER TABLE public.ventas ENABLE ROW LEVEL SECURITY;
COMMIT;
