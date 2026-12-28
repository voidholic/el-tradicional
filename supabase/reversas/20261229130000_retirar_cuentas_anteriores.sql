-- Reversa de 20261229130000_retirar_cuentas_anteriores.sql
--
-- Deshacer una anonimización es volver a poner los datos personales, y esos
-- datos no pueden estar en el repo. La reversa de verdad está en el respaldo
-- local que se sacó antes de aplicarla:
--
--   ~/respaldos-el-tradicional/2026-12-28-antes-anonimizar/reversa-anonimizar.sql
--
-- y se corre con:
--
--   supabase db query --linked -f ~/respaldos-el-tradicional/2026-12-28-antes-anonimizar/reversa-anonimizar.sql
--
-- Este archivo solo avisa, para que nadie crea que la deshizo.
DO $$
BEGIN
    RAISE EXCEPTION 'La reversa está en ~/respaldos-el-tradicional/2026-12-28-antes-anonimizar/reversa-anonimizar.sql (tiene datos personales, no va al repo).';
END $$;
