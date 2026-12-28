-- =====================================================================
-- El WhatsApp del local en la base y las unidades en palabras
-- (29 de diciembre de 2026). La reversa está en supabase/reversas/.
--
--   1. TIENDAS: los datos del local que el sitio enseña (por ahora el
--      WhatsApp). Antes el número estaba escrito en el código de la página;
--      ahora se cambia desde el panel (sección Tienda) sin publicar el sitio.
--      El local está en un cantón (TIENDAS N:1 CANTONES) y guarda quién lo
--      cambió por última vez (TIENDAS N:1 USUARIOS).
--   2. El permiso tienda.gestionar, para el Administrador.
--   3. FN_TIENDA_CONTACTO (pública, la usa GET /tienda), FN_ADMIN_TIENDA y
--      FN_ADMIN_TIENDA_EDITAR (el panel).
--   4. FN_CANTIDAD_TEXTO dice la unidad entera, como el panel: «2,2
--      quintales» y no «2,2 qq». La usa el aviso de Producción cuando falta
--      un insumo.
--   5. La descripción de cada producto (PRO_Descripcion, que ya existía y
--      estaba vacía): el panel la lista (FN_ADMIN_PRODUCTOS) y la guarda
--      (FN_ADMIN_PRODUCTO_DESCRIBIR). La enseña la página /producto/:id.
-- =====================================================================

DO $$
BEGIN
    IF to_regclass('public.tiendas') IS NOT NULL THEN
        RAISE EXCEPTION 'Esta migración ya estaba aplicada (existe TIENDAS)';
    END IF;
END $$;


-- ---- 1. TIENDAS -----------------------------------------------------------------
-- El WhatsApp va como un celular de Ecuador (09 y ocho cifras), igual que
-- USUARIOS y EMPLEADOS; la página lo pasa a +593 para el enlace.
CREATE SEQUENCE SEQ_TIENDAS MAXVALUE 999;
CREATE TABLE TIENDAS (
    TIE_Codigo      CHAR(6)     NOT NULL DEFAULT 'TIE' || LPAD(nextval('SEQ_TIENDAS')::TEXT, 3, '0'),
    CAN_Codigo      CHAR(4)     NOT NULL,
    USU_Codigo      CHAR(10),
    TIE_Nombre      VARCHAR(60) NOT NULL,
    TIE_WhatsApp    CHAR(10)    NOT NULL,
    TIE_Actualizada TIMESTAMPTZ NOT NULL DEFAULT now(),
    CONSTRAINT PK_TIENDAS PRIMARY KEY (TIE_Codigo),
    CONSTRAINT UQ_TIENDAS_Nombre UNIQUE (TIE_Nombre),
    CONSTRAINT FK_TIENDAS_CANTONES FOREIGN KEY (CAN_Codigo)
        REFERENCES CANTONES (CAN_Codigo) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT FK_TIENDAS_USUARIOS FOREIGN KEY (USU_Codigo)
        REFERENCES USUARIOS (USU_Codigo) ON UPDATE CASCADE ON DELETE RESTRICT,
    CONSTRAINT CK_TIENDAS_Codigo CHECK (TIE_Codigo ~ '^TIE[0-9]{3}$'),
    CONSTRAINT CK_TIENDAS_Nombre CHECK (btrim(TIE_Nombre) <> ''),
    CONSTRAINT CK_TIENDAS_WhatsApp CHECK (TIE_WhatsApp ~ '^09[0-9]{8}$')
);
ALTER SEQUENCE SEQ_TIENDAS OWNED BY TIENDAS.TIE_Codigo;
CREATE INDEX IX_TIENDAS_Canton ON TIENDAS (CAN_Codigo);
CREATE INDEX IX_TIENDAS_Usuario ON TIENDAS (USU_Codigo);

CREATE TRIGGER TG_TIENDAS_AUDITORIA AFTER INSERT OR UPDATE OR DELETE ON TIENDAS
FOR EACH ROW EXECUTE FUNCTION FN_AUDITORIAS_REGISTRAR('tie_codigo');

ALTER TABLE TIENDAS ENABLE ROW LEVEL SECURITY;

-- El número de ejemplo que tenía la página; se cambia en el panel.
INSERT INTO TIENDAS (TIE_Nombre, TIE_WhatsApp, CAN_Codigo) VALUES ('El Tradicional', '0990000000', '1501');


-- ---- 2. El permiso --------------------------------------------------------------
INSERT INTO PERMISOS (PER_Nombre, PER_Descripcion)
VALUES ('tienda.gestionar', 'Cambiar el WhatsApp y los datos del local');

INSERT INTO ROLES_PERMISOS (ROL_Codigo, PER_Codigo)
SELECT r.ROL_Codigo, p.PER_Codigo
  FROM ROLES r, PERMISOS p
 WHERE r.ROL_Nombre = 'Administrador' AND p.PER_Nombre = 'tienda.gestionar';


-- ---- 3. Las funciones -----------------------------------------------------------
-- Lo que enseña la página (sin sesión): el nombre y el WhatsApp del local.
CREATE FUNCTION FN_TIENDA_CONTACTO() RETURNS JSONB
LANGUAGE sql STABLE SET search_path = public AS $$
    SELECT jsonb_build_object('nombre', TIE_Nombre, 'whatsapp', TIE_WhatsApp)
      FROM TIENDAS ORDER BY TIE_Codigo LIMIT 1;
$$;

-- Lo mismo para el panel, con cuándo y quién lo cambió por última vez. Es
-- STABLE, así que pregunta el permiso con FN_TIENE_PERMISO (solo lee) y no
-- con FN_EXIGIR_PERMISO (que escribe app.usuario).
CREATE FUNCTION FN_ADMIN_TIENDA(p_auth UUID) RETURNS JSONB
LANGUAGE plpgsql STABLE SET search_path = public AS $$
BEGIN
    IF NOT FN_TIENE_PERMISO(p_auth, 'tienda.gestionar') THEN
        RAISE EXCEPTION 'No tienes permiso para esto.' USING ERRCODE = '42501';
    END IF;
    RETURN (
        SELECT jsonb_build_object(
            'codigo',     t.TIE_Codigo,
            'nombre',     t.TIE_Nombre,
            'whatsapp',   t.TIE_WhatsApp,
            'canton',     c.CAN_Nombre,
            'actualizada', t.TIE_Actualizada,
            'quien',      NULLIF(btrim(COALESCE(u.USU_Nombres, '') || ' ' || COALESCE(u.USU_Apellidos, '')), ''))
          FROM TIENDAS t
          JOIN CANTONES c ON c.CAN_Codigo = t.CAN_Codigo
          LEFT JOIN USUARIOS u ON u.USU_Codigo = t.USU_Codigo
         ORDER BY t.TIE_Codigo LIMIT 1);
END;
$$;

-- Cambia el WhatsApp. Acepta 0991234567, 099 123 4567 o +593 99 123 4567.
CREATE FUNCTION FN_ADMIN_TIENDA_EDITAR(p_auth UUID, p_datos JSONB) RETURNS JSONB
LANGUAGE plpgsql SET search_path = public AS $$
DECLARE
    v_usuario CHAR(10);
    v_numero  TEXT := regexp_replace(COALESCE(p_datos->>'whatsapp', ''), '[\s()-]', '', 'g');
BEGIN
    v_usuario := FN_EXIGIR_PERMISO(p_auth, 'tienda.gestionar');
    -- +593 9... -> 09...
    IF v_numero ~ '^\+?5939[0-9]{8}$' THEN
        v_numero := '0' || right(v_numero, 9);
    END IF;
    IF v_numero !~ '^09[0-9]{8}$' THEN
        RAISE EXCEPTION 'Escribe un celular de Ecuador: 09 y ocho cifras (por ejemplo 0991234567).' USING ERRCODE = '22023';
    END IF;
    UPDATE TIENDAS
       SET TIE_WhatsApp = v_numero, USU_Codigo = v_usuario, TIE_Actualizada = now()
     WHERE TIE_Codigo = (SELECT min(TIE_Codigo) FROM TIENDAS);
    RETURN FN_ADMIN_TIENDA(p_auth);
END;
$$;


-- ---- 4. Las unidades en palabras ------------------------------------------------
-- g y ml pasan a kg y L desde mil; kg y L se quedan cortas (se entienden).
-- Las demás, enteras y en singular o plural, como cant() del panel.
CREATE OR REPLACE FUNCTION FN_CANTIDAD_TEXTO(p_cantidad NUMERIC, p_unidad TEXT)
RETURNS TEXT
LANGUAGE sql IMMUTABLE SET search_path = public AS $$
    SELECT CASE
        WHEN p_unidad IN ('g', 'ml') AND p_cantidad >= 1000 THEN
            replace(trim_scale(round(p_cantidad / 1000, 2))::TEXT, '.', ',')
            || CASE p_unidad WHEN 'g' THEN ' kg' ELSE ' L' END
        WHEN p_unidad IN ('g', 'ml', 'kg', 'L') OR n.uno IS NULL THEN
            replace(trim_scale(round(p_cantidad, 2))::TEXT, '.', ',') || ' ' || p_unidad
        ELSE
            replace(trim_scale(CASE WHEN p_unidad = 'u' THEN ceil(p_cantidad) ELSE round(p_cantidad, 2) END)::TEXT, '.', ',')
            || ' ' || CASE WHEN abs(p_cantidad) = 1 THEN n.uno ELSE n.varios END
    END
      FROM (SELECT 1) AS x
      LEFT JOIN (VALUES
            ('u',      'unidad',           'unidades'),
            ('qq',     'quintal',          'quintales'),
            ('saco',   'saco',             'sacos'),
            ('cubeta', 'cubeta de 30',     'cubetas de 30'),
            ('paca12', 'paca de 12',       'pacas de 12'),
            ('paca6',  'paca de 6',        'pacas de 6'),
            ('paq500', 'paquete de 500 g', 'paquetes de 500 g'),
            ('bot20',  'botellón de 20 L', 'botellones de 20 L')
           ) AS n (abreviatura, uno, varios) ON n.abreviatura = p_unidad;
$$;


-- ---- 5. La descripción de cada producto -----------------------------------------
-- La lista del panel, igual que antes y con la descripción.
CREATE OR REPLACE FUNCTION FN_ADMIN_PRODUCTOS(p_auth UUID) RETURNS JSONB
LANGUAGE plpgsql STABLE SET search_path = public AS $$
BEGIN
    IF NOT FN_TIENE_PERMISO(p_auth, 'productos.gestionar') THEN
        RAISE EXCEPTION 'No tienes permiso para esto.' USING ERRCODE = '42501';
    END IF;
    RETURN (SELECT COALESCE(jsonb_agg(jsonb_build_object(
                'codigo',      p.PRO_Codigo,
                'nombre',      p.PRO_Nombre,
                'categoria',   c.CAT_Nombre,
                'disponible',  p.PRO_Disponible,
                'destacado',   p.PRO_Destacado,
                'descripcion', COALESCE(p.PRO_Descripcion, ''),
                'tamanos',     (SELECT jsonb_agg(jsonb_build_object(
                                      'codigo', t.TAM_Codigo, 'nombre', t.TAM_Descripcion, 'precio', pt.PTA_Precio)
                                      ORDER BY pt.PTA_Orden)
                                 FROM PRODUCTOS_TAMANOS pt JOIN TAMANOS t ON t.TAM_Codigo = pt.TAM_Codigo
                                WHERE pt.PRO_Codigo = p.PRO_Codigo))
                ORDER BY p.PRO_Codigo), '[]')
              FROM PRODUCTOS p JOIN CATEGORIAS c ON c.CAT_Codigo = p.CAT_Codigo);
END;
$$;

-- Guarda la descripción (vacía la borra). Devuelve { codigo, descripcion }.
CREATE FUNCTION FN_ADMIN_PRODUCTO_DESCRIBIR(p_auth UUID, p_producto TEXT, p_texto TEXT) RETURNS JSONB
LANGUAGE plpgsql SET search_path = public AS $$
DECLARE
    v_texto TEXT := NULLIF(regexp_replace(btrim(COALESCE(p_texto, '')), '\s+', ' ', 'g'), '');
BEGIN
    PERFORM FN_EXIGIR_PERMISO(p_auth, 'productos.gestionar');
    IF length(v_texto) > 300 THEN
        RAISE EXCEPTION 'La descripción va hasta 300 letras.' USING ERRCODE = '22023';
    END IF;
    UPDATE PRODUCTOS SET PRO_Descripcion = v_texto WHERE PRO_Codigo = p_producto;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Ese producto no existe.' USING ERRCODE = '22023';
    END IF;
    RETURN jsonb_build_object('codigo', p_producto, 'descripcion', COALESCE(v_texto, ''));
END;
$$;
