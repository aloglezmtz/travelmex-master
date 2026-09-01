import java.util.Properties
import java.io.FileInputStream

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// -----------------------------------------------------------------------
// Secretos que NO se suben al repositorio (ver .gitignore):
//   android/secrets.properties  -> MAPS_API_KEY
//   android/key.properties      -> firma de release (keystore de producción)
// Cada uno tiene un archivo .example junto a este build.gradle.kts con
// instrucciones de cómo llenarlo. Ver CAMBIOS_SESION.md para el detalle.
// -----------------------------------------------------------------------

val secretsPropertiesFile = rootProject.file("../secrets.properties")
val secretsProperties = Properties()
if (secretsPropertiesFile.exists()) {
    secretsProperties.load(FileInputStream(secretsPropertiesFile))
}
// Si no existe el archivo (por ejemplo en un checkout nuevo sin
// configurar), usamos una cadena vacía: la app compila pero el mapa no
// mostrará tiles hasta que se configure la clave real.
val mapsApiKey: String = secretsProperties.getProperty("MAPS_API_KEY", "")

val keystorePropertiesFile = rootProject.file("../key.properties")
val keystoreProperties = Properties()
val hasKeystoreConfig = keystorePropertiesFile.exists()
if (hasKeystoreConfig) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.travelmex.gdl"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_17.toString()
    }

    defaultConfig {
        // Identidad real de la app (antes: com.example.travelmex).
        // ⚠️ Cambiar el applicationId DESPUÉS de haber publicado en Play
        // Store crea una app nueva, no actualiza la existente — hazlo
        // ahora, antes del primer release público.
        applicationId = "com.travelmex.gdl"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Inyecta la clave de Maps desde secrets.properties (fuera del
        // control de versiones) hacia el placeholder ${mapsApiKey} que
        // usa AndroidManifest.xml. Así la clave nunca queda hardcodeada
        // en el código fuente.
        manifestPlaceholders["mapsApiKey"] = mapsApiKey
    }

    signingConfigs {
        if (hasKeystoreConfig) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = keystoreProperties.getProperty("storeFile")?.let { file(it) }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }

    buildTypes {
        release {
            // Si ya generaste tu keystore de producción (key.properties
            // presente), se firma con ella. Si no, cae de vuelta a la
            // firma de debug para que `flutter run --release` siga
            // funcionando durante el desarrollo — pero esa APK NO sirve
            // para subir a Play Store.
            signingConfig = if (hasKeystoreConfig) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }
        }
    }
}

flutter {
    source = "../.."
}
