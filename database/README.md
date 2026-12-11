# PostgreSQL — Flux Ops Abarrotes

Baseline PostgreSQL 17.12. Ejecutar únicamente en una base nueva, vacía y dedicada, como postgres, preferiblemente en una instancia de pruebas independiente. Nunca ejecutar sobre flux_ops existente. Usar psql -X -v ON_ERROR_STOP=1 -f ARCHIVO en orden:

1. bootstrap/000_roles.sql
2. migrations/001_initial_schema.sql
3. migrations/002_security.sql
4. seeds/001_catalogos.sql
5. tests/001_rls_test.sql

El rol se crea NOLOGIN si no existe. Verificar atributos de roles existentes. Configurar contraseña y LOGIN fuera de Git. No contiene datos de clientes ni credenciales. Seed de una sola ejecución, fechas nuevas. Se eliminan metadatos pg_attver del respaldo. La migración de seguridad revoca acceso público a objetos del esquema dedicado; no usar en bases compartidas. No modifica ACL de otras bases.

La API debe establecer app.negocio_id por transacción desde contexto autenticado, usar SQL parametrizado y aplicar permisos comerciales. RLS no protege contra una API comprometida que pueda cambiar el contexto. Los permisos actuales son de lectura; autenticación y escrituras pendientes. Prueba inicial de visibilidad de negocios y privilegios seleccionados, no cubre todas las tablas ni concurrencia. Restauración y pruebas de ejecución pendientes. La base existente requiere reconciliación de línea base, no repetir migraciones.
