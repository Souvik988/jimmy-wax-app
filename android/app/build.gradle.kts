import java.util.Properties

plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Release signing belongs to the owner. Debug builds remain installable without
// a keystore; a release must never silently use Android's public debug key.
val releaseKeysFile = rootProject.file("key.properties")
val releaseKeys = Properties().apply {
    if (releaseKeysFile.isFile) releaseKeysFile.inputStream().use { load(it) }
}
val signingFields = listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val signingReady = releaseKeysFile.isFile &&
    signingFields.all { !releaseKeys.getProperty(it).isNullOrBlank() }
val releaseRequested = gradle.startParameter.taskNames.any {
    it.contains("release", ignoreCase = true)
}
if (releaseRequested && (!signingReady ||
    !rootProject.file(releaseKeys.getProperty("storeFile", "")).isFile)) {
    throw GradleException(
        "Release signing is not configured. Create local android/key.properties " +
        "with storeFile, storePassword, keyAlias and keyPassword pointing to your " +
        "private upload keystore. See docs/PRODUCTION_READINESS.md. " +
        "Do not commit the file or use a debug key for a store release."
    )
}

android {
    namespace = "com.example.jimmy_wax_app"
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
        // Preserves installed builds. The owner must approve the permanent store
        // ID before first publication; changing it creates a different app.
        applicationId = "com.example.jimmy_wax_app"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    signingConfigs {
        if (signingReady) {
            create("release") {
                storeFile = rootProject.file(releaseKeys.getProperty("storeFile"))
                storePassword = releaseKeys.getProperty("storePassword")
                keyAlias = releaseKeys.getProperty("keyAlias")
                keyPassword = releaseKeys.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        release {
            if (signingReady) signingConfig = signingConfigs.getByName("release")
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }
}

flutter {
    source = "../.."
}
