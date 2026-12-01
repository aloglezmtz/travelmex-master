-- =====================================================================
-- TravelMex — Migración: más destinos reales de Guadalajara
-- Ejecutar DESPUÉS de migration_destinos_populares.sql. Se puede repetir.
--
-- Datos verificados en internet (nov 2026). Las categorías (Cafés,
-- Underground, Antros y bares, Plazas y lugares de compras, Comida,
-- Gastronomía…) ya vienen de migration_taxonomia_categorias.sql.
-- price_per_night solo decide la etiqueta: 0 = "Gratis", >0 = "de paga".
-- Las fotos son temporales (reutilizan fotos ya usadas en tu base).
-- =====================================================================

-- ---- Con coordenadas verificadas (Wikipedia) -------------------------
INSERT INTO destinations
    (id, name, description, location, price_per_night, image_url, category_id, latitude, longitude, is_featured, tag)
VALUES
(
    'b1000000-0000-0000-0000-000000000010',
    'Plaza del Sol',
    'El primer centro comercial de Guadalajara, abierto desde 1969 en el cruce de Av. López Mateos y Av. Mariano Otero. Sigue siendo uno de los más visitados de la ciudad, con tiendas, restaurantes y cines. Av. López Mateos Sur 2375.',
    'Ciudad del Sol, Zapopan',
    0.00,
    'https://images.unsplash.com/photo-1519567241046-7f570eee3ce6?w=800',
    19,
    20.6516222, -103.4002472,
    false,
    'PRIMER CENTRO COMERCIAL'
)
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name, description = EXCLUDED.description,
    location = EXCLUDED.location, price_per_night = EXCLUDED.price_per_night,
    image_url = EXCLUDED.image_url, category_id = EXCLUDED.category_id,
    latitude = EXCLUDED.latitude, longitude = EXCLUDED.longitude,
    is_featured = EXCLUDED.is_featured, tag = EXCLUDED.tag;

-- ---- PENDIENTES DE COORDENADAS ---------------------------------------
-- Lugares reales con dirección verificada, pero NO encontré sus
-- coordenadas exactas y no quise inventarlas (el botón "Cómo llegar" y
-- el mapa usan esos números). Para completarlos:
--   1. En Google Maps busca el lugar, mantén pulsado el pin (o clic
--      derecho en la PC) y toca los números que aparecen (lat, lng).
--   2. Cambia cada  NULL::numeric, NULL::numeric  por  lat, lng.
--   3. Ejecuta este bloque. Mientras sigan en NULL no inserta nada.
INSERT INTO destinations
    (id, name, description, location, price_per_night, image_url, category_id, latitude, longitude, is_featured, tag)
SELECT v.id, v.name, v.description, v.location, v.price_per_night, v.image_url,
       v.category_id, v.latitude, v.longitude, v.is_featured, v.tag
FROM (VALUES
(
    'b1000000-0000-0000-0000-000000000011'::uuid,
    'Alcalde'::text,
    'Restaurante de cocina mexicana contemporánea con Estrella Michelin 2026 y presencia en los 50 Mejores Restaurantes de Latinoamérica (puesto 15 en 2025).'::text,
    'Av. México 2985, Guadalajara'::text,
    1.00::numeric,
    'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=800'::text,
    3,
    NULL::numeric, NULL::numeric,   -- ← pon lat, lng
    false,
    'ESTRELLA MICHELIN'::text
),
(
    'b1000000-0000-0000-0000-000000000012'::uuid,
    'Birriería Las 9 Esquinas',
    'Birriería tradicional en el barrio de Las Nueve Esquinas, reconocida en la Guía Michelin México 2026. Birria de chivo cocinada a fuego lento, servida en su caldo.',
    'Calle Colón 384, Zona Centro, Guadalajara',
    1.00,
    'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=800',
    12,
    NULL, NULL,                     -- ← pon lat, lng
    false,
    'GUÍA MICHELIN'
),
(
    'b1000000-0000-0000-0000-000000000013'::uuid,
    'Tikuun Comedor Local',
    'Comedor de cocina local en la zona de Colonia Americana, incluido entre los restaurantes recomendados de la Guía Michelin México 2026.',
    'Robles Gil 50, Guadalajara',
    1.00,
    'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=800',
    3,
    NULL, NULL,                     -- ← pon lat, lng
    false,
    'GUÍA MICHELIN'
),
(
    'b1000000-0000-0000-0000-000000000014'::uuid,
    'Galerías Guadalajara',
    'Centro comercial en la esquina de Av. Rafael Sanzio y Av. Vallarta, en Zapopan: tiendas, restaurantes y entretenimiento.',
    'Av. Rafael Sanzio 150 esq. Av. Vallarta, Zapopan',
    0.00,
    'https://images.unsplash.com/photo-1519567241046-7f570eee3ce6?w=800',
    19,
    NULL, NULL,                     -- ← pon lat, lng
    false,
    NULL
)
) AS v(id, name, description, location, price_per_night, image_url, category_id, latitude, longitude, is_featured, tag)
WHERE v.latitude IS NOT NULL AND v.longitude IS NOT NULL
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name, description = EXCLUDED.description,
    location = EXCLUDED.location, price_per_night = EXCLUDED.price_per_night,
    image_url = EXCLUDED.image_url, category_id = EXCLUDED.category_id,
    latitude = EXCLUDED.latitude, longitude = EXCLUDED.longitude,
    is_featured = EXCLUDED.is_featured, tag = EXCLUDED.tag;
