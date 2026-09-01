-- =====================================================================
-- TravelMex — Migración: Destinos Reales de Guadalajara
-- Ejecutar en el SQL Editor de Supabase, DESPUÉS de
-- migration_favoritos_fotos.sql y migration_privacidad.sql
--
-- Reemplaza las categorías/destinos de ejemplo (genéricos, algunos con
-- coordenadas erróneas — "Lago de Chapala" con el mismo pin que "Centro
-- Histórico", fotos de stock sin relación al lugar) por los lugares
-- reales que aparecen en el prototipo appPresentacion.html, con
-- coordenadas GPS verificadas.
-- =====================================================================

-- ---------------------------------------------------------------------
-- 1. Categorías — mismo set y mismos iconos que el prototipo HTML
--    (Todos / Naturaleza / Gastronomía / Cultura / Artesanía + Historia)
-- ---------------------------------------------------------------------
INSERT INTO categories (id, name, icon_name) VALUES
(1, 'Historia', 'account_balance'),
(2, 'Naturaleza', 'park'),
(3, 'Gastronomía', 'restaurant'),
(4, 'Cultura', 'theater_comedy'),
(5, 'Artesanía', 'palette')
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    icon_name = EXCLUDED.icon_name;

-- Categorías viejas (Playas/Montañas/Ruinas/Cenotes/Comida/Ciudades) que
-- ya no aplican a un catálogo enfocado en Guadalajara: las eliminamos
-- SOLO si ningún destino las sigue usando (evita romper FKs por accidente).
DELETE FROM categories
WHERE id NOT IN (1,2,3,4,5)
  AND id NOT IN (SELECT DISTINCT category_id FROM destinations);

-- ---------------------------------------------------------------------
-- 2. Destinos reales — coordenadas verificadas (fuentes públicas:
--    Wikipedia, guías de turismo, Google Maps). is_featured = true para
--    los 3 que el prototipo marca como "Lugares Destacados".
-- ---------------------------------------------------------------------
INSERT INTO destinations
    (id, name, description, location, price_per_night, image_url, category_id, latitude, longitude, is_featured)
VALUES
(
    'b1000000-0000-0000-0000-000000000001',
    'Catedral de Guadalajara',
    'Joya arquitectónica del centro histórico declarada Patrimonio de la Humanidad. Su imponente fachada domina la Plaza de Armas y su interior alberga valiosas obras de arte y reliquias históricas del México colonial.',
    'Centro Histórico, Guadalajara',
    0.00,
    'https://images.unsplash.com/photo-1587974928442-77dc3e0dba72?w=800',
    1,
    20.6771, -103.34697,
    true
),
(
    'b1000000-0000-0000-0000-000000000002',
    'Mercado San Juan de Dios',
    'También conocido como Mercado Libertad, es el mercado techado más grande de Latinoamérica: un laberinto de sabores, artesanías y vida tapatía. Ideal para probar tacos de birria y tortas ahogadas.',
    'Centro, Guadalajara',
    0.00,
    'https://images.unsplash.com/photo-1533900298318-6b8da08a523e?w=800',
    3,
    20.67556, -103.34000,
    true
),
(
    'b1000000-0000-0000-0000-000000000003',
    'Tlaquepaque',
    'Pueblo Mágico dentro del área metropolitana de Guadalajara, cuna de la alfarería y el arte popular mexicano. Su Jardín Hidalgo y el Andador Independencia concentran galerías, talleres de cerámica y cantinas tradicionales.',
    'San Pedro Tlaquepaque, Jalisco',
    0.00,
    'https://images.unsplash.com/photo-1518638150340-f706e86654de?w=800',
    5,
    20.63972, -103.31194,
    true
),
(
    'b1000000-0000-0000-0000-000000000004',
    'Bosque Los Colomos',
    'Parque urbano de más de 92 hectáreas con jardín japonés, viveros, senderos y un lago. El pulmón verde favorito de los tapatíos para escapar del ruido de la ciudad.',
    'Providencia, Guadalajara',
    0.00,
    'https://images.unsplash.com/photo-1441974231531-c6227db76b6e?w=800',
    2,
    20.70661, -103.39259,
    false
),
(
    'b1000000-0000-0000-0000-000000000005',
    'Teatro Degollado',
    'Teatro de ópera neoclásico inaugurado en 1866, sede de la Orquesta Filarmónica de Jalisco y del Ballet Folclórico de la Universidad de Guadalajara. Su fachada e interior son una postal obligada del Centro Histórico.',
    'Centro Histórico, Guadalajara',
    0.00,
    'https://images.unsplash.com/photo-1519677100203-a0e668c92439?w=800',
    4,
    20.676051, -103.345792,
    false
),
(
    'b1000000-0000-0000-0000-000000000006',
    'Parque Revolución',
    'Conocido popularmente como "Parque Rojo" por el color de sus bancas y andadores, diseñado por Luis Barragán e inaugurado en 1935. Un punto de descanso arbolado a pocos pasos del centro histórico.',
    'Colonia Americana, Guadalajara',
    0.00,
    'https://images.unsplash.com/photo-1500964757637-c85e8a162699?w=800',
    2,
    20.6739, -103.3547,
    false
)
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    description = EXCLUDED.description,
    location = EXCLUDED.location,
    image_url = EXCLUDED.image_url,
    category_id = EXCLUDED.category_id,
    latitude = EXCLUDED.latitude,
    longitude = EXCLUDED.longitude,
    is_featured = EXCLUDED.is_featured;

-- ---------------------------------------------------------------------
-- 3. Limpieza opcional: desactivar/eliminar los destinos de ejemplo
--    viejos que no son reales o tienen coordenadas incorrectas
--    (Lago de Chapala, Bosque de la Primavera, Andares, Barranca de
--    Huentitán, "Centro Histórico Guadalajara" genérico, etc.)
--    Comentado a propósito: bórralos manualmente en Table Editor si
--    quieres conservar tu propio criterio sobre cuáles mantener, o
--    descomenta y ejecuta este bloque para limpiar automáticamente
--    todo lo que no sea parte de este catálogo curado.
-- ---------------------------------------------------------------------
-- DELETE FROM destinations WHERE id NOT IN (
--     'b1000000-0000-0000-0000-000000000001',
--     'b1000000-0000-0000-0000-000000000002',
--     'b1000000-0000-0000-0000-000000000003',
--     'b1000000-0000-0000-0000-000000000004',
--     'b1000000-0000-0000-0000-000000000005',
--     'b1000000-0000-0000-0000-000000000006'
-- );

-- =====================================================================
-- Nota sobre "price_per_night": estos 6 destinos son gratuitos (se
-- guardó 0.00 porque la columna es NOT NULL). El modelo de "precio por
-- noche" viene de una plantilla de app de reservas de hotel y no
-- corresponde a una guía turística de sitios de acceso libre — ver
-- comentario en la respuesta sobre el siguiente bloque de trabajo
-- (quitar el modelo de reservas, agregar "Cómo llegar" con Maps).
-- =====================================================================
