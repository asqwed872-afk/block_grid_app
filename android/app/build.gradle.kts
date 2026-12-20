import java.io.File
import java.io.FileInputStream
import java.util.Properties

val keystoreProperties = Properties()
val rootKeyProperties = rootProject.file("../key.properties")
val androidKeyProperties = rootProject.file("key.properties")
val keystorePropertiesFile = if (rootKeyProperties.exists()) {
    rootKeyProperties
} else {
    androidKeyProperties
}
val hasReleaseSigning = keystorePropertiesFile.exists()
if (hasReleaseSigning) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}
if (!hasReleaseSigning && gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }) {
    throw IllegalStateException("Missing key.properties for release signing (see SIGNING_INSTRUCTIONS.md)")
}

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                // Template uses ../keystore; the keystore lives at android/app/keystore.
                val configuredStoreFile = keystoreProperties.getProperty("storeFile")
                storeFile = if (File(configuredStoreFile).isAbsolute) {
                    File(configuredStoreFile)
                } else {
                    rootProject.file("app/" + configuredStoreFile.removePrefix("../"))
                }
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }
    namespace = "com.example.blockgrid.block_grid_app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.example.blockgrid.block_grid_app"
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
    }

    buildTypes {
        release {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            }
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
