plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val releaseKeystore = providers.environmentVariable("BURNRATE_ANDROID_KEYSTORE").orNull
val releasePassword = providers.environmentVariable("BURNRATE_ANDROID_KEYSTORE_PASSWORD").orNull

android {
    namespace = "com.burnrate.mobile"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.burnrate.mobile"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val burnrateReleaseSigning = if (releaseKeystore != null && releasePassword != null) {
        signingConfigs.create("burnrateRelease") {
            storeFile = file(releaseKeystore)
            storePassword = releasePassword
            keyAlias = "burnrate"
            keyPassword = releasePassword
        }
    } else {
        null
    }

    buildTypes {
        release {
            signingConfig = burnrateReleaseSigning ?: signingConfigs.getByName("debug")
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
