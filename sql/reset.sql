-- TravelMex Database Reset
-- Usa este script si quieres borrar TODOS los datos y empezar de cero.
-- ⚠️ ADVERTENCIA: esto borra TODA la información — usuarios, reseñas,
-- favoritos, fotos subidas. No se puede deshacer.

-- Borra en el orden correcto por las llaves foráneas
DELETE FROM favorites;
DELETE FROM reviews;
DELETE FROM destinations;
DELETE FROM profiles_private;
DELETE FROM profiles;
DELETE FROM categories;

-- Nota: esto NO borra los archivos ya subidos al bucket "reviews" de
-- Storage. Bórralos manualmente desde el Dashboard → Storage → reviews
-- si también quieres limpiar las fotos.

-- Después de correr esto, vuelve a poblar la base ejecutando en orden:
--   1. sql/migration_destinos_reales.sql  (categorías + destinos reales)
--   2. sql/migration_tags.sql             (etiquetas editoriales)
