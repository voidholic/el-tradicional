-- =============================================================================
-- La auditoría de las cuentas retiradas, sin sus datos personales
-- =============================================================================
-- 20261229130000 anonimizó USU0000002, USU0000005, EMP0000003 y PVD0000001,
-- pero AUDITORIAS guarda la fila completa de antes y de después de cada
-- cambio, así que sus datos originales seguían ahí.
--
-- En cada registro de auditoría de esas cuatro filas, los campos personales
-- (nombres, correo, celular, cédula, dirección…) se reemplazan por los valores
-- anonimizados que tienen hoy. El resto queda igual: quién hizo el cambio,
-- cuándo, qué operación, y los campos que no son personales (estado, sueldo,
-- cargo…). No se agrega ni se borra ningún registro.
--
-- AUDITORIAS no deja cambiar lo anotado (TG_AUDITORIAS_FIJO). Esta migración
-- lo apaga solo mientras corre, dentro de la misma transacción, y lo vuelve a
-- encender al final: si algo falla, no queda apagado.
--
-- La reversa tiene los datos originales y vive fuera del repo (ver
-- supabase/reversas/ del mismo nombre).
-- =============================================================================

-- Los campos personales de cada fila, con su valor anonimizado de hoy.
CREATE TEMP TABLE TMP_ANONIMOS AS
SELECT 'USUARIOS'::TEXT AS tabla, USU_Codigo::TEXT AS clave,
       jsonb_build_object('usu_nombres', USU_Nombres, 'usu_apellidos', USU_Apellidos,
                          'usu_correo', USU_Correo, 'usu_celular', USU_Celular) AS datos
  FROM USUARIOS WHERE USU_Codigo IN ('USU0000002', 'USU0000005')
UNION ALL
SELECT 'EMPLEADOS', EMP_Codigo::TEXT,
       jsonb_build_object('emp_primernombre', EMP_PrimerNombre, 'emp_segundonombre', EMP_SegundoNombre,
                          'emp_primerapellido', EMP_PrimerApellido, 'emp_segundoapellido', EMP_SegundoApellido,
                          'emp_cedula', EMP_Cedula, 'emp_fechanacimiento', EMP_FechaNacimiento,
                          'emp_tiposangre', EMP_TipoSangre, 'emp_correo', EMP_Correo,
                          'emp_celular', EMP_Celular, 'emp_direccion', EMP_Direccion, 'emp_foto', EMP_Foto,
                          'emp_banco', EMP_Banco, 'emp_cuentabancaria', EMP_CuentaBancaria)
  FROM EMPLEADOS WHERE EMP_Codigo = 'EMP0000003'
UNION ALL
SELECT 'PROVEEDORES', PVD_Codigo::TEXT,
       jsonb_build_object('pvd_identificacion', PVD_Identificacion, 'pvd_razonsocial', PVD_RazonSocial,
                          'pvd_telefono', PVD_Telefono, 'pvd_celular', PVD_Celular,
                          'pvd_correo', PVD_Correo, 'pvd_direccion', PVD_Direccion)
  FROM PROVEEDORES WHERE PVD_Codigo = 'PVD0000001';

-- Las anonimizadas tienen que existir (20261229130000 aplicada).
DO $$
BEGIN
    IF (SELECT count(*) FROM TMP_ANONIMOS) <> 4
       OR EXISTS (SELECT 1 FROM USUARIOS WHERE USU_Codigo = 'USU0000002' AND USU_Correo NOT LIKE 'retirado.%@ejemplo.invalid') THEN
        RAISE EXCEPTION 'Primero va 20261229130000_retirar_cuentas_anteriores';
    END IF;
END $$;

-- Un JSON con los campos personales cambiados (solo los que ya tenía).
CREATE TEMP TABLE TMP_NUEVOS AS
SELECT a.AUD_Codigo,
       CASE WHEN a.AUD_Antes IS NULL THEN NULL ELSE a.AUD_Antes ||
            COALESCE((SELECT jsonb_object_agg(k, v) FROM jsonb_each(t.datos) AS e (k, v) WHERE a.AUD_Antes ? k), '{}') END AS antes,
       CASE WHEN a.AUD_Despues IS NULL THEN NULL ELSE a.AUD_Despues ||
            COALESCE((SELECT jsonb_object_agg(k, v) FROM jsonb_each(t.datos) AS e (k, v) WHERE a.AUD_Despues ? k), '{}') END AS despues
  FROM AUDITORIAS a
  JOIN TMP_ANONIMOS t ON t.tabla = a.AUD_Tabla AND t.clave = trim(a.AUD_Clave);

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM TMP_NUEVOS n JOIN AUDITORIAS a USING (AUD_Codigo)
                    WHERE n.antes IS DISTINCT FROM a.AUD_Antes OR n.despues IS DISTINCT FROM a.AUD_Despues) THEN
        RAISE EXCEPTION 'Esta migración ya estaba aplicada';
    END IF;
END $$;

ALTER TABLE AUDITORIAS DISABLE TRIGGER TG_AUDITORIAS_FIJO;

UPDATE AUDITORIAS a
   SET AUD_Antes = n.antes, AUD_Despues = n.despues
  FROM TMP_NUEVOS n
 WHERE n.AUD_Codigo = a.AUD_Codigo
   AND (n.antes IS DISTINCT FROM a.AUD_Antes OR n.despues IS DISTINCT FROM a.AUD_Despues);

ALTER TABLE AUDITORIAS ENABLE TRIGGER TG_AUDITORIAS_FIJO;

DROP TABLE TMP_NUEVOS;
DROP TABLE TMP_ANONIMOS;
