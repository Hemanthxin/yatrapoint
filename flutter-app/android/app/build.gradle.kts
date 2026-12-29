import java.io.FileInputStream
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Upload key for the Play Store. android/key.properties is git-ignored:
//   storeFile=D:/path/to/upload.keystore
//   keyAlias=...
//   storePassword=...
//   keyPassword=...
// Use the SAME upload key as the earlier Saafera uploads, or Play rejects the bundle.
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKey = keystorePropertiesFile.exists()
if (hasReleaseKey) {
    keystoreProperties.load(FileInputStream(keystorePropertiesFile))
}

android {
    namespace = "com.saafera.app"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // Same id as the existing Play Store listing, so this ships as an update.
        // PhonePe Appstore uses com.saafera.travel (its old entry needs a lost key):
        // set SAAFERA_APP_ID=com.saafera.travel when building for it.
        applicationId = System.getenv("SAAFERA_APP_ID") ?: "com.saafera.app"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // Smaller phone-only build: SAAFERA_PHONE_ONLY=1 with --target-platform android-arm,android-arm64.
    // Plugins still add x86_64 files, which would crash there without the Flutter engine.
    if (System.getenv("SAAFERA_PHONE_ONLY") == "1") {
        packaging { jniLibs.excludes += setOf("lib/x86_64/**", "lib/x86/**") }
    }
    // PhonePe Appstore can fail to upload the split APKs it makes from a bundle:
    // SAAFERA_NO_SPLITS=1 makes the bundle produce a single APK.
    if (System.getenv("SAAFERA_NO_SPLITS") == "1") {
        bundle {
            language { enableSplit = false }
            density { enableSplit = false }
            abi { enableSplit = false }
        }
    }

    signingConfigs {
        create("release") {
            if (hasReleaseKey) {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            // Without key.properties the release build is debug-signed: fine for
            // testing on a phone, but the Play Console will refuse it.
            signingConfig = if (hasReleaseKey) signingConfigs.getByName("release") else signingConfigs.getByName("debug")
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
