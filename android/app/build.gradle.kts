plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.visioapps.calloud"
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
        // Unique id of the app on the phone.
        applicationId = "com.visioapps.calloud"
        // Android 8.0+ (needed for notification channels and modern call APIs).
        minSdk = 26
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // For an APK shared directly (not through Google Play), store the engine compressed: about half the file size.
    // Turned on with: flutter build apk -P compressNativeLibs=true. Google Play bundles keep the default layout.
    packaging {
        jniLibs {
            useLegacyPackaging = project.findProperty("compressNativeLibs") == "true"
        }
    }

    buildTypes {
        release {
            // Signed with the debug key so the APK can be installed directly for testing.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

dependencies {
    // Notification and permission helpers that work the same on every Android version.
    implementation("androidx.core:core-ktx:1.13.1")
}

flutter {
    source = "../.."
}
