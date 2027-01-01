import java.util.Properties

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

// Platform signing (AOSP test key). Created by tools/make_platform_keystore.sh.
val keystoreProps = Properties().apply {
    val f = rootProject.file("keystore.properties")
    if (f.exists()) f.inputStream().use { load(it) }
}
val hasPlatformKey = keystoreProps.getProperty("storeFile")?.let { rootProject.file(it).exists() } == true

android {
    namespace = "com.zad.ex2voice"
    compileSdk = 28

    defaultConfig {
        ndk { abiFilters += listOf("arm64-v8a", "armeabi-v7a") }
        applicationId = "com.zad.ex2voice"
        minSdk = 28
        targetSdk = 28
        versionCode = 46
        versionName = "3.16-phone"
    }

    signingConfigs {
        if (hasPlatformKey) {
            create("platform") {
                storeFile = rootProject.file(keystoreProps.getProperty("storeFile"))
                storePassword = keystoreProps.getProperty("storePassword")
                keyAlias = keystoreProps.getProperty("keyAlias")
                keyPassword = keystoreProps.getProperty("keyPassword")
            }
        }
    }

    buildTypes {
        debug {
            if (hasPlatformKey) signingConfig = signingConfigs.getByName("platform")
        }
        release {
            isMinifyEnabled = false
            if (hasPlatformKey) signingConfig = signingConfigs.getByName("platform")
        }
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_1_8
        targetCompatibility = JavaVersion.VERSION_1_8
    }
    kotlinOptions {
        jvmTarget = "1.8"
    }
    lint {
        abortOnError = false
    }
    packaging {
        resources {
            excludes += listOf("META-INF/versions/9/module-info.class", "META-INF/DEPENDENCIES",
                "META-INF/LICENSE*", "META-INF/NOTICE*", "META-INF/INDEX.LIST")
            pickFirsts += listOf("META-INF/*.version")
        }
    }
}

dependencies {
    // 3D avatar (glTF/GLB) rendering
    val filament = "1.51.0"
    implementation("com.google.android.filament:filament-android:$filament")
    implementation("com.google.android.filament:gltfio-android:$filament")
    implementation("com.google.android.filament:filament-utils-android:$filament")
    // Offline Arabic speech recognition (no Google services on the head unit)
    implementation("com.alphacephei:vosk-android:0.3.47@aar")
    implementation("net.java.dev.jna:jna:5.13.0@aar")
    // AI assistant: Claude via the official Anthropic Java SDK
    implementation("com.anthropic:anthropic-java:3.3.0")
    implementation("com.google.zxing:core:3.5.3")
}

if (!hasPlatformKey) {
    logger.warn("⚠ keystore.properties / platform keystore not found — APK will be debug-signed and " +
        "will NOT install as android.uid.system. Run tools/make_platform_keystore.sh first.")
}
