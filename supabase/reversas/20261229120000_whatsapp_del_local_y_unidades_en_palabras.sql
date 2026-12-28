-- =====================================================================
-- Reversa de 20261229120000_whatsapp_del_local_y_unidades_en_palabras.
-- Se pierde el WhatsApp guardado en el panel (la página vuelve a usar el
-- número escrito en su código) y FN_CANTIDAD_TEXTO vuelve a «2,2 qq».
-- Las descripciones escritas se quedan en PRO_Descripcion (es un dato), pero
-- el panel deja de verlas y de guardarlas.
-- =====================================================================

DROP FUNCTION IF EXISTS FN_ADMIN_PRODUCTO_DESCRIBIR(UUID, TEXT, TEXT);
DROP FUNCTION IF EXISTS FN_ADMIN_TIENDA_EDITAR(UUID, JSONB);
DROP FUNCTION IF EXISTS FN_ADMIN_TIENDA(UUID);
DROP FUNCTION IF EXISTS FN_TIENDA_CONTACTO();

DELETE FROM PERMISOS WHERE PER_Nombre = 'tienda.gestionar';  -- ROLES_PERMISOS cae en cascada

DROP TABLE IF EXISTS TIENDAS;  -- con su secuencia, índices y trigger

CREATE OR REPLACE FUNCTION FN_CANTIDAD_TEXTO(p_cantidad NUMERIC, p_unidad TEXT)
RETURNS TEXT
LANGUAGE sql IMMUTABLE SET search_path = public AS $$
    SELECT CASE
        WHEN p_unidad = 'u' THEN ceil(p_cantidad)::TEXT || ' u'
        WHEN p_unidad IN ('g', 'ml') AND p_cantidad >= 1000 THEN
            replace(trim_scale(round(p_cantidad / 1000, 2))::TEXT, '.', ',')
            || CASE p_unidad WHEN 'g' THEN ' kg' ELSE ' L' END
        ELSE replace(trim_scale(round(p_cantidad, 2))::TEXT, '.', ',') || ' ' || p_unidad
    END;
$$;

-- FN_ADMIN_PRODUCTOS como estaba (sin la descripción).
CREATE OR REPLACE FUNCTION FN_ADMIN_PRODUCTOS(p_auth UUID) RETURNS JSONB
LANGUAGE plpgsql STABLE SET search_path = public AS $$
BEGIN
    IF NOT FN_TIENE_PERMISO(p_auth, 'productos.gestionar') THEN
        RAISE EXCEPTION 'No tienes permiso para esto.' USING ERRCODE = '42501';
    END IF;
    RETURN (SELECT COALESCE(jsonb_agg(jsonb_build_object(
                'codigo',     p.PRO_Codigo,
                'nombre',     p.PRO_Nombre,
                'categoria',  c.CAT_Nombre,
                'disponible', p.PRO_Disponible,
                'destacado',  p.PRO_Destacado,
                'tamanos',    (SELECT jsonb_agg(jsonb_build_object(
                                      'codigo', t.TAM_Codigo, 'nombre', t.TAM_Descripcion, 'precio', pt.PTA_Precio)
                                      ORDER BY pt.PTA_Orden)
                                 FROM PRODUCTOS_TAMANOS pt JOIN TAMANOS t ON t.TAM_Codigo = pt.TAM_Codigo
                                WHERE pt.PRO_Codigo = p.PRO_Codigo))
                ORDER BY p.PRO_Codigo), '[]')
              FROM PRODUCTOS p JOIN CATEGORIAS c ON c.CAT_Codigo = p.CAT_Codigo);
END;
$$;
