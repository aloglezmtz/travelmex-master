# TravelMex — Cambios aplicados (Favoritos, Fotos en reseñas, Modo offline)

Este documento resume lo que se modificó en esta sesión y los pasos que
**debes** ejecutar tú (Supabase + `flutter pub get`) para que todo funcione.

## 1. Bug corregido: navegación rota a Detalles
`home_screen.dart`, `search_screen.dart` y `map_screen.dart` navegaban a la
ruta `/details`, pero `main.dart` solo registra `/detalles`. Se corrigió en
los 3 archivos. Antes de este fix, tocar un destino desde Inicio, Búsqueda
o Mapa probablemente fallaba.

## 2. Favoritos (❤️)
**Archivos nuevos:**
- `lib/shared/models/favorite.dart`
- `lib/favoritos/favorites_provider.dart`
- `sql/migration_favoritos_fotos.sql` (incluye la tabla `favorites`)

**Archivos modificados:**
- `lib/core/services/supabase_service.dart` → `fetchFavoriteIds`,
  `fetchFavoriteDestinations`, `addFavorite`, `removeFavorite`.
- `lib/main.dart` → se registra `FavoritesProvider`, sincronizado con
  `AuthProvider` (se limpia al cerrar sesión, se carga al iniciar sesión).
- `lib/shared/widgets/travel_card.dart` → corazón en `TravelCard` y
  `TravelListCard` (aparece en Home, Búsqueda y Mapa automáticamente).
- `lib/destino/details_screen.dart` → corazón junto al rating.
- `lib/perfil/profile_screen.dart` → pestaña "Favoritos" y el contador de
  stats ahora usan datos reales en vez del `'38'` hardcodeado.

**Comportamiento:** si el usuario no tiene sesión iniciada y toca el
corazón, se le muestra un snackbar invitándolo a iniciar sesión (no rompe
la app). Los toques en el corazón se aplican de forma optimista (se ve el
cambio al instante) y se revierten si Supabase rechaza la operación.

## 3. Fotos en reseñas (📸)
**Archivos modificados:**
- `sql/migration_favoritos_fotos.sql` → agrega `reviews.image_url` y crea
  el bucket público `reviews` en Supabase Storage con políticas RLS
  (cada usuario solo sube/borra dentro de su propia carpeta
  `reviews/{user_id}/...`).
- `lib/shared/models/review.dart` → campo `imageUrl`.
- `lib/core/services/supabase_service.dart` → `uploadReviewImage` y
  `addReview` ahora aceptan una foto opcional.
- `lib/destino/details_provider.dart` → `addReview` reenvía la foto.
- `lib/destino/details_screen.dart` → el diálogo "Agregar Reseña" se
  reescribió con `image_picker` (selector de galería + preview + quitar).
  De paso se corrigió que el diálogo no reflejaba los taps en las
  estrellas (el `setState` apuntaba al widget equivocado).
- `lib/shared/widgets/review_card.dart` → muestra la foto si existe.

**Nota:** `lib/destino/add_review_screen.dart` sigue existiendo pero no
está enrutado en ningún lado (ya era código muerto antes de esta sesión).
No lo toqué; si no lo usas, considera borrarlo para no confundir al
equipo.

## 4. Modo offline (📶)
**Archivos nuevos:**
- `lib/core/services/cache_service.dart` (Hive: guarda destinos y
  categorías tras cada sincronización exitosa).

**Archivos modificados:**
- `lib/main.dart` → `Hive.initFlutter()` antes de `runApp`.
- `lib/home/home_provider.dart` → si falla `fetchDestinations`/
  `fetchCategories` (sin internet, servidor caído), sirve la última copia
  guardada en el dispositivo y expone `isOffline`.
- `lib/home/home_screen.dart` → banner "Sin conexión — mostrando destinos
  guardados" con botón "Reintentar".

**Alcance actual:** el modo offline cubre el feed principal (Home:
destinos, destacados, categorías, filtro por categoría). Reseñas, mapa en
vivo, login y favoritos siguen requiriendo internet — extenderlo a esas
pantallas sería el siguiente paso si lo necesitas.

---

## ⚠️ Pasos que TÚ debes ejecutar

### A. Aplicar la migración SQL
1. Entra a tu proyecto en https://supabase.com → **SQL Editor**.
2. Abre `sql/migration_favoritos_fotos.sql` de este repo, copia todo el
   contenido y pégalo en un "New query".
3. Ejecuta (Run / Ctrl+Enter).
4. Verifica en **Table Editor** que aparezca la tabla `favorites` y que
   `reviews` tenga la columna `image_url`.
5. Verifica en **Storage** que exista el bucket `reviews` marcado como
   público.

### B. Instalar las dependencias nuevas
```bash
flutter pub get
```
Se agregaron `image_picker`, `hive` y `hive_flutter` al `pubspec.yaml`.

### C. Compilar y probar
No pude correr `flutter analyze` ni `flutter build` en este entorno (no
tiene el SDK de Flutter instalado), así que **por favor corre localmente**:
```bash
flutter analyze
flutter run --debug
```
Antes de dar por cerrado este bloque, prueba manualmente:
- Marcar/desmarcar favoritos desde Home, Búsqueda, Mapa y Detalle.
- Ver la pestaña "Favoritos" del perfil.
- Agregar una reseña con foto y sin foto.
- Activar modo avión y volver a abrir la app (debe mostrar el banner de
  offline con los destinos ya vistos anteriormente).

D. 🔴 URGENTE — Rotar tu clave de Google Maps
Encontré esta clave **real y expuesta** en
`android/app/src/main/AndroidManifest.xml`:
```
AIzaSyCQTh4pxc6LqTidN_Mxhf60FfWNSBn-UTY
```
Cualquiera que descompile tu APK puede extraerla y usarla a tu costa.
Recomendación:
1. Ve a Google Cloud Console → APIs & Services → Credentials.
2. Regenera esta clave (o crea una nueva y borra la vieja).
3. Restríngela por **huella SHA-1 del certificado + nombre de paquete**
   (`com.travelmex.gdl` — ver bloque 2 más abajo).
4. Actualiza el manifest con la clave nueva y **no la subas a un repo
   público** sin restricciones.

---

# BLOQUE 2 — Release, Seguridad y Datos Reales

## 1. Seguridad: clave de Maps ya no vive en el código fuente
- `android/app/src/main/AndroidManifest.xml` ahora usa
  `android:value="${mapsApiKey}"` en vez del texto plano.
- `android/app/build.gradle.kts` lee `secrets.properties` (raíz del
  proyecto, **no versionado**) y lo inyecta como `manifestPlaceholders`.
- Plantilla: `secrets.properties.example` — cópialo a
  `secrets.properties` y pon ahí tu clave YA ROTADA (ver punto D
  arriba). Incluye instrucciones para obtener tu huella SHA-1.

## 2. Identidad real de la app (antes de publicar)
- `applicationId` / `namespace`: `com.example.travelmex` →
  **`com.travelmex.gdl`**.
- `MainActivity.kt` movido a `android/app/src/main/kotlin/com/travelmex/gdl/`.
- Nombre visible de la app: `android:label="TravelMex GDL"`.
- ⚠️ Este cambio debe hacerse **antes** de tu primer publish en Play
  Store — cambiarlo después crea una app nueva, no actualiza la
  existente.

## 3. Firma para release (antes solo firmaba con el debug key)
- `android/app/build.gradle.kts` ahora busca `key.properties` (raíz del
  proyecto, no versionado). Si existe, firma el release con tu keystore
  real; si no existe, sigue cayendo a la firma de debug (para no romper
  tu flujo de desarrollo diario).
- Plantilla: `key.properties.example` — incluye el comando `keytool`
  exacto para generar tu keystore de producción y las instrucciones de
  dónde guardarlo (fuera del repo, con respaldo).
- `.gitignore` actualizado: `secrets.properties`, `key.properties`,
  `*.jks`, `*.keystore` nunca se subirán por accidente.

## 4. Ícono real de la app
- Agregué `flutter_launcher_icons` al `pubspec.yaml`, configurado con
  el rojo de tu paleta (`TmColors.primary = #C62300`) como fondo
  adaptativo.
- **Pendiente de tu parte:** coloca tu logo en
  `assets/icons/app_icon.png` (1024×1024 recomendado, cuadrado) y un
  segundo archivo `assets/icons/app_icon_foreground.png` (mismo logo,
  fondo transparente, para el ícono adaptativo de Android). Luego corre:
  ```bash
  flutter pub get
  dart run flutter_launcher_icons
  ```
  Esto regenera automáticamente todos los tamaños de ícono.

## 5. Privacidad de usuarios (vulnerabilidad real corregida)
Encontré que la política `"Public read profiles"` (`USING (true)`)
permitía a **cualquiera** con la anon key leer el correo y teléfono de
**todos** los usuarios directamente, sin necesidad de hackear nada:
```sql
select email, phone from profiles; -- esto funcionaba para cualquiera
```
**Corrección** (`sql/migration_privacidad.sql`):
- Se separó la tabla en dos:
  - `profiles` → solo datos públicos (nombre, foto, bio, ubicación) —
    necesarios para mostrar quién escribió cada reseña. Sigue siendo
    de lectura pública, a propósito (como en Yelp o Google Maps, el
    nombre del reseñador es público).
  - `profiles_private` (nueva) → correo y teléfono, con RLS que solo
    permite al dueño leer su propia fila.
- De paso corregí un bug: la columna `location` que usa el código Dart
  desde hace semanas **no existía** en la tabla `profiles` — cada
  actualización de perfil probablemente fallaba silenciosamente.
- `SupabaseService.fetchProfileByUserId` y `.upsertProfile` ya están
  actualizados para leer/escribir en ambas tablas de forma transparente
  (no cambia nada para ti como usuario de la app).

## 6. Destinos reales de Guadalajara (`sql/migration_destinos_reales.sql`)
Reemplacé los destinos de ejemplo (algunos con coordenadas erróneas —
"Lago de Chapala" compartía coordenadas con "Centro Histórico") por los
6 lugares reales que aparecen en tu prototipo `appPresentacion.html`,
con **coordenadas GPS verificadas** en fuentes públicas:

| Lugar | Coordenadas | Categoría |
|---|---|---|
| Catedral de Guadalajara | 20.6771, -103.34697 | Historia |
| Mercado San Juan de Dios | 20.67556, -103.34000 | Gastronomía |
| Tlaquepaque (Jardín Hidalgo) | 20.63972, -103.31194 | Artesanía |
| Bosque Los Colomos | 20.70661, -103.39259 | Naturaleza |
| Teatro Degollado | 20.676051, -103.345792 | Cultura |
| Parque Revolución | 20.6739, -103.3547 (aprox.) | Naturaleza |

También actualicé las categorías para que coincidan exactamente con tu
prototipo: **Historia, Naturaleza, Gastronomía, Cultura, Artesanía**
(antes: Playas, Montañas, Ruinas, Cenotes, Comida, Ciudades — no
aplicaban a un catálogo enfocado en Guadalajara).

**Nota sobre las fotos:** usé imágenes temáticas de Unsplash (no
necesariamente la foto exacta del lugar). Para producción real,
recomiendo reemplazarlas con fotos propias subidas a Supabase Storage,
o integrar la Google Places Photos API para traer fotos reales del
lugar automáticamente.

## 7. Botón "Cómo llegar" reemplaza el modelo de reservas
Detecté que tu prototipo HTML **no es una app de reservas de hotel**
(nada de "$X por noche" / "Reservar Ahora") sino una **guía turística**
con distancia, reseñas y direcciones. El código Flutter sí tenía ese
modelo de reservas (heredado de una plantilla base). Cambié lo más
visible:
- El botón "Reservar Ahora" → **"Cómo llegar"**, que abre Google Maps
  (app o navegador) con direcciones reales hacia las coordenadas del
  destino, usando el paquete `url_launcher`.
- El badge de precio en las tarjetas y en el detalle ahora muestra
  **"Gratis"** cuando `price_per_night == 0` (los 6 destinos reales
  son de acceso libre) en vez de "$0 por noche".

## ⚠️ Lo que NO alcancé a cerrar en este bloque (para la siguiente sesión)
El prototipo HTML tiene diferencias de fondo con la app actual que
tocan varias pantallas a la vez, y preferí no improvisarlas a medias:
1. **Barra de navegación inferior**: el HTML usa *Inicio / Mapa /
   Reseñas / Perfil* (4 pestañas, con "Reseñas" como pestaña principal
   en vez de "Buscar"). La app actual tiene *Inicio / Buscar / Mapa /
   Perfil*.
2. **Pestaña "Reseñas" como feed global**: en el HTML es una pantalla
   dedicada que muestra reseñas de TODOS los destinos con filtros
   (Todas / 5★ / 4+★ / Con foto / Recientes) — hoy las reseñas solo
   viven dentro del detalle de cada destino.
3. **"Cerca de ti" con distancia real**: el HTML ordena y muestra "3.7
   km" usando la ubicación GPS del usuario — hoy el Home no calcula
   distancias.
4. **Tags tipo "PATRIMONIO UNESCO" / "PUEBLO MÁGICO" / "EL MÁS GRANDE"**
   sobre las tarjetas destacadas — es contenido editorial nuevo, no un
   campo que exista hoy en la base de datos.

Dime si quieres que ataquemos esto como el siguiente bloque — es
trabajo real de UI + posiblemente un campo nuevo en `destinations`
(`tag TEXT`) y un cálculo de distancia con el paquete `location` que ya
tienes instalado.

---

# BLOQUE 3 — Rediseño para igualar appPresentacion.html + Datos suficientes

## 1. Base de datos: ¿ya alcanza para consultas con información real?
Sí. El esquema quedó con estas tablas, todas con RLS activo:

| Tabla | Para qué |
|---|---|
| `profiles` | Datos públicos del perfil (nombre, foto, bio, ubicación) |
| `profiles_private` | Correo/teléfono — solo el dueño puede leerlos |
| `categories` | Historia, Naturaleza, Gastronomía, Cultura, Artesanía |
| `destinations` | Lugares reales con coordenadas, categoría, `tag` editorial |
| `reviews` | Reseñas con foto opcional, join automático a autor y destino |
| `favorites` | Relación usuario↔destino |

Con esto se pueden hacer todas las consultas del prototipo: feed de
inicio, destacados, cercanía por GPS, feed global de reseñas con
filtros, perfil con sus 3 pestañas, favoritos. Si más adelante quieres
un panel de administración para dar de alta destinos sin tocar SQL a
mano, esa sería la única pieza de backend que falta (lo dejamos como
bloque futuro, según elegiste al inicio de la sesión anterior).

## 2. `sql/migration_tags.sql` (nuevo)
Agrega la columna `destinations.tag` y les pone a los 3 destacados las
etiquetas exactas del prototipo: "PATRIMONIO UNESCO" (Catedral),
"EL MÁS GRANDE" (Mercado San Juan de Dios), "PUEBLO MÁGICO"
(Tlaquepaque).

## 3. Home ahora se ve como el prototipo
- Saludo dinámico "Hola, buenas tardes [Nombre] 👋" con avatar circular
  (iniciales o foto real), igual que el HTML.
- Barra de búsqueda visible arriba del feed (antes vivía en una pestaña
  aparte) — al tocarla abre la pantalla de Búsqueda completa, que sigue
  intacta con toda su lógica.
- Tarjetas destacadas ahora muestran el `tag` editorial en una etiqueta
  sobre la imagen.
- **"Cerca de ti" es real**: usa la ubicación GPS del dispositivo
  (`lib/core/services/location_service.dart`, con `lib/core/utils/distance.dart`
  calculando la fórmula de Haversine) y muestra la distancia real en
  km/m a cada destino, ordenados de más cerca a más lejos — antes era
  solo un placeholder en el shimmer de carga, nunca se implementó.
- Si el usuario niega el permiso de ubicación o el GPS está apagado, la
  app no se rompe: cae al centro de Guadalajara como referencia.

## 4. Nueva pestaña "Reseñas" (feed global)
- `lib/resenas/reviews_screen.dart` + `reviews_provider.dart` (nuevos).
- Chips de filtro idénticos al HTML: Todas / ★★★★★ 5 / ★★★★ 4+ / Con
  foto / Recientes.
- Cada tarjeta de reseña ahora puede mostrar el nombre del destino
  reseñado (parámetro `showDestinationName` en `ReviewCard`) — dentro
  del detalle de un destino se mantiene oculto porque ya es obvio de
  cuál se habla.
- `SupabaseService.fetchAllReviews()` (nuevo): trae reseñas de TODOS los
  destinos con filtros por calificación mínima y "solo con foto".

## 5. Navegación inferior igual al prototipo
Antes: *Inicio / Buscar / Mapa / Perfil*. Ahora: **Inicio / Mapa /
Reseñas / Perfil** — exactamente como en `appPresentacion.html`. La
búsqueda no desapareció: vive como barra dentro de Inicio, igual que en
el HTML.

## 6. Dos bugs más que encontré y corregí de paso
- El mapa centraba su cámara inicial en **Yucatán** (`20.6534,
  -88.4462`, cerca de Chichén Itzá) en vez de Guadalajara. Corregido a
  `20.6767, -103.3475` (centro real de la ciudad).
- Faltaban los permisos `ACCESS_FINE_LOCATION` /
  `ACCESS_COARSE_LOCATION` en el `AndroidManifest.xml` — el paquete
  `location` ya estaba en el `pubspec.yaml` desde el inicio del
  proyecto pero nunca se usó ni se declaró el permiso, así que
  "Cerca de ti" no podía haber funcionado hasta ahora.

## 7. Limpieza de archivos SQL obsoletos
`sql/schema_lugares_guadalajara.sql` y `sql/seed.sql` quedaron con una
advertencia grande al inicio: el primero borra TODO con `DROP TABLE
CASCADE` y el segundo tiene datos con coordenadas duplicadas. Ninguno
debe ejecutarse ya — considera borrarlos del repositorio para que nadie
los corra por accidente. `sql/reset.sql` se actualizó para incluir las
tablas nuevas (`favorites`, `profiles_private`).

## ⚠️ Lo que sigue pendiente (no alcanzado en este bloque)
- **Panel de administración** para dar de alta destinos sin tocar SQL
  (lo pospusiste al elegir "Cerrar funcionalidades faltantes" primero
  en la sesión anterior — sigue en pie como siguiente bloque).
- **Fotos reales de cada lugar**: hoy son imágenes temáticas de
  Unsplash, no fotos del lugar específico. Para producción real:
  fotos propias subidas a Storage, o integrar Google Places Photos API.
- El overlay de detalle del prototipo (con `✕` para cerrar sobre la
  imagen, como un bottom sheet) es visualmente distinto a la pantalla
  de detalle actual (navegación de página completa). Funcionalmente
  hace lo mismo (nombre, categoría, tags, rating, descripción, "Cómo
  llegar", reseñas) — si quieres el estilo exacto de overlay/bottom
  sheet, es un cambio de UI puntual que puedo hacer en el siguiente
  bloque.

---

## Pasos que TÚ debes ejecutar (actualizado, bloque 3)

1. **Aplicar en orden** en el SQL Editor de Supabase (si no lo habías
   hecho ya de la sesión anterior):
   1. `sql/migration_favoritos_fotos.sql`
   2. `sql/migration_privacidad.sql`
   3. `sql/migration_destinos_reales.sql`
   4. `sql/migration_tags.sql` ← nuevo en este bloque
2. `flutter pub get` (sin dependencias nuevas en este bloque —
   `location` y `url_launcher` ya estaban agregados).
3. Prueba con el permiso de ubicación: la primera vez que abras Inicio
   con sesión iniciada, Android debe pedirte permiso de ubicación. Si
   lo aceptas, "Cerca de ti" debe mostrar distancias reales; si lo
   niegas, debe seguir funcionando (usando Guadalajara centro).
4. `flutter analyze` y `flutter run --debug` — sigo sin poder compilar
   desde este entorno.

---

## Pasos que TÚ debes ejecutar (actualizado)

1. **Aplicar en orden** en el SQL Editor de Supabase:
   1. `sql/migration_favoritos_fotos.sql`
   2. `sql/migration_privacidad.sql`
   3. `sql/migration_destinos_reales.sql`
2. **Rotar tu clave de Maps** (punto D) y copiarla a
   `secrets.properties` (a partir de `secrets.properties.example`).
3. **Generar tu keystore de producción** cuando estés listo para
   publicar, y copiar `key.properties.example` → `key.properties` con
   los datos reales (ver instrucciones dentro del archivo).
4. `flutter pub get` (nuevas dependencias: `url_launcher`,
   `flutter_launcher_icons`, además de las del bloque anterior).
5. Coloca tu logo en `assets/icons/` y corre
   `dart run flutter_launcher_icons` cuando lo tengas.
6. `flutter analyze` y `flutter run --debug` — sigo sin poder
   compilar desde este entorno, así que por favor corrobora tú antes
   de dar por cerrado este bloque.

---

# BLOQUE 4 — Unificación de idioma: todo el código en inglés

A petición explícita, se unificó el idioma del **código** (carpetas,
archivos, clases, variables, métodos, comentarios) a inglés — la
convención estándar en proyectos Flutter/Dart. El proyecto original
mezclaba ambos idiomas de forma inconsistente.

**Importante — lo que NO se tradujo, a propósito:** todo el texto que
ve el usuario final (botones, mensajes de error, textos en pantalla)
se dejó en español, porque TravelMex GDL es una app para turistas
hispanohablantes en Guadalajara — traducir la interfaz visible la
dejaría inutilizable para tus usuarios reales. Si en algún momento
quieres literalmente todo en inglés (incluida la UI), avísame
explícitamente.

## 1. Carpetas renombradas
| Antes | Ahora |
|---|---|
| `lib/lobby/` | `lib/auth/` |
| `lib/destino/` | `lib/destination/` |
| `lib/perfil/` | `lib/profile/` |
| `lib/favoritos/` | `lib/favorites/` |
| `lib/resenas/` | `lib/reviews/` |
| `lib/md\`s/` (mal ubicada dentro del código fuente) | `docs_legacy/` (raíz del proyecto) |

Todos los `import` en los 39 archivos `.dart` se actualizaron a las
nuevas rutas.

## 2. Clases y archivos renombrados
- `PantallaLogin` → `LoginScreen`
- `PantallaRegistro` → `RegisterScreen`
- `ConfigInProfile` → `AccountSettingsSheet` (archivo:
  `config_in_profile.dart` → `account_settings_sheet.dart`)
- `AplicacionTravelMex` → `TravelMexApp`

## 3. Rutas de navegación traducidas
`/registrarse` → `/register`, `/detalles` → `/details`, `/inicio` →
`/home`, `/perfil` → `/profile`, `/mapa` → `/map`.

## 4. Variables y métodos traducidos
En `login_screen.dart`, `register_screen.dart` y `profile_screen.dart`:
`correo`→`email`, `contraseña`→`password`, `nombre`→`name`,
`_tabActiva`→`_activeTab`, `_cargarResenas`→`_loadReviews`,
`_favoritoTile`→`_favoriteTile`, `_mensajeVacio`→`_emptyMessage`,
`_saludo`→`_greeting`, y más de una docena de casos similares.

## 5. 🐛 Dos bugs reales encontrados y corregidos durante el refactor
1. **Login y registro saltaban la barra de navegación inferior.**
   Ambos usaban `pushReplacementNamed('/inicio')` tras iniciar sesión
   o registrarse, lo que reemplazaba la pantalla por un `HomeScreen`
   suelto **sin** la barra de navegación (`AppShell` con sus 4
   pestañas) — el usuario quedaba sin forma de llegar a Mapa, Reseñas
   o Perfil. Corregido: `AuthGate` ya escucha a `AuthProvider` de
   forma reactiva, así que ninguna de las dos pantallas necesita
   navegar manualmente — simplemente se retiró esa llamada (login) o
   se cambió por un `popUntil` de vuelta a la raíz (registro, que sí
   vive apilada sobre Login).
2. **Tercer lugar con el bug de coordenadas en Yucatán.** Ya habíamos
   corregido `map_screen.dart` en un bloque anterior; en este repaso
   apareció el mismo `20.6534, -88.4462` como valor por defecto en
   `destination_map.dart` (el widget de mapa usado dentro de
   Búsqueda). Corregido a las coordenadas reales de Guadalajara.

## 6. Comentarios traducidos
Se tradujeron los comentarios en español de los 39 archivos `.dart`
del proyecto — tanto los que yo había agregado en bloques anteriores
como los que ya traía el proyecto original (`auth_provider.dart`,
`login_screen.dart`, `register_screen.dart`, `glass_nav_bar.dart`,
`profile_screen.dart`, entre otros). Verificado con una búsqueda final
de caracteres acentuados/ñ en todo `lib/` — no queda ningún comentario
en español.

## Pasos que TÚ debes ejecutar (bloque 4)

Este bloque fue solo refactor de código — **no cambia comportamiento,
no toca Supabase, no requiere nuevas migraciones SQL.** Aun así:

1. `flutter pub get` (por si acaso; no se agregaron dependencias).
2. `flutter analyze` — es el paso más importante en este bloque
   específicamente, porque renombrar carpetas y clases a mano tiene
   más riesgo de un import mal escrito que los bloques anteriores.
   Verifiqué manualmente que los 39 archivos tienen llaves/paréntesis
   balanceados y que **todos los imports relativos resuelven a un
   archivo que existe**, pero solo el compilador de Dart puede
   confirmar que no falta nada (tipos, nombres de parámetros, etc.).
3. Prueba el flujo completo de login y registro — es el área con más
   cambios de este bloque (además de la corrección del bug de
   navegación).
4. La carpeta `docs_legacy/` (antes `lib/md\`s/`) tiene documentación
   vieja del proyecto — revisa si quieres conservarla, actualizarla o
   borrarla; ya no interfiere con la compilación al estar fuera de
   `lib/`.

---

# BLOQUE 5 — Cerrando las 4 brechas contra appPresentacion.html

A partir de la auditoría pantalla-por-pantalla del bloque anterior, se
cerraron las 4 diferencias reales encontradas frente al prototipo.

## 1. Splash screen (antes: no existía)
- `lib/splash/splash_screen.dart` (nuevo): logo, tagline y botón
  "Comenzar →" — mismo contenido que la pantalla `s-splash` del HTML.
- `main.dart`: es ahora la primera pantalla (`home: const SplashScreen()`),
  y al tocar "Comenzar" navega a `AuthGate` (que decide Login o AppShell
  según haya sesión).

## 2. "Visitas" real (antes: número inventado `'27'` fijo en el código)
- `sql/migration_visitas.sql` (nueva): tabla `visits` con RLS
  (owner-only), `UNIQUE(user_id, destination_id)` — abrir el mismo
  lugar dos veces no duplica la visita, solo actualiza la fecha.
- `lib/shared/models/visit.dart` (nuevo).
- `SupabaseService`: `recordVisit`, `fetchVisitedDestinations`,
  `fetchVisitCount`.
- `lib/profile/visits_provider.dart` (nuevo): mismo patrón que
  `FavoritesProvider`, sincronizado con el login/logout.
- `details_screen.dart`: registra la visita automáticamente la primera
  vez que el usuario abre el detalle de un destino (solo si hay
  sesión).
- `profile_screen.dart`: el stat "Visitas" y su pestaña ahora muestran
  datos reales. Aproveché para conectar también **"Calificación"**
  (antes `'4.8'` fijo) — ahora es el promedio real de las
  calificaciones que el usuario ha dado en sus propias reseñas.
- Renombré `_favoriteTile` → `_destinationTile` porque ahora ese widget
  se reutiliza en las pestañas de Favoritos Y Visitas.

## 3. Mapa completo (antes: solo el mapa + un botón de recentrar)
Reescribí `lib/map/map_screen.dart` por completo:
- Barra de búsqueda superpuesta sobre el mapa (filtra destinos por
  nombre/ubicación en tiempo real).
- Botón de filtro (ícono con punto rojo cuando hay un filtro activo)
  que abre una hoja modal con las categorías, igual que el `sheet-filter`
  del HTML.
- Botón "mi ubicación" real, usando el mismo `LocationService` del
  bloque anterior — centra el mapa en la posición GPS real del
  usuario.
- Hoja inferior **"Lugares destacados cerca"**: tarjetas horizontales
  con distancia real (Haversine) y calificación, igual que el
  `loc-sheet` del HTML — antes esta sección no existía en absoluto en
  el mapa.
- `myLocationEnabled: true` en el `GoogleMap` (el puntito azul de
  "aquí estoy" nativo de Google Maps).

## 4. Login con Google (antes: no existía, solo correo/contraseña)
- `pubspec.yaml`: se agregó `google_sign_in: ^6.2.1`.
- `AuthProvider.signInWithGoogle()` (nuevo): flujo `signInWithIdToken`
  de Supabase. Si el usuario cierra el selector de cuentas, no se
  trata como error. Si falta configuración (ver abajo), el error se
  muestra de forma legible en pantalla — no rompe el resto de la app.
- Botones "Google" y "Apple" agregados en `login_screen.dart` y
  `register_screen.dart`, con el texto "o continúa con" igual al HTML.
- **Apple Sign-In queda deshabilitado a propósito**, con un mensaje
  explicativo al tocarlo: el proyecto no tiene target de iOS (no existe
  carpeta `ios/`) y Apple Sign-In requiere una cuenta de Apple
  Developer Program (US $99/año) — no tiene sentido implementarlo para
  una app que hoy solo se distribuye en Android/Play Store. El botón
  Google sí es 100% funcional una vez configurado (ver siguiente
  sección).

### ⚠️ Configuración externa OBLIGATORIA para que Google Sign-In funcione
Google Sign-In es la única de las 4 piezas de este bloque que necesita
configuración fuera del código — no puedo generarla yo. Son 3 pasos:

1. **Google Cloud Console** → APIs & Services → Credentials → crea
   dos OAuth Client IDs:
   - Uno tipo **Web application** (este es el que va en
     `google_signin_keys.dart`, ver siguiente punto).
   - Uno tipo **Android**, con el `applicationId` (`com.travelmex.gdl`)
     y la huella SHA-1 de tu keystore (mismo comando `keytool` que
     usaste para la clave de Maps — ver `key.properties.example`).
2. **Copia** `lib/core/constants/google_signin_keys.dart.example` →
   `lib/core/constants/google_signin_keys.dart` (ya está en
   `.gitignore`, igual que tus otras claves) y pega ahí tu Web Client
   ID.
3. **Dashboard de Supabase** → Authentication → Providers → Google:
   actívalo y pega el mismo Client ID + su Client Secret.

Sin estos 3 pasos, el botón "Google" mostrará un error claro en
pantalla al tocarlo — no bloquea el resto del login por
correo/contraseña, que sigue funcionando exactamente igual.

## Balance final del proyecto
- **43 archivos `.dart`** (39 del bloque anterior + `splash_screen.dart`,
  `visits_provider.dart`, `visit.dart`, y el contenido nuevo dentro de
  archivos ya existentes).
- Verifiqué con un script Python que los 43 archivos tienen llaves y
  paréntesis balanceados, y que **todos los imports relativos
  resuelven** (incluyendo los que apuntan a archivos `.example` que
  tú debes copiar y renombrar).

## Pasos que TÚ debes ejecutar (bloque 5)

1. **Aplicar en Supabase** (si no lo habías hecho ya):
   `sql/migration_visitas.sql` — nueva en este bloque. El resto de
   migraciones de bloques anteriores ya deberían estar aplicadas.
2. **Configurar Google Sign-In** — los 3 pasos de la sección de arriba.
   Si no quieres configurarlo todavía, no pasa nada: el botón
   simplemente mostrará un error hasta que lo hagas, el resto de la
   app sigue funcionando normal.
3. `flutter pub get` (nueva dependencia: `google_sign_in`).
4. `flutter analyze` — este bloque tocó bastante código (mapa
   reescrito completo, dos pantallas de auth con botones nuevos), así
   que es más importante que nunca correrlo antes de dar por cerrado
   el bloque.
5. Prueba manualmente: pantalla de splash al abrir la app, tocar
   "Comenzar", abrir el detalle de 2-3 destinos distintos y verificar
   que aparezcan en la pestaña "Visitas" del perfil, y probar el mapa
   completo (buscar, filtrar por categoría, botón de mi ubicación,
   tocar una tarjeta de "Lugares destacados cerca").

## Balance real de fidelidad contra appPresentacion.html, actualizado
Con este bloque, las 4 brechas identificadas en la auditoría quedaron
cerradas a nivel funcional. Sigue habiendo una diferencia puramente
**visual** que mencioné en el bloque 3 y no ataqué: el detalle de un
destino en el HTML es una hoja inferior (bottom sheet con ✕ para
cerrar) con 3 etiquetas tipo píldora (categoría/tipo/precio) sobre la
descripción; en la app sigue siendo una pantalla completa de navegación
normal. Funciona igual (mismo contenido, mismo botón "Cómo llegar"),
pero no es una réplica visual exacta. Si quieres ese ajuste puntual,
lo puedo hacer como siguiente paso.

---

# BLOQUE 6 — Detalle como hoja inferior, Google sin huella, nueva taxonomía y destinos investigados

## 1. Detalle de destino: ahora sí es una hoja inferior (✕) como el HTML
- `DetailsScreen.show(context, id)` (nuevo método estático) reemplaza
  todos los `pushNamed('/details', ...)` — se abre con
  `showModalBottomSheet` + `DraggableScrollableSheet`, con esquinas
  redondeadas, drag handle, y botón ✕ en vez de flecha "atrás".
- Se agregó la fila de 3 etiquetas tipo píldora (categoría / tag
  editorial / gratis-de paga) que el HTML muestra y antes no existía
  en el detalle — quité el badge de precio duplicado que sobraba.
- `DetailsProvider` ahora también carga el nombre de la categoría
  (antes solo tenía el `categoryId` numérico).
- Actualicé las 4 pantallas que navegan al detalle: Home, Búsqueda,
  Mapa y Perfil.

## 2. Google Sign-In sin huella SHA-1
Cambié de la librería nativa `google_sign_in` (requiere SHA-1 +
OAuth Client tipo Android) al flujo de **Supabase por navegador**
(`signInWithOAuth`), que solo necesita **un** Client ID tipo "Web
application" pegado directo en Supabase — sin huella, sin cliente
Android.
- `AuthProvider`: se quitó `signInWithIdToken`/`google_sign_in`; ahora
  usa `_auth.signInWithOAuth(OAuthProvider.google, redirectTo: ...)`.
- **Se agregó un `onAuthStateChange` listener que antes no existía** —
  sin él, la app nunca se habría enterado de que el login por
  navegador terminó (el resultado llega vía deep link, no como
  retorno directo de una función).
- `AndroidManifest.xml`: nuevo `intent-filter` con
  `android:scheme="com.travelmex.gdl"` para el redirect de vuelta.
- `pubspec.yaml`: se quitó `google_sign_in` (ya no se usa).

### Respuesta directa a tu pregunta: ¿qué proveedor activar?
**Supabase.** Dashboard → Authentication → Providers → Google. Ahí
pegas el Client ID + Secret de un ÚNICO OAuth Client tipo "Web
application" que creas en Google Cloud Console (APIs & Services →
Credentials). No necesitas crear un cliente tipo "Android" ni obtener
ninguna huella — eso solo aplicaba al enfoque anterior (nativo), que ya
no se usa.

## 3. Nueva taxonomía de categorías (10 categorías)
`sql/migration_taxonomia_categorias.sql` (nueva). Interpretación de tu
lista — revísala, son solo renames, corregir es trivial:

| Categoría nueva | Viene de | Nota |
|---|---|---|
| Ocio | Montaña | |
| Cultura | Ruinas/Monumento | Reutiliza la categoría "Cultura" que ya existía (mismo ID) |
| Comida | (sin cambio) | |
| Centrico | Ciudades | |
| Gastronomía | Comida/Bohemio | Reutiliza la "Gastronomía" que ya existía (mismo ID) |
| Aire libre | Playas (se quitó) | |
| Cafés | "breakcoffe" | Interpretación mía — corrígeme si no era esto |
| Underground | (nueva) | Bares alternativos y raves |
| Antros y bares | Fiesta | |
| Plazas y lugares de compras | Shopping | |

**Bug real que encontré de paso:** la función que traduce `icon_name`
a íconos (`category_chip.dart`) seguía con nombres en inglés de la
taxonomía original del proyecto (`'beach'`, `'mountain'`...) — nunca
coincidía con lo que yo mismo guardé en una migración anterior
(`'account_balance'`, `'park'`...), así que **todos los chips de
categoría mostraban el ícono genérico por defecto** desde esa sesión.
Ya está corregido y alineado con los nuevos `icon_name`.

**Los 10 destinos existentes se reasignaron** a la categoría nueva más
cercana (ver comentarios dentro de la migración SQL para el detalle
lugar por lugar) — tu lista no incluía equivalente directo para
"Historia", "Naturaleza" ni "Artesanía", así que usé mi criterio.

## 4. Destinos reales investigados en internet (búsquedas de hoy)
`sql/migration_destinos_populares.sql` (nueva) — 5 lugares con
reconocimiento verificable, no inventados:

| Lugar | Categoría | Por qué | Fuente |
|---|---|---|---|
| Estadio Akron | Ocio | Sede de Chivas, ha recibido a Paul McCartney, The Weeknd, Bruno Mars | Wikipedia |
| Xokol | Gastronomía | Estrella Michelin 2026, premio San Pellegrino Young Chef | Wikipedia |
| El Gallo Altanero | Underground | Top bares de Norteamérica, speakeasy de tequila/mezcal | The World's 50 Best, Apple Maps |
| El Terrible Juan Café | Cafés | Única cafetería tapatía en el ranking mundial "100 Best Coffee Shops" 2026 | Grupo Milenio |
| Andares | Plazas y lugares de compras | El mall de lujo más conocido del área metropolitana | Wikipedia |

Coordenadas exactas de Apple Maps/Wikipedia donde fue posible; la de
El Terrible Juan Café quedó marcada como aproximada (no encontré la
dirección exacta de esa sucursal específica — verifícala antes de
usarla para navegación).

**Categorías que siguen sin ningún destino:** "Comida" (casual/
callejera — birria, tacos) y "Antros y bares" (discoteca clásica). No
quise inventar coordenadas sin verificar — avísame si quieres que
investigue una segunda tanda específica para esas dos.

## Sobre tu pregunta de analítica de tendencias (Uber/DiDi-style)
Quedó pendiente de una respuesta anterior en esta sesión: la API de
Google Places **no expone oficialmente** los datos de "horas
populares" que ves en la app de Google Maps — no es un endpoint
público, y scrapearlo viola sus términos de servicio. La alternativa
legítima y ya disponible sin gastar en APIs externas: un score de
"tendencia" propio, combinando datos que TravelMex ya genera
(`rating_avg`, conteo de reseñas, favoritos, visitas recientes). Si
quieres, lo implemento como el siguiente bloque — es una consulta SQL
+ una sección "Tendencia" en Home, no requiere ninguna API nueva.

## ⚠️ Orden correcto para aplicar TODAS las migraciones desde cero
Dado que ya son 9 archivos, aquí el orden exacto:
1. `schema_limpio.sql` (solo la primera vez, DB vacía)
2. `migration_favoritos_fotos.sql`
3. `migration_privacidad.sql`
4. `migration_destinos_reales.sql`
5. `migration_tags.sql`
6. `migration_visitas.sql`
7. `migration_mas_destinos.sql`
8. `migration_agregar_destinos.sql`
9. `migration_taxonomia_categorias.sql`
10. `migration_destinos_populares.sql`

Si ya habías aplicado las migraciones 1-8 de sesiones anteriores, solo
te faltan aplicar la 9 y la 10 (las de este bloque).

## Pasos que TÚ debes ejecutar (bloque 6)
1. Aplicar `migration_taxonomia_categorias.sql` y
   `migration_destinos_populares.sql` en ese orden.
2. **Configurar Google Sign-In en Supabase** (ver sección 2 arriba) —
   ya no necesitas nada de huella ni Google Sign-In SDK.
3. `flutter pub get` (se quitó `google_sign_in`, revisa que no queden
   referencias colgando si tenías caché de paquetes).
4. `flutter analyze` — este bloque tocó el flujo de auth y el detalle
   de destino a fondo, corre el análisis antes de dar por cerrado.
5. Revisa la tabla de reasignación de categorías (sección 3) y la
   interpretación de "breakcoffe" — corrígeme si algo no quedó como
   querías, son cambios triviales de ajustar.


---

# BLOQUE 7 — Pruebas de base de datos y consolidación (Sprint III)

## Qué se hizo
- Se escribió `sql/tests/db_verify.py`: levanta un PostgreSQL 16 local, emula lo mínimo de Supabase
  (roles anon/authenticated, `auth.uid()`, `storage.*`), aplica `schema_limpio.sql` y las migraciones
  en orden, y ejecuta pruebas de estructura, datos y RLS.
- Resultado antes de la corrección: **28 de 38 pruebas aprobadas**. Después de aplicar
  `migration_endurecimiento.sql`: **39 de 39** (incluye comprobar que la migración se puede volver a ejecutar).
- Se agregaron pruebas unitarias de Dart (`test/distance_test.dart`, `test/models_test.dart`, 18 pruebas).
  Están escritas y revisadas en sintaxis; falta ejecutarlas con `flutter test`.

## Hallazgos corregidos en `migration_endurecimiento.sql`
1. **El promedio de calificación nunca se actualizaba con reseñas de usuarios.** El trigger corría con los
   permisos de quien publica y `destinations` solo tiene política de lectura, así que su UPDATE no
   afectaba ninguna fila. Ahora el trigger es `SECURITY DEFINER`.
2. **No existía contador de reseñas.** Se agregó `destinations.review_count`, mantenido por el mismo trigger.
3. **Cualquier usuario podía dar de alta destinos destacados, con etiqueta, con promedio inventado o a nombre
   de otro.** La política ahora exige `created_by = auth.uid()`, sin destacar, sin etiqueta y sin calificaciones.
4. **Los 5 destinos de ejemplo de `schema_limpio.sql` nunca se retiraron.** Dejaban "Teatro Degollado" y
   "Mercado San Juan de Dios" duplicados y a "Lago de Chapala" fuera del área metropolitana. Se eliminan
   junto con las categorías viejas sin uso.

## Otras correcciones
- `lib/shared/app_shell.dart`: la declaración de `_screens` había quedado dentro de un comentario por una
  edición mía y no compilaba. Corregido; además se revisó la sintaxis de los 44 archivos Dart con un
  analizador (0 errores).
- Se quitó `sql/schema.sql` (contenía un mensaje de error pegado, no SQL).
- Se agregó `README.md` y `lib/core/constants/supabase_keys.dart.example`.

## Pendiente de verificar por el equipo
Compilar y correr en Android, aplicar las migraciones en el proyecto de Supabase compartido (en este
orden, ahora 10) y ejecutar `flutter test`.
