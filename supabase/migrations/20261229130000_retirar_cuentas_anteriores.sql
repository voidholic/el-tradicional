-- =============================================================================
-- Retirar cuentas en desuso (anonimizar, no borrar)
-- =============================================================================
-- Dos cuentas (USU0000002 y USU0000005), una ficha de empleado (EMP0000003) y
-- el proveedor de prueba PVD0000001 tenían datos personales y ya no se
-- usan. No se borran: sus pedidos, órdenes, recepciones,
-- nómina y auditoría siguen apuntando a ellos. Se reemplaza lo personal por
-- valores ficticios que cumplen las reglas de la base:
--   - nombre «Usuario retirado»;
--   - correo retirado.<código>@ejemplo.invalid (.invalid no existe: RFC 2606);
--   - celular 09000000NN (el prefijo 090 no se asigna a celulares);
--   - cédula 2400000002 (empleado) y 2400000010 (proveedor), válidas y sin uso;
--   - dirección, fecha de nacimiento, tipo de sangre, foto y banco, genéricos
--     o vacíos.
-- Las cuentas quedan inactivas, y en Supabase Auth siguen bloqueadas, con el
-- correo y los metadatos también anonimizados.
--
-- La reversa necesita los valores originales, que no pueden estar en el repo:
-- está en el respaldo local (ver supabase/reversas/ del mismo nombre).
-- =============================================================================

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM USUARIOS WHERE USU_Codigo = 'USU0000002' AND USU_Correo LIKE 'retirado.%@ejemplo.invalid') THEN
        RAISE EXCEPTION 'Esta migración ya estaba aplicada';
    END IF;
    -- Las cédulas ficticias: válidas y que nadie más tenga.
    IF NOT (FN_CEDULA_VALIDA('2400000002') AND FN_CEDULA_VALIDA('2400000010')) THEN
        RAISE EXCEPTION 'Las cédulas ficticias no son válidas';
    END IF;
    IF EXISTS (SELECT 1 FROM EMPLEADOS WHERE EMP_Cedula = '2400000002' AND EMP_Codigo <> 'EMP0000003')
       OR EXISTS (SELECT 1 FROM PROVEEDORES WHERE PVD_Identificacion = '2400000010' AND PVD_Codigo <> 'PVD0000001') THEN
        RAISE EXCEPTION 'Una cédula ficticia ya la usa otro registro';
    END IF;
END $$;

-- 1. Las dos cuentas del sitio: inactivas y sin datos personales.
UPDATE USUARIOS
   SET USU_Nombres   = 'Usuario',
       USU_Apellidos = 'retirado',
       USU_Correo    = 'retirado.' || lower(USU_Codigo) || '@ejemplo.invalid',
       USU_Celular   = '09000000' || right(USU_Codigo, 2),
       USU_Activo    = FALSE
 WHERE USU_Codigo IN ('USU0000002', 'USU0000005');

-- 2. La ficha de empleado: inactiva; se conservan el cargo, el sueldo y las
--    fechas de ingreso porque la nómina y la contabilidad dependen de ellos.
UPDATE EMPLEADOS
   SET EMP_PrimerNombre    = 'Usuario',
       EMP_SegundoNombre   = NULL,
       EMP_PrimerApellido  = 'Retirado',
       EMP_SegundoApellido = NULL,
       EMP_Cedula          = '2400000002',
       EMP_FechaNacimiento = DATE '1990-01-01',
       EMP_TipoSangre      = NULL,
       EMP_Correo          = 'retirado.emp0000003@ejemplo.invalid',
       EMP_Celular         = '0900000003',
       EMP_Direccion       = 'Sin dirección (registro retirado)',
       EMP_Foto            = NULL,
       EMP_Banco           = NULL,
       EMP_CuentaBancaria  = NULL,
       EMP_Activo          = FALSE
 WHERE EMP_Codigo = 'EMP0000003';

-- 3. El proveedor de prueba (ya inactivo) usaba la misma cédula y correo.
UPDATE PROVEEDORES
   SET PVD_Identificacion = '2400000010',
       PVD_Correo         = 'retirado.pvd0000001@ejemplo.invalid'
 WHERE PVD_Codigo = 'PVD0000001';

-- 4. Supabase Auth: el mismo correo ficticio, sin teléfono ni metadatos
--    personales. El bloqueo (banned_until) no se toca.
UPDATE auth.users AS a
   SET email              = u.USU_Correo,
       phone              = NULL,
       email_change       = '',
       raw_user_meta_data = jsonb_build_object('nombres', 'Usuario', 'apellidos', 'retirado')
  FROM USUARIOS AS u
 WHERE a.id = u.USU_CodigoAuth
   AND u.USU_Codigo IN ('USU0000002', 'USU0000005');

UPDATE auth.identities AS i
   SET identity_data = jsonb_build_object('sub', i.user_id::text, 'email', u.USU_Correo,
                                          'email_verified', TRUE, 'phone_verified', FALSE)
  FROM USUARIOS AS u
 WHERE i.user_id = u.USU_CodigoAuth
   AND u.USU_Codigo IN ('USU0000002', 'USU0000005');
