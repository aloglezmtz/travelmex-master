-- =====================================================================
-- TravelMex — Migración: Visitas Reales
-- Ejecutar DESPUÉS de migration_tags.sql
--
-- El prototipo appPresentacion.html muestra un stat "27 Visitas" y una
-- pestaña "Visitas" en el perfil, pero ese concepto nunca existió en la
-- base de datos — el número que se veía en la app era literalmente un
-- texto fijo ('27') en el código, no un dato real. Esta migración crea
-- la tabla real: se registra una visita cada vez que el usuario abre
-- el detalle de un destino (una sola vez por destino, no se acumula
-- cada vez que reabre el mismo lugar).
-- =====================================================================

CREATE TABLE IF NOT EXISTS visits (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    destination_id UUID NOT NULL REFERENCES destinations(id) ON DELETE CASCADE,
    visited_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE (user_id, destination_id)
);

CREATE INDEX IF NOT EXISTS idx_visits_user ON visits(user_id);
CREATE INDEX IF NOT EXISTS idx_visits_destination ON visits(destination_id);

ALTER TABLE visits ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own visits" ON visits;
CREATE POLICY "Users can view own visits" ON visits
    FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can record own visits" ON visits;
CREATE POLICY "Users can record own visits" ON visits
    FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can update own visits" ON visits;
CREATE POLICY "Users can update own visits" ON visits
    FOR UPDATE USING (auth.uid() = user_id);
