SELECT FN_USUARIOS_GUARDAR('00000000-0000-0000-0000-000000000000'::uuid, 'retirado.correo2@ejemplo.invalid', 'otra persona', 'Retirado', '0900000003');
UPDATE USUARIOS
   SET ROL_Codigo = (SELECT ROL_Codigo FROM ROLES WHERE ROL_Nombre = 'Administrador')
 WHERE USU_CodigoAuth = '00000000-0000-0000-0000-000000000000';;
