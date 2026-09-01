-- =====================================================================
-- TravelMex — Migración: Favoritos + Fotos en Reseñas
-- Ejecutar en el SQL Editor de Supabase (proyecto TravelMex, schema public)
-- Seguro de re-ejecutar: usa IF NOT EXISTS / ON CONFLICT donde aplica.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. TABLA: favorites
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS favorites (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES profiles(id) ON DELETE CASCADE,
    destination_id UUID NOT NULL REFERENCES destinations(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    UNIQUE (user_id, destination_id)
);

CREATE INDEX IF NOT EXISTS idx_favorites_user ON favorites(user_id);
CREATE INDEX IF NOT EXISTS idx_favorites_destination ON favorites(destination_id);

ALTER TABLE favorites ENABLE ROW LEVEL SECURITY;

-- Cada usuario solo ve, crea y borra SUS propios favoritos.
DROP POLICY IF EXISTS "Users can view own favorites" ON favorites;
CREATE POLICY "Users can view own favorites" ON favorites
    FOR SELECT USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can add own favorites" ON favorites;
CREATE POLICY "Users can add own favorites" ON favorites
    FOR INSERT WITH CHECK (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can remove own favorites" ON favorites;
CREATE POLICY "Users can remove own favorites" ON favorites
    FOR DELETE USING (auth.uid() = user_id);

-- ---------------------------------------------------------------------
-- 2. COLUMNA: reviews.image_url (foto opcional en la reseña)
-- ---------------------------------------------------------------------
ALTER TABLE reviews ADD COLUMN IF NOT EXISTS image_url TEXT;

-- ---------------------------------------------------------------------
-- 3. STORAGE BUCKET: reviews (fotos públicas de reseñas)
-- ---------------------------------------------------------------------
INSERT INTO storage.buckets (id, name, public)
VALUES ('reviews', 'reviews', true)
ON CONFLICT (id) DO NOTHING;

-- Cualquiera puede VER las fotos (bucket público, para mostrarlas en la app).
DROP POLICY IF EXISTS "Public read review photos" ON storage.objects;
CREATE POLICY "Public read review photos" ON storage.objects
    FOR SELECT USING (bucket_id = 'reviews');

-- Solo usuarios autenticados pueden SUBIR, y solo dentro de su propia carpeta
-- (la app sube a: reviews/{user_id}/archivo.jpg)
DROP POLICY IF EXISTS "Users can upload own review photos" ON storage.objects;
CREATE POLICY "Users can upload own review photos" ON storage.objects
    FOR INSERT WITH CHECK (
        bucket_id = 'reviews'
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- Solo el dueño puede borrar sus propias fotos.
DROP POLICY IF EXISTS "Users can delete own review photos" ON storage.objects;
CREATE POLICY "Users can delete own review photos" ON storage.objects
    FOR DELETE USING (
        bucket_id = 'reviews'
        AND auth.uid()::text = (storage.foldername(name))[1]
    );

-- =====================================================================
-- Fin de la migración.
-- Verifica en el Dashboard: Table Editor → favorites / reviews (con image_url)
-- y Storage → bucket "reviews" debe aparecer como público.
-- =====================================================================
