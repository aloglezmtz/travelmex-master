-- =====================================================================
-- TravelMex — Migración: perfil automático al registrarse
-- Ejecutar en Supabase → SQL Editor, DESPUÉS de migration_endurecimiento.sql
-- Es seguro volver a ejecutarla.
--
-- Problema que corrige:
-- La app creaba la fila de "profiles" desde Flutter, pero si el correo
-- requiere confirmación (Supabase → Authentication → "Confirm email"),
-- el registro no tiene sesión todavía y la base de datos rechaza ese
-- insert (RLS). Resultado: el usuario existe en auth.users pero NO en
-- profiles. Después:
--   * reseñas y favoritos fallan (reviews.user_id y favorites.user_id
--     tienen llave foránea hacia profiles),
--   * la app "parece" funcionar porque guarda un perfil falso en memoria.
-- Solución: un trigger en auth.users que crea profiles y profiles_private.
-- =====================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
    INSERT INTO public.profiles (id, name)
    VALUES (
        NEW.id,
        COALESCE(
            NULLIF(NEW.raw_user_meta_data ->> 'name', ''),
            NULLIF(NEW.raw_user_meta_data ->> 'full_name', ''),
            split_part(COALESCE(NEW.email, ''), '@', 1)
        )
    )
    ON CONFLICT (id) DO NOTHING;

    INSERT INTO public.profiles_private (id, email)
    VALUES (NEW.id, COALESCE(NEW.email, ''))
    ON CONFLICT (id) DO NOTHING;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Rellena a los usuarios que ya existían sin perfil (orden importante:
-- profiles primero, porque profiles_private apunta a profiles).
INSERT INTO public.profiles (id, name)
SELECT u.id, split_part(COALESCE(u.email, ''), '@', 1)
FROM auth.users u
WHERE NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = u.id)
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.profiles_private (id, email)
SELECT u.id, COALESCE(u.email, '')
FROM auth.users u
WHERE NOT EXISTS (SELECT 1 FROM public.profiles_private p WHERE p.id = u.id)
ON CONFLICT (id) DO NOTHING;

-- Verificación (debe dar 0 en ambas):
--   select count(*) from auth.users u where not exists (select 1 from profiles p where p.id = u.id);
--   select count(*) from auth.users u where not exists (select 1 from profiles_private p where p.id = u.id);
