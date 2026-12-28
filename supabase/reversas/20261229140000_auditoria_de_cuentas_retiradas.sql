-- Reversa de 20261229140000_auditoria_de_cuentas_retiradas.sql
--
-- Deshacerla es volver a poner datos personales en AUDITORIAS, y esos datos
-- no pueden estar en el repo. La reversa de verdad está en el respaldo local
-- que se sacó antes de aplicarla:
--
--   ~/respaldos-el-tradicional/2026-12-28-antes-auditoria/reversa-auditoria.sql
--
-- y se corre con:
--
--   supabase db query --linked -f ~/respaldos-el-tradicional/2026-12-28-antes-auditoria/reversa-auditoria.sql
--
-- Este archivo solo avisa, para que nadie crea que la deshizo.
DO $$
BEGIN
    RAISE EXCEPTION 'La reversa está en ~/respaldos-el-tradicional/2026-12-28-antes-auditoria/reversa-auditoria.sql (tiene datos personales, no va al repo).';
END $$;
