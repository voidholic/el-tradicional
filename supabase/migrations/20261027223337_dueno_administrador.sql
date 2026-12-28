-- La cuenta del dueño como Administrador. Esta migración ponía como dueño una
-- cuenta que ya no es del proyecto (28 de diciembre de 2026). En la base de
-- producción ya está aplicada; en una base nueva no hace nada, y el
-- Administrador se asigna a mano:
--   UPDATE USUARIOS
--      SET ROL_Codigo = (SELECT ROL_Codigo FROM ROLES WHERE ROL_Nombre = 'Administrador')
--    WHERE USU_Correo = '<correo del dueño>';
SELECT 1;
