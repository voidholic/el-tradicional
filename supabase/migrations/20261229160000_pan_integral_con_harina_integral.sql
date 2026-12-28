-- =============================================================================
-- El Pan integral lleva harina integral y ajonjolí (28-dic-2026)
-- =============================================================================
-- Hasta hoy su receta era harina de trigo con avena: no tenía harina integral.
-- Esta migración hace, en orden, lo mismo que haría el administrador en el
-- panel, llamando a las mismas funciones (FN_ADMIN_*), así pasan las mismas
-- validaciones y los mismos triggers (lotes, kárdex, asientos, auditoría):
--   1. Crea los insumos "Harina integral" y "Ajonjolí".
--   2. Cambia la receta: 70 % harina integral y 30 % de trigo (para que siga
--      levando), un poco más de agua (la integral absorbe más), la misma
--      avena, y ajonjolí por encima.
--   3. Compra inicial a Molinos Industriales: aprobada y recibida, sin pagar
--      (queda su orden de pago pendiente).
--   4. Una tanda de 20 panes, y comprueba que salieron los dos insumos nuevos.
--   5. La descripción nueva del producto.
-- Una migración no tiene sesión: actúa con la cuenta del administrador
-- (USU0000003), la misma que usaría el panel, y la auditoría lo registra así.
-- Precios aproximados (no hay un precio publicado): harina integral $50,00 el
-- quintal y ajonjolí $4,50 el kilo, sin IVA. Se corrigen desde el panel.
-- =============================================================================

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM MATERIALES WHERE MAT_Nombre IN ('Harina integral', 'Ajonjolí')) THEN
        RAISE EXCEPTION 'Esta migración ya estaba aplicada (existe la Harina integral)';
    END IF;
END $$;

DO $$
DECLARE
    v_auth     UUID;
    v_integral CHAR(6);
    v_ajonjoli CHAR(6);
    v_hoy      DATE := (now() AT TIME ZONE 'America/Guayaquil')::DATE;
    v_orden    CHAR(10);
    v_recep    CHAR(10);
    v_tanda    CHAR(10);
    v_sale_int NUMERIC;
    v_sale_ajo NUMERIC;
    -- El código de un insumo que ya existe, por su nombre.
    m          JSONB := (SELECT jsonb_object_agg(MAT_Nombre, MAT_Codigo) FROM MATERIALES);
BEGIN
    SELECT u.USU_CodigoAuth INTO v_auth
      FROM USUARIOS u JOIN ROLES r USING (ROL_Codigo)
     WHERE u.USU_Codigo = 'USU0000003' AND u.USU_Activo AND u.EMP_Codigo IS NOT NULL
       AND r.ROL_Nombre = 'Administrador';
    IF v_auth IS NULL THEN
        RAISE EXCEPTION 'No está la cuenta del administrador (USU0000003) ligada a un empleado';
    END IF;

    -- 1. Los insumos. Harina integral: como la harina de trigo (quintal, FEFO,
    --    IVA 0 %), pero dura menos (90 días). Ajonjolí: por kilo, FIFO, 180 días.
    v_integral := FN_ADMIN_MATERIAL_GUARDAR(v_auth, NULL, jsonb_build_object(
        'nombre', 'Harina integral', 'tipo', 'TMA001', 'metodo', 'FEFO', 'iva', 'TIV001',
        'unidadCompra', 'UMI003', 'unidadProduccion', 'UMI001',
        'perecible', TRUE, 'diasVida', '90', 'minimo', '5000')) ->> 'codigo';
    v_ajonjoli := FN_ADMIN_MATERIAL_GUARDAR(v_auth, NULL, jsonb_build_object(
        'nombre', 'Ajonjolí', 'tipo', 'TMA001', 'metodo', 'FIFO', 'iva', 'TIV001',
        'unidadCompra', 'UMI002', 'unidadProduccion', 'UMI001',
        'perecible', TRUE, 'diasVida', '180', 'minimo', '300')) ->> 'codigo';

    -- 2. La receta de un pan (en gramos y mililitros).
    PERFORM FN_ADMIN_RECETA_GUARDAR(v_auth, 'PRO026', 'TAM001', jsonb_build_array(
        jsonb_build_object('material', v_integral,                 'cantidad', '35'),
        jsonb_build_object('material', m->>'Harina de trigo',      'cantidad', '15'),
        jsonb_build_object('material', m->>'Agua potable',         'cantidad', '38'),
        jsonb_build_object('material', m->>'Avena en hojuelas',    'cantidad', '15'),
        jsonb_build_object('material', m->>'Mantequilla',          'cantidad', '3'),
        jsonb_build_object('material', m->>'Azúcar',               'cantidad', '3'),
        jsonb_build_object('material', m->>'Levadura fresca',      'cantidad', '2'),
        jsonb_build_object('material', v_ajonjoli,                 'cantidad', '2'),
        jsonb_build_object('material', m->>'Sal',                  'cantidad', '1.2')));

    -- 3. La compra: 1 quintal de harina integral y 2 kilos de ajonjolí.
    v_orden := FN_ADMIN_ORDEN_CREAR(v_auth, jsonb_build_object(
        'proveedor', 'PVD0000003', 'entrega', v_hoy::TEXT,
        'observacion', 'Compra inicial de harina integral y ajonjolí para el Pan integral',
        'lineas', jsonb_build_array(
            jsonb_build_object('material', v_integral, 'cantidad', '1', 'precio', '50.00'),
            jsonb_build_object('material', v_ajonjoli, 'cantidad', '2', 'precio', '4.50')))) ->> 'codigo';
    v_recep := FN_ADMIN_ORDEN_ESTADO(v_auth, v_orden, 'Aprobada') ->> 'pendiente';
    IF v_recep IS NULL THEN
        SELECT RCP_Codigo INTO v_recep FROM RECEPCIONES WHERE OCO_Codigo = v_orden AND RCP_Estado = 'PEN';
    END IF;
    PERFORM FN_ADMIN_RECEPCION_CONFIRMAR(v_auth, v_recep, jsonb_build_array(
        jsonb_build_object('material', v_integral, 'cantidad', '1'),
        jsonb_build_object('material', v_ajonjoli, 'cantidad', '2')), NULL, FALSE);

    -- 4. Una tanda pequeña, y en el kárdex tienen que salir los dos insumos nuevos.
    v_tanda := FN_ADMIN_PRODUCCION_REGISTRAR(v_auth, 'PRO026', 'TAM001', 20) ->> 'codigo';
    SELECT COALESCE(SUM(-kar_cantidad) FILTER (WHERE mat_codigo = v_integral), 0),
           COALESCE(SUM(-kar_cantidad) FILTER (WHERE mat_codigo = v_ajonjoli), 0)
      INTO v_sale_int, v_sale_ajo
      FROM VW_KARDEX WHERE kar_documento = v_tanda;
    IF v_sale_int <> 700 OR v_sale_ajo <> 40 THEN
        RAISE EXCEPTION 'La tanda % no descontó lo esperado: harina integral %, ajonjolí %', v_tanda, v_sale_int, v_sale_ajo;
    END IF;

    -- 5. La descripción, como la guarda el panel.
    PERFORM FN_ADMIN_PRODUCTO_DESCRIBIR(v_auth, 'PRO026',
        'Pan de harina integral, con un poco de harina de trigo para que leve bien, avena en hojuelas en la masa y ajonjolí por encima. '
        || 'Lleva apenas algo de mantequilla y azúcar; tiene más textura que el pan blanco y rinde para sánduches.');

    RAISE NOTICE 'Pan integral: insumos % y %, orden %, recepción %, tanda %', v_integral, v_ajonjoli, v_orden, v_recep, v_tanda;
END $$;
