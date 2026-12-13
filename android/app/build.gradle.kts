import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "de.commitco.gitquest"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "de.commitco.gitquest"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val keystorePropertiesFile = rootProject.file("key.properties")
    val keystoreProperties = Properties()
    if (keystorePropertiesFile.exists()) {
        keystoreProperties.load(FileInputStream(keystorePropertiesFile))
    }

    signingConfigs {
        create("release") {
            val keyAliasProp = System.getenv("KEY_ALIAS") ?: keystoreProperties.getProperty("keyAlias")
            val keyPasswordProp = System.getenv("KEY_PASSWORD") ?: keystoreProperties.getProperty("keyPassword")
            val storeFileProp = System.getenv("STORE_FILE") ?: keystoreProperties.getProperty("storeFile")
            val storePasswordProp = System.getenv("STORE_PASSWORD") ?: keystoreProperties.getProperty("storePassword")

            if (storeFileProp != null && file(storeFileProp).exists()) {
                storeFile = file(storeFileProp)
                storePassword = storePasswordProp
                keyAlias = keyAliasProp
                keyPassword = keyPasswordProp
            }
        }
    }

    buildTypes {
        release {
            val releaseSigning = signingConfigs.getByName("release")
            val requireReleaseSigning =
                System.getenv("REQUIRE_RELEASE_SIGNING") == "true" ||
                (System.getenv("GITHUB_REF")?.startsWith("refs/tags/v") == true)
            val isReleaseTaskRequested = gradle.startParameter.taskNames.any {
                it.contains("Release", ignoreCase = true)
            }
            if (releaseSigning.storeFile != null) {
                signingConfig = releaseSigning
            } else if (requireReleaseSigning && isReleaseTaskRequested) {
                throw GradleException(
                    "BAU-07: Release-Build abgebrochen, da kein Upload-Keystore konfiguriert ist " +
                    "(STORE_FILE / key.properties fehlt)."
                )
            } else {
                if (isReleaseTaskRequested) {
                    logger.warn(
                        "WARNUNG (BAU-07): Kein Upload-Keystore gefunden — lokaler Release-Build " +
                        "fällt auf den Debug-Schlüssel zurück. Nicht für Veröffentlichung geeignet!"
                    )
                }
                signingConfig = signingConfigs.getByName("debug")
            }
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_11
    }
}

flutter {
    source = "../.."
}
