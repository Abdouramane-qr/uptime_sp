plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.uptime.sp"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }

    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }

    defaultConfig {
        applicationId = "com.uptime.sp"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    val releaseStoreFile = (project.findProperty("UPTIME_RELEASE_STORE_FILE") as String?)
        ?: System.getenv("UPTIME_RELEASE_STORE_FILE")
    val releaseStorePassword = (project.findProperty("UPTIME_RELEASE_STORE_PASSWORD") as String?)
        ?: System.getenv("UPTIME_RELEASE_STORE_PASSWORD")
    val releaseKeyAlias = (project.findProperty("UPTIME_RELEASE_KEY_ALIAS") as String?)
        ?: System.getenv("UPTIME_RELEASE_KEY_ALIAS")
    val releaseKeyPassword = (project.findProperty("UPTIME_RELEASE_KEY_PASSWORD") as String?)
        ?: System.getenv("UPTIME_RELEASE_KEY_PASSWORD")

    val hasReleaseSigning = !releaseStoreFile.isNullOrBlank()
        && !releaseStorePassword.isNullOrBlank()
        && !releaseKeyAlias.isNullOrBlank()
        && !releaseKeyPassword.isNullOrBlank()

    signingConfigs {
        if (hasReleaseSigning) {
            create("release") {
                storeFile = file(releaseStoreFile!!)
                storePassword = releaseStorePassword
                keyAlias = releaseKeyAlias
                keyPassword = releaseKeyPassword
            }
        }
    }

    buildTypes {
        release {
            if (hasReleaseSigning) {
                signingConfig = signingConfigs.getByName("release")
            } else {
                throw GradleException(
                    "Missing Android release signing config. Set UPTIME_RELEASE_STORE_FILE, UPTIME_RELEASE_STORE_PASSWORD, UPTIME_RELEASE_KEY_ALIAS, UPTIME_RELEASE_KEY_PASSWORD."
                )
            }
        }
    }
}

flutter {
    source = "../.."
}
