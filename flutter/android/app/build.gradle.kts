plugins {
    id("com.android.application")
    id("kotlin-android")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.saoshu.saoshu_xindian"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.saoshu.xindian"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }

    // 增量构建：lite（默认，不含随包数据库）/ full（含 130MB saoshu.db.gz）。
    // 与 pubspec.yaml 的 assets.flavors 对应：只有 --flavor full 才打包数据库。
    flavorDimensions += "bundle"
    productFlavors {
        create("lite") {
            dimension = "bundle"
            isDefault = true
        }
        create("full") {
            dimension = "bundle"
        }
    }

    signingConfigs {
        // 与 GitHub Actions secret DEBUG_KEYSTORE_B64 同一把 keystore
        // （证书 SHA-256 e2a48a5c…，与线上所有 Release 一致，可覆盖安装）。
        create("release") {
            val ks = System.getenv("SAOSHU_KEYSTORE")
                ?: file("${System.getProperty("user.home")}/.android/debug.keystore").absolutePath
            storeFile = file(ks)
            storePassword = System.getenv("SAOSHU_KEYSTORE_PASS") ?: "android"
            keyAlias = System.getenv("SAOSHU_KEY_ALIAS") ?: "androiddebugkey"
            keyPassword = System.getenv("SAOSHU_KEY_PASS") ?: "android"
        }
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.getByName("release")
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
