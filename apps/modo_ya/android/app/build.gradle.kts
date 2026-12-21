import java.io.FileInputStream
import java.util.Properties

// Firma de release. La clave NO esta en el repo: se lee de key.properties
// (ruta en la variable MY_KEY_PROPERTIES, o android/key.properties). En GitHub
// Actions la arma el workflow con los secretos ANDROID_KEYSTORE_*.
//
// Siempre la misma clave: Android no deja instalar una actualizacion firmada
// con otra, y la app se actualiza sola desde los Releases.
val firma = Properties().apply {
    val archivo = file(System.getenv("MY_KEY_PROPERTIES") ?: rootProject.file("key.properties").path)
    if (archivo.exists()) FileInputStream(archivo).use { load(it) }
}

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    id("com.google.gms.google-services")
}

android {
    namespace = "com.modoya.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    buildFeatures {
        buildConfig = true
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.modoya.app"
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

        // La version de Google Play no puede llevar REQUEST_INSTALL_PACKAGES:
        // Play no permite que una app se actualice sola por fuera de la tienda.
        // El APK que se baja de modoya.app si lo necesita. En vez de mantener
        // dos manifiestos, el manifiesto declara el permiso con este
        // placeholder: con MY_TIENDA=true vale INTERNET, que ya esta declarado
        // y el merger deduplica, asi que REQUEST_INSTALL_PACKAGES no entra.
        // MY_TIENDA lo pone el workflow solo en los pasos que arman el .aab.
        manifestPlaceholders["permisoInstalador"] =
            if (System.getenv("MY_TIENDA") == "true") "android.permission.INTERNET"
            else "android.permission.REQUEST_INSTALL_PACKAGES"
        buildConfigField("boolean", "ES_TIENDA", (System.getenv("MY_TIENDA") == "true").toString())
    }

    signingConfigs {
        if (firma.getProperty("storeFile") != null) {
            create("release") {
                storeFile = file(firma.getProperty("storeFile"))
                storePassword = firma.getProperty("storePassword")
                keyAlias = firma.getProperty("keyAlias")
                keyPassword = firma.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            // Sin key.properties (desarrollo) firma con la clave de debug.
            signingConfig = signingConfigs.findByName("release") ?: signingConfigs.getByName("debug")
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
    // FileProvider, para pasarle el APK descargado al instalador.
    implementation("androidx.core:core-ktx:1.13.1")
    implementation("com.google.android.play:app-update:2.1.0")
}
