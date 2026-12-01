-- =====================================================================
-- TravelMex — Migración: usuario administrador
-- Ejecutar DESPUÉS de migration_perfil_automatico.sql. Se puede repetir.
--
-- Qué hace:
--  * Crea la tabla admin_users (lista de administradores). Nadie puede
--    escribir en ella desde la app: solo tú desde el panel de Supabase.
--  * Crea la función is_admin().
--  * Da a los administradores permiso para crear, editar y borrar
--    destinos y categorías, y para borrar reseñas (moderación).
-- Los usuarios normales NO cambian: siguen con sus políticas actuales.
-- =====================================================================

CREATE TABLE IF NOT EXISTS admin_users (
    user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

ALTER TABLE admin_users ENABLE ROW LEVEL SECURITY;

-- Cada quien solo puede ver si ÉL es admin (la app podrá preguntarlo).
-- No hay políticas de INSERT/UPDATE/DELETE: solo el panel de Supabase.
DROP POLICY IF EXISTS "Users can see own admin row" ON admin_users;
CREATE POLICY "Users can see own admin row" ON admin_users
    FOR SELECT TO authenticated USING (user_id = auth.uid());

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS BOOLEAN
LANGUAGE sql
SECURITY DEFINER
STABLE
SET search_path = public
AS $$
    SELECT EXISTS (SELECT 1 FROM public.admin_users WHERE user_id = auth.uid());
$$;

GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated;

-- Destinos: el admin puede todo (se suma a la política de usuarios).
DROP POLICY IF EXISTS "Admins manage destinations" ON destinations;
CREATE POLICY "Admins manage destinations" ON destinations
    FOR ALL TO authenticated
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- Categorías: el admin puede todo.
DROP POLICY IF EXISTS "Admins manage categories" ON categories;
CREATE POLICY "Admins manage categories" ON categories
    FOR ALL TO authenticated
    USING (public.is_admin())
    WITH CHECK (public.is_admin());

-- Reseñas: el admin puede borrar cualquiera (moderación).
DROP POLICY IF EXISTS "Admins can delete any review" ON reviews;
CREATE POLICY "Admins can delete any review" ON reviews
    FOR DELETE TO authenticated USING (public.is_admin());

-- ---------------------------------------------------------------------
-- CONVERTIR A ALGUIEN EN ADMIN (cambia el correo y ejecuta esta parte):
-- Primero crea el usuario en Authentication → Users → Add user.
-- ---------------------------------------------------------------------
-- INSERT INTO admin_users (user_id)
-- SELECT id FROM auth.users WHERE email = 'TU_CORREO_ADMIN@ejemplo.com'
-- ON CONFLICT DO NOTHING;
--
-- Verificar:  select u.email from admin_users a join auth.users u on u.id = a.user_id;
