-- =====================================================================
-- TravelMex — Migración: Privacidad de Usuarios
-- Ejecutar en el SQL Editor de Supabase, DESPUÉS de
-- migration_favoritos_fotos.sql
--
-- Problema que corrige:
-- La política "Public read profiles" (USING (true)) permite a
-- CUALQUIERA con la anon key leer el correo y teléfono de TODOS los
-- usuarios directamente (ej: select email, phone from profiles).
-- Esto es una fuga de datos personales real.
--
-- Solución: separar "profiles" (público: nombre, foto, bio — necesario
-- para mostrar autores de reseñas) de "profiles_private" (privado:
-- correo, teléfono — solo el dueño puede leerlo).
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Arreglo de bug: la columna "location" no existía en profiles
--    (el código Dart la usa desde hace semanas — cada actualización de
--    perfil probablemente fallaba silenciosamente).
-- ---------------------------------------------------------------------
ALTER TABLE profiles ADD COLUMN IF NOT EXISTS location TEXT;

-- ---------------------------------------------------------------------
-- 2. Tabla privada: correo y teléfono, solo visibles para el dueño
-- ---------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS profiles_private (
    id UUID PRIMARY KEY REFERENCES profiles(id) ON DELETE CASCADE,
    email TEXT NOT NULL,
    phone TEXT,
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Migrar los datos existentes de profiles → profiles_private
-- (solo si esas columnas todavía existen en profiles).
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.columns
        WHERE table_name = 'profiles' AND column_name = 'email'
    ) THEN
        INSERT INTO profiles_private (id, email, phone)
        SELECT id, email, phone FROM profiles
        ON CONFLICT (id) DO NOTHING;
    END IF;
END $$;

ALTER TABLE profiles_private ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can view own private data" ON profiles_private;
CREATE POLICY "Users can view own private data" ON profiles_private
    FOR SELECT USING (auth.uid() = id);

DROP POLICY IF EXISTS "Users can insert own private data" ON profiles_private;
CREATE POLICY "Users can insert own private data" ON profiles_private
    FOR INSERT WITH CHECK (auth.uid() = id);

DROP POLICY IF EXISTS "Users can update own private data" ON profiles_private;
CREATE POLICY "Users can update own private data" ON profiles_private
    FOR UPDATE USING (auth.uid() = id);

-- ---------------------------------------------------------------------
-- 3. Quitar email/teléfono de la tabla pública "profiles"
--    (deja de existir la fuga: la política pública ya no puede exponer
--    lo que ya no está en la tabla).
-- ---------------------------------------------------------------------
ALTER TABLE profiles DROP COLUMN IF EXISTS email;
ALTER TABLE profiles DROP COLUMN IF EXISTS phone;

-- La política "Public read profiles" ahora solo expone campos seguros
-- por diseño: id, name, avatar_url, bio, location, created_at.
-- (No hace falta tocarla: ya filtra por fila con USING(true), y las
-- columnas sensibles sencillamente ya no existen en la tabla.)

-- =====================================================================
-- Verificación sugerida después de ejecutar:
--   select * from profiles limit 1;          -- ya NO debe traer email/phone
--   select * from profiles_private limit 1;  -- solo visible para el dueño
-- =====================================================================
