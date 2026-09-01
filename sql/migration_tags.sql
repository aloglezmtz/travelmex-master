-- =====================================================================
-- TravelMex — Migración: Etiquetas Editoriales
-- Ejecutar DESPUÉS de migration_destinos_reales.sql
--
-- Agrega la columna "tag" (ej. "PATRIMONIO UNESCO", "PUEBLO MÁGICO")
-- que el prototipo appPresentacion.html muestra sobre las tarjetas de
-- lugares destacados.
-- =====================================================================

ALTER TABLE destinations ADD COLUMN IF NOT EXISTS tag TEXT;

UPDATE destinations SET tag = 'PATRIMONIO UNESCO'
    WHERE id = 'b1000000-0000-0000-0000-000000000001'; -- Catedral

UPDATE destinations SET tag = 'EL MÁS GRANDE'
    WHERE id = 'b1000000-0000-0000-0000-000000000002'; -- Mercado San Juan de Dios

UPDATE destinations SET tag = 'PUEBLO MÁGICO'
    WHERE id = 'b1000000-0000-0000-0000-000000000003'; -- Tlaquepaque
