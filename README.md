# TravelMex GDL

Aplicación móvil (Flutter + Supabase) para fomentar el turismo local en Guadalajara:
destinos reales con mapa, reseñas con foto, favoritos, visitas y modo offline del feed.

## Requisitos
- Flutter (canal stable) y JDK 17.
- Android SDK. **Ejecuta la app en un emulador o dispositivo Android**: el mapa de Google
  no funciona en Windows de escritorio.

## Configuración (3 archivos locales que no se suben a git)
1. `lib/core/constants/supabase_keys.dart`: copia `supabase_keys.dart.example` y pon la URL y
   la llave pública del proyecto de Supabase del equipo.
2. `secrets.properties` (junto a `pubspec.yaml`): copia `secrets.properties.example` y pon
   `MAPS_API_KEY`. Sin esta llave el mapa sale en blanco.
3. `key.properties` y un `.jks`: solo para generar el APK firmado (ver `key.properties.example`).

## Base de datos (Supabase → SQL Editor)
Si el proyecto está vacío, ejecuta `sql/schema_limpio.sql` y luego, en este orden:
`migration_favoritos_fotos`, `migration_privacidad`, `migration_destinos_reales`,
`migration_tags`, `migration_visitas`, `migration_mas_destinos`, `migration_agregar_destinos`,
`migration_taxonomia_categorias`, `migration_destinos_populares`, `migration_endurecimiento`.

Login con Google: en Supabase → Authentication → Providers activa Google y en
URL Configuration agrega `com.travelmex.gdl://login-callback` como Redirect URL.

## Comandos
```
flutter pub get
flutter analyze
flutter test
flutter run
```

## Pruebas
- `flutter test`: pruebas unitarias de la distancia (Haversine) y de los modelos.
- Base de datos: `pip install pgserver "psycopg[binary]"` y luego `python sql/tests/db_verify.py`.
  Levanta un PostgreSQL local, aplica el esquema y las migraciones en orden y ejecuta 39 pruebas
  de estructura, datos y seguridad (RLS). Guarda `results.json` y `dictionary.json` en `sql/tests/`.

## Estructura de `lib/`
`auth` · `core` (servicios, tema, utilidades) · `destination` · `favorites` · `home` · `map` ·
`profile` · `reviews` · `search` · `shared` (modelos y widgets) · `splash`

## Estado
Casos de uso, desviaciones y ruta de trabajo: ver el informe del Sprint II.
Pendientes principales: editar perfil, sincronización diferida, pruebas automatizadas.
