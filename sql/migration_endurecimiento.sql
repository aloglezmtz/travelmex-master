-- =====================================================================
-- TravelMex — Migración: Endurecimiento de la base de datos
-- Ejecutar DESPUÉS de migration_destinos_populares.sql
--
-- Origen: hallazgos de las pruebas de base de datos del Sprint III
-- (ver sql/tests/db_verify.py). Corrige tres problemas:
--
-- 1. El trigger que recalcula rating_avg corría con los permisos de
--    quien publica la reseña. Como "destinations" solo tiene política
--    de lectura, el UPDATE interno del trigger no afectaba ninguna
--    fila y el promedio nunca cambiaba. Ahora el trigger corre como
--    SECURITY DEFINER.
-- 2. No existía contador de reseñas (el prototipo muestra "2,847
--    reseñas"). Se agrega destinations.review_count, que mantiene el
--    mismo trigger, y se rellena con las reseñas ya existentes.
-- 3. La política de alta de destinos solo exigía tener sesión: un
--    usuario podía insertar un destino destacado, con etiqueta, con un
--    promedio inventado o a nombre de otra persona. Ahora debe ser
--    suyo (created_by = auth.uid()) y llegar sin destacar, sin etiqueta
--    y sin calificaciones.
-- 4. schema_limpio.sql dejó 5 destinos de ejemplo que las migraciones
--    nunca retiraron: "Teatro Degollado" y "Mercado San Juan de Dios"
--    aparecían duplicados junto a los reales, y "Lago de Chapala" queda
--    fuera del área metropolitana. También quedaban categorías viejas.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1 y 2. Contador de reseñas + trigger con permisos propios
-- ---------------------------------------------------------------------
ALTER TABLE destinations ADD COLUMN IF NOT EXISTS review_count INTEGER NOT NULL DEFAULT 0;

CREATE OR REPLACE FUNCTION refresh_rating_avg()
RETURNS TRIGGER AS $$
DECLARE
    target_id UUID := COALESCE(NEW.destination_id, OLD.destination_id);
BEGIN
    UPDATE destinations
    SET rating_avg = (
            SELECT COALESCE(AVG(rating)::DECIMAL(3,2), 0.0)
            FROM reviews
            WHERE destination_id = target_id
        ),
        review_count = (
            SELECT COUNT(*)
            FROM reviews
            WHERE destination_id = target_id
        )
    WHERE id = target_id;
    RETURN COALESCE(NEW, OLD);
END;
$$ LANGUAGE plpgsql SECURITY DEFINER SET search_path = public;

-- Rellena el contador y el promedio con las reseñas que ya existían.
UPDATE destinations d
SET review_count = COALESCE((SELECT COUNT(*) FROM reviews r WHERE r.destination_id = d.id), 0),
    rating_avg   = COALESCE((SELECT AVG(r.rating)::DECIMAL(3,2) FROM reviews r WHERE r.destination_id = d.id), 0.0);

-- ---------------------------------------------------------------------
-- 3. Política de alta de destinos más estricta
-- ---------------------------------------------------------------------
DROP POLICY IF EXISTS "Authenticated users can add destinations" ON destinations;
CREATE POLICY "Authenticated users can add destinations" ON destinations
    FOR INSERT TO authenticated
    WITH CHECK (
        created_by = auth.uid()
        AND is_featured = false
        AND tag IS NULL
        AND rating_avg = 0
        AND review_count = 0
    );

-- Los destinos no se editan ni se borran desde la app a propósito:
-- cualquier política de UPDATE dejaría que el dueño reescriba rating_avg
-- o review_count. Las correcciones las hace el equipo desde el
-- Table Editor de Supabase.

-- ---------------------------------------------------------------------
-- 4. Limpieza de los datos de ejemplo heredados de schema_limpio.sql
--    ⚠️ Borra esos 5 destinos; por ON DELETE CASCADE también se van las
--    reseñas, favoritos y visitas que alguien haya registrado sobre
--    ellos durante las pruebas.
-- ---------------------------------------------------------------------
DELETE FROM destinations WHERE id IN (
    'a1111111-1111-1111-1111-111111111111',  -- Lago de Chapala (fuera del área metropolitana)
    'a2222222-2222-2222-2222-222222222222',  -- Bosque de la Primavera
    'a3333333-3333-3333-3333-333333333333',  -- Teatro Degollado (duplicado del real)
    'a4444444-4444-4444-4444-444444444444',  -- Mercado San Juan de Dios (duplicado del real)
    'a5555555-5555-5555-5555-555555555555'   -- Parque Agua Azul
);

-- Categorías viejas que ya nadie usa (solo se conservan las 10 vigentes).
-- Se revisa que no tengan destinos: category_id tiene ON DELETE CASCADE.
DELETE FROM categories c
WHERE c.id NOT IN (3, 4, 10, 12, 13, 15, 16, 17, 18, 19)
  AND NOT EXISTS (SELECT 1 FROM destinations d WHERE d.category_id = c.id);
