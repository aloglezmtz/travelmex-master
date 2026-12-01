-- =====================================================================
-- TravelMex — Migración: Destinos Populares para Categorías Nuevas
-- Ejecutar DESPUÉS de migration_taxonomia_categorias.sql
--
-- Investigados en internet (agosto 2026): lugares reales, con
-- reconocimiento verificable (rankings internacionales, prensa
-- especializada), para llenar las categorías que quedaron vacías tras
-- la nueva taxonomía. Coordenadas de Apple Maps / Wikipedia donde fue
-- posible — marcadas como "aprox." cuando no encontré la exacta.
-- =====================================================================

INSERT INTO destinations
    (id, name, description, location, price_per_night, image_url, category_id, latitude, longitude, is_featured, tag)
VALUES
(
    -- Fuente: Wikipedia. Sede de Chivas, capacidad 49,813 — también ha
    -- recibido a Paul McCartney, The Weeknd, Bruno Mars, Guns N' Roses.
    'b1000000-0000-0000-0000-00000000000b',
    'Estadio Akron',
    'Casa del Club Deportivo Guadalajara (Chivas) y uno de los recintos más modernos de América Latina, con más de 120,000 m² de áreas verdes. Además de fútbol, ha recibido conciertos de Paul McCartney, The Weeknd, Bruno Mars y Guns N'' Roses.',
    'Zapopan, Jalisco',
    0.00,
    'https://images.unsplash.com/photo-1522778119026-d647f0596c20?w=800',
    10, -- Ocio
    20.68167, -103.46278,
    true,
    'ESTADIO ICÓNICO'
),
(
    -- Fuente: Wikipedia + Michelin Guide 2026. Restaurante de culto,
    -- premiado por San Pellegrino Young Chef Award.
    'b1000000-0000-0000-0000-00000000000c',
    'Xokol',
    'Restaurante con Estrella Michelin que rescata maíces criollos mexicanos: por la mañana tortillería, por la noche una experiencia gastronómica de culto poco conocida por el turismo masivo. Cupo reducido, reservación muy recomendada.',
    'Santa Teresita, Guadalajara',
    450.00,
    'https://images.unsplash.com/photo-1414235077428-338989a2e8c0?w=800',
    3, -- Gastronomía
    20.682944, -103.365194,
    true,
    'ESTRELLA MICHELIN'
),
(
    -- Fuente: Apple Maps (coordenadas exactas) + The World's 50 Best
    -- Discovery. Speakeasy de tequila/mezcal reconocido internacionalmente.
    'b1000000-0000-0000-0000-00000000000d',
    'El Gallo Altanero',
    'Speakeasy íntimo sobre una cafetería en una casa antigua de Colonia Americana, reconocido entre los mejores bares de América del Norte. Se especializa en tequila y mezcal de productores independientes, muchos poco conocidos fuera de Jalisco.',
    'Colonia Americana, Guadalajara',
    0.00,
    'https://images.unsplash.com/photo-1470337458703-46ad1756a187?w=800',
    17, -- Underground
    20.6740679, -103.3707362,
    false,
    NULL
),
(
    -- Fuente: The World's 100 Best Coffee Shops 2026 (posición #96) —
    -- Grupo Milenio. Coordenadas aproximadas (Colonia Americana; no
    -- encontré la exacta de esta sucursal, verifícala antes de usarla
    -- para navegación turn-by-turn).
    'b1000000-0000-0000-0000-00000000000e',
    'El Terrible Juan Café',
    'La única cafetería tapatía en el ranking mundial "The World''s 100 Best Coffee Shops" (2026). Café tostado en casa, métodos manuales (Chemex, V60, Aeropress) y un rol de canela ya famoso en la ciudad.',
    'Colonia Americana, Guadalajara',
    0.00,
    'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?w=800',
    16, -- Cafés
    20.6825, -103.3650,
    true,
    'TOP 100 MUNDIAL'
),
(
    -- Fuente: Wikipedia (Puerta de Hierro, Zapopan) + Mapcarta. Mall
    -- de lujo más conocido del área metropolitana.
    'b1000000-0000-0000-0000-00000000000f',
    'Andares',
    'El centro comercial de lujo más conocido del área metropolitana de Guadalajara, ancla del desarrollo Puerta de Hierro en Zapopan. Marcas internacionales, restaurantes y una de las torres más altas de la ciudad justo al lado.',
    'Puerta de Hierro, Zapopan',
    0.00,
    'https://images.unsplash.com/photo-1519567241046-7f570eee3ce6?w=800',
    19, -- Plazas y lugares de compras
    20.7088, -103.4119,
    false,
    NULL
)
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    description = EXCLUDED.description,
    location = EXCLUDED.location,
    price_per_night = EXCLUDED.price_per_night,
    image_url = EXCLUDED.image_url,
    category_id = EXCLUDED.category_id,
    latitude = EXCLUDED.latitude,
    longitude = EXCLUDED.longitude,
    is_featured = EXCLUDED.is_featured,
    tag = EXCLUDED.tag;

-- =====================================================================
-- Categorías que TODAVÍA quedan sin ningún destino tras esta migración:
-- "Comida" (casual/callejera — birria, tacos) y "Antros y bares"
-- (discoteca/antro clásico, distinto al speakeasy de El Gallo). No
-- agregué nada ahí para no inventar coordenadas sin verificar — dime
-- si quieres que investigue una segunda tanda específica para esas
-- dos categorías.
-- =====================================================================
