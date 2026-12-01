-- =====================================================================
-- TravelMex — Migración: Más Destinos Céntricos
-- Ejecutar DESPUÉS de migration_visitas.sql
--
-- 4 lugares reales y muy conocidos del centro de Guadalajara/Zapopan,
-- con coordenadas verificadas en Wikipedia/Wikidata.
-- =====================================================================

INSERT INTO destinations
    (id, name, description, location, price_per_night, image_url, category_id, latitude, longitude, is_featured, tag)
VALUES
(
    'b1000000-0000-0000-0000-000000000007',
    'Templo Expiatorio',
    'Joya del estilo neogótico en México, con un reloj astronómico traído de Alemania cuyo carillón de 25 campanas toca piezas como "Las Mañanitas" cada hora. Sus vitrales y puertas de madera tallada lo convierten en uno de los templos más fotografiados de Guadalajara.',
    'Colonia Americana, Guadalajara',
    0.00,
    'https://images.unsplash.com/photo-1548574505-5e239809ee19?w=800',
    1,
    20.6736, -103.3589,
    false,
    NULL
),
(
    'b1000000-0000-0000-0000-000000000008',
    'Instituto Cultural Cabañas',
    'Antiguo hospicio de 1810, hoy museo y Patrimonio de la Humanidad. Alberga 57 murales al fresco de José Clemente Orozco, incluyendo "El Hombre de Fuego" en la cúpula de la capilla mayor — considerada su obra maestra.',
    'Plaza Tapatía, Centro, Guadalajara',
    70.00,
    'https://images.unsplash.com/photo-1580136579312-94651dfd596d?w=800',
    4,
    20.6769, -103.3373,
    true,
    'PATRIMONIO UNESCO'
),
(
    'b1000000-0000-0000-0000-000000000009',
    'Palacio de Gobierno de Jalisco',
    'Sede del Poder Ejecutivo estatal desde el siglo XIX, con murales de José Clemente Orozco en su escalinata principal, incluyendo un retrato de Miguel Hidalgo. Entrada libre para visitar los murales y patios históricos.',
    'Centro Histórico, Guadalajara',
    0.00,
    'https://images.unsplash.com/photo-1541417904950-b855846fe074?w=800',
    1,
    20.6762, -103.3464,
    false,
    NULL
),
(
    'b1000000-0000-0000-0000-00000000000a',
    'Basílica de Zapopan',
    'Santuario franciscano del siglo XVII que resguarda a la Virgen de Zapopan, patrona del estado de Jalisco. Cada 12 de octubre es el punto de llegada de la Romería, una de las procesiones más multitudinarias de México.',
    'Zapopan, Jalisco',
    0.00,
    'https://images.unsplash.com/photo-1548625149-fc4a29cf7092?w=800',
    1,
    20.7213, -103.3923,
    false,
    NULL
)
ON CONFLICT (id) DO UPDATE SET
    name = EXCLUDED.name,
    description = EXCLUDED.description,
    location = EXCLUDED.location,
    image_url = EXCLUDED.image_url,
    category_id = EXCLUDED.category_id,
    latitude = EXCLUDED.latitude,
    longitude = EXCLUDED.longitude,
    is_featured = EXCLUDED.is_featured,
    tag = EXCLUDED.tag;
