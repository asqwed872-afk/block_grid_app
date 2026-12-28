import java.util.Properties

plugins {
    id("com.android.application")
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val rootKeyProperties = rootProject.file("../key.properties")
val androidKeyProperties = rootProject.file("key.properties")
val keystorePropertiesFile = if (rootKeyProperties.exists()) {
    rootKeyProperties
} else {
    androidKeyProperties
}
if (keystorePropertiesFile.isFile) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}
val missingSigningFields = listOf("keyAlias", "keyPassword", "storeFile", "storePassword").filter {
    keystoreProperties.getProperty(it).isNullOrBlank()
}
// Keep the relative path used by the 0.1.1 template working on existing machines.
val storePath = keystoreProperties.getProperty("storeFile", "").ifBlank { "." }
val uploadStore = file(if (storePath.startsWith("../keystore/")) storePath.drop(3) else storePath)
val hasReleaseSigning = missingSigningFields.isEmpty() && uploadStore.isFile
if (gradle.startParameter.taskNames.any { it.contains("release", ignoreCase = true) }) {
    check(missingSigningFields.isEmpty()) {
        "Missing key.properties entries: ${missingSigningFields.joinToString()}. See SIGNING_INSTRUCTIONS.md"
    }
    check(uploadStore.isFile) { "Release keystore not found. Check storeFile in key.properties." }
}

android {
    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                keyAlias = keystoreProperties.getProperty("keyAlias")
                keyPassword = keystoreProperties.getProperty("keyPassword")
                storeFile = uploadStore
                storePassword = keystoreProperties.getProperty("storePassword")
            }
        }
    }
    namespace = "com.asqwed872.blockgrid"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.asqwed872.blockgrid"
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
