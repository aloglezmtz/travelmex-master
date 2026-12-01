-- =====================================================================
-- TravelMex — Migración: Agregar Destinos Desde la App
-- Ejecutar DESPUÉS de migration_mas_destinos.sql
--
-- Hasta ahora, la única forma de dar de alta un destino era escribir
-- SQL a mano en el Dashboard de Supabase. Esta migración habilita una
-- pantalla real en la app ("Agregar destino") para que cualquier
-- usuario con sesión iniciada pueda sugerir un lugar nuevo.
-- =====================================================================

-- Traza quién dio de alta cada destino (útil si más adelante quieres
-- moderar o dar reversa a una entrada).
ALTER TABLE destinations ADD COLUMN IF NOT EXISTS created_by UUID REFERENCES profiles(id);

-- Política de inserción: cualquier usuario autenticado puede agregar
-- un destino nuevo. (La lectura ya era pública desde el inicio del
-- proyecto — esto solo habilita ESCRITURA para usuarios con sesión.)
DROP POLICY IF EXISTS "Authenticated users can add destinations" ON destinations;
CREATE POLICY "Authenticated users can add destinations" ON destinations
    FOR INSERT
    WITH CHECK (auth.uid() IS NOT NULL);

-- Nota: si más adelante quieres restringir esto solo a ustedes dos
-- (Emiliano y Alondra) en vez de cualquier usuario registrado, avísame
-- y lo cambiamos a una lista de correos o un campo is_admin en
-- profiles — hoy cualquier cuenta autenticada puede agregar destinos.
