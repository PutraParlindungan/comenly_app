import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Optional release signing credentials stored locally in android/key.properties (gitignored).
val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasReleaseKeystore = keystorePropertiesFile.exists()
if (hasReleaseKeystore) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

android {
    namespace = "com.comenly.comenly"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.comenly.comenly"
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

    signingConfigs {
        if (hasReleaseKeystore) {
            create("release") {
                val alias = keystoreProperties.getProperty("keyAlias")
                val kPassword = keystoreProperties.getProperty("keyPassword")
                val sFile = keystoreProperties.getProperty("storeFile")
                val sPassword = keystoreProperties.getProperty("storePassword")
                require(!alias.isNullOrBlank()) { "keyAlias is missing in android/key.properties" }
                require(!kPassword.isNullOrBlank()) { "keyPassword is missing in android/key.properties" }
                require(!sFile.isNullOrBlank()) { "storeFile is missing in android/key.properties" }
                require(!sPassword.isNullOrBlank()) { "storePassword is missing in android/key.properties" }

                keyAlias = alias
                keyPassword = kPassword
                storeFile = file(sFile)
                storePassword = sPassword
            }
        }
    }

    buildTypes {
        release {
            // Uses android/key.properties when present; falls back to debug signing locally.
            signingConfig = if (hasReleaseKeystore) {
                signingConfigs.getByName("release")
            } else {
                signingConfigs.getByName("debug")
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
