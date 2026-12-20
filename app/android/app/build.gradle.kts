import java.io.FileInputStream
import java.util.Properties

// Datos de la llave de firma de release: android/key.properties (NO está en git).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.rayita.app"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        // Las notificaciones programadas (flutter_local_notifications) usan APIs de java.time.
        isCoreLibraryDesugaringEnabled = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.rayita.app"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // App ID de AdMob (termina en "~"): se pasa con -PADMOB_APP_ID=... o la variable de
        // entorno ADMOB_APP_ID. Sin ella se usa el ID de PRUEBA de Google, que no genera ingresos.
        // tool/build_release.sh se encarga de pasarlo y de impedir publicar con el de prueba.
        val testAdmobAppId = "ca-app-pub-3940256099942544~3347511713"
        // Un valor en blanco cuenta como "no hay": una variable exportada pero vacía
        // dejaba el App ID vacío y AdMob cerraba la app al arrancar ("Invalid application ID").
        manifestPlaceholders["admobAppId"] =
            (project.findProperty("ADMOB_APP_ID") as String?)?.takeIf { it.isNotBlank() }
                ?: System.getenv("ADMOB_APP_ID")?.takeIf { it.isNotBlank() }
                ?: testAdmobAppId
    }

    signingConfigs {
        create("release") {
            if (keystorePropertiesFile.exists()) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Con key.properties se firma con la llave de subida de Rayita. Sin él (otra
            // computadora, CI) cae a la llave de depuración, útil solo para probar: Google Play
            // la rechaza, y tool/build_release.sh se niega a generar un .aab así.
            signingConfig = if (keystorePropertiesFile.exists()) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
            }

            // R8: quita código sin usar, renombra clases/métodos de Java/Kotlin y reduce
            // los recursos. La ofuscación del código Dart se pide al compilar
            // (--obfuscate, ver tool/build_release.sh).
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

flutter {
    source = "../.."
}

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
