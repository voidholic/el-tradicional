-- =============================================================================
-- La descripción de los 30 productos (la que enseña la página /producto/:id)
-- =============================================================================
-- Textos cortos y verdaderos: los panes y dulces, según su receta (RECETAS) y
-- sus tamaños; las bebidas de reventa, qué son, su tamaño y con qué pan van.
-- Se guardan como lo hace FN_ADMIN_PRODUCTO_DESCRIBIR (espacios juntados,
-- vacío es NULL, hasta 300 letras). Esa función pide una cuenta con permiso, y
-- una migración no tiene sesión: por eso se repite aquí su mismo UPDATE.
--
-- No pisa nada: si algún producto ya tiene descripción (escrita desde el
-- panel), se detiene. Después se cambian desde Panel → Productos.
-- =============================================================================

CREATE TEMP TABLE TMP_DESCRIPCIONES (PRO_Codigo CHAR(6), Texto TEXT);
INSERT INTO TMP_DESCRIPCIONES VALUES
    ('PRO001', 'El pan de siempre para el desayuno: harina de trigo, un poco de mantequilla, azúcar y huevo, levado con levadura fresca. Miga suave, rico solo o con un pedazo de queso.'),
    ('PRO002', 'Lleva más mantequilla que el pan redondo y la masa se enrolla antes de hornear, por eso se abre en capas suaves. Con mermelada o con queso queda delicioso.'),
    ('PRO003', 'La más sencilla de la casa: solo harina de trigo, agua, levadura y sal, sin grasa ni azúcar. Alargada y de corteza firme, se parte fácil para rellenarla.'),
    ('PRO004', 'Por fuera, masa de harina con mantequilla y una pizca de azúcar; por dentro, queso fresco. La empanada de toda la vida para una bebida caliente a media tarde.'),
    ('PRO005', 'Masa suave con trozos de chocolate en barra, mantequilla, huevo y un poco más de azúcar que nuestros panes de sal. Es dulce, pero sigue siendo pan.'),
    ('PRO006', 'Primo dulce del pan redondo: más azúcar en la masa, mantequilla, huevo y grageas de colores por encima. Se reconoce de lejos en la vitrina.'),
    ('PRO007', 'Solo dos ingredientes: claras de huevo batidas con azúcar y horneadas hasta quedar secas. Livianos y crujientes, se deshacen apenas los muerdes.'),
    ('PRO008', 'Galletas de mantequilla con harina de trigo, huevo y chispas de chocolate repartidas en la masa. La porción alcanza para la lonchera o para un vaso de leche.'),
    ('PRO009', 'Rebanada de bizcocho hecho con chocolate en barra y cacao en polvo, leche, mantequilla y huevo. Para el que quiere chocolate de verdad, sin medias tintas.'),
    ('PRO010', 'El bizcocho de vainilla de los cumpleaños: harina, leche, mantequilla, huevo y esencia de vainilla. Se vende por rebanada, así no hay que esperar una fiesta.'),
    ('PRO011', 'Base de galleta molida con mantequilla y encima una crema de queso crema, azúcar, huevo y limón. Fresca y un poquito ácida; viene en rebanada.'),
    ('PRO012', 'Gaseosa de cola en tres tamaños: 500 ml para uno solo, 1 L o 2 L para compartir en la mesa. Acompaña muy bien una empanada de queso y jamón.'),
    ('PRO013', 'Gaseosa Fanta en botella de 500 ml o de 1 L. Su sabor dulce y frutal hace buena pareja con algo salado, como un cacho o una palanqueta.'),
    ('PRO014', 'Gaseosa transparente de lima y limón; hay de 500 ml y de 1 L. Cae bien después de algo dulce, como unos suspiros o un alfajor.'),
    ('PRO015', 'Agua embotellada, de medio litro o de litro. Lo más simple para pasar cualquier pan, y la que conviene si ya llevas algo dulce como galletas o un tres leches.'),
    ('PRO016', 'Bebida deportiva, en botella de 1 L o de medio litro, para cuando vienes de entrenar o de caminar al sol. Con un pan integral te arma un refrigerio rápido.'),
    ('PRO017', 'La preparamos aquí con leche entera, avena en hojuelas, azúcar y canela, y se sirve fría. Hay de 300 ml y de 500 ml; con un injerto al lado ya es merienda.'),
    ('PRO018', 'Dos tapitas suaves de harina, mantequilla y huevo, unidas con un relleno de leche cocida con azúcar y un toque de vainilla. Un bocado pequeño para la tarde.'),
    ('PRO019', 'Avena con leche de la marca Toni, en envase individual listo para tomar. Buena compañía para un pan enrollado o un cacho a la salida de clases.'),
    ('PRO020', 'Cuadrado de brownie: chocolate en barra, cacao y bastante mantequilla, con muy poca harina. Por eso queda húmedo y denso por dentro.'),
    ('PRO021', 'Pan en forma de cuernito, con leche y mantequilla en la masa, que lo dejan más suave que el pan de sal. Lleva huevo y poca azúcar; ideal para desayunar.'),
    ('PRO022', 'Empanada con jamón y queso fresco por dentro, y por fuera una masa de harina y mantequilla. Es la más completa de las nuestras: sirve de almuerzo ligero o de refrigerio.'),
    ('PRO023', 'Gaseosa de fresa de la marca Fioravanti, en botella personal. Dulce y de color rojo, combina con una quesadilla o un pan redondo dulce.'),
    ('PRO024', 'Agua mineral con gas, en botella personal. Como no tiene azúcar, equilibra bien algo dulce, por ejemplo un brownie o una rebanada de cheesecake.'),
    ('PRO025', 'Pan dulce con azúcar, huevo, mantequilla y unas gotas de vainilla en la masa de trigo. Suave y esponjoso; se come solo o abierto con mantequilla.'),
    ('PRO026', 'Pan de harina de trigo con avena en hojuelas mezclada en la masa, y apenas algo de mantequilla y azúcar. Tiene más textura que el pan blanco y rinde para sánduches.'),
    ('PRO027', 'La quesadilla de siempre: base de masa de trigo con un relleno horneado de queso fresco, azúcar, leche y huevo. Dulce y salada a la vez, pide un vaso de avena.'),
    ('PRO028', 'Tarta sobre una masa de mantequilla, con una crema hecha con leche, huevo, azúcar y limón, y fresas por encima. Se vende por porción.'),
    ('PRO029', 'Yogurt bebible Toni en envase de una porción. Frío, junto a unas galletas o un pan integral, sale un refrigerio de media mañana.'),
    ('PRO030', 'Bizcocho de vainilla bien empapado en leche, con huevo, azúcar y algo de canela. Se sirve frío y por porción, como debe ser este postre.');

DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM TMP_DESCRIPCIONES t JOIN PRODUCTOS p USING (PRO_Codigo)
                WHERE p.PRO_Descripcion IS NOT NULL) THEN
        RAISE EXCEPTION 'Esta migración ya estaba aplicada (o alguien ya escribió una descripción en el panel)';
    END IF;
    IF (SELECT count(*) FROM TMP_DESCRIPCIONES t JOIN PRODUCTOS p USING (PRO_Codigo)) <> (SELECT count(*) FROM TMP_DESCRIPCIONES) THEN
        RAISE EXCEPTION 'Falta algún producto de la lista';
    END IF;
    IF EXISTS (SELECT 1 FROM TMP_DESCRIPCIONES
                WHERE length(regexp_replace(btrim(Texto), '\s+', ' ', 'g')) > 300) THEN
        RAISE EXCEPTION 'La descripción va hasta 300 letras.';
    END IF;
END $$;

-- El mismo UPDATE que FN_ADMIN_PRODUCTO_DESCRIBIR.
UPDATE PRODUCTOS p
   SET PRO_Descripcion = NULLIF(regexp_replace(btrim(t.Texto), '\s+', ' ', 'g'), '')
  FROM TMP_DESCRIPCIONES t
 WHERE t.PRO_Codigo = p.PRO_Codigo;

DROP TABLE TMP_DESCRIPCIONES;
