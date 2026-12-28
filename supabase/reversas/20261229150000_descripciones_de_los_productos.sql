-- Reversa de 20261229150000_descripciones_de_los_productos.sql
-- Deja vacías las descripciones de los 30 productos (como estaban antes).
UPDATE PRODUCTOS
   SET PRO_Descripcion = NULL
 WHERE PRO_Codigo IN ('PRO001', 'PRO002', 'PRO003', 'PRO004', 'PRO005', 'PRO006', 'PRO007', 'PRO008', 'PRO009', 'PRO010', 'PRO011', 'PRO012', 'PRO013', 'PRO014', 'PRO015', 'PRO016', 'PRO017', 'PRO018', 'PRO019', 'PRO020', 'PRO021', 'PRO022', 'PRO023', 'PRO024', 'PRO025', 'PRO026', 'PRO027', 'PRO028', 'PRO029', 'PRO030');
