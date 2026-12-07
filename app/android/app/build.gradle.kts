plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "pt.quizlux.quizlux"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "pt.quizlux.quizlux"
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

    // Assinatura estável do teste fechado (decisão do Andre, 7/12/2026): a chave de teste fica no
    // repositório privado (app/quizlux-teste.jks + assinatura-teste.properties), para que cada APK do CI
    // instale por cima do anterior sem perder a conta anónima. Antes da Play Store: chave nova, fora daqui.
    val propsAssinatura = java.util.Properties().apply {
        val f = file("assinatura-teste.properties")
        if (f.exists()) f.inputStream().use { load(it) }
    }
    signingConfigs {
        if (propsAssinatura.getProperty("storeFile") != null) {
            create("quizlux") {
                storeFile = file(propsAssinatura.getProperty("storeFile"))
                storePassword = propsAssinatura.getProperty("storePassword")
                keyAlias = propsAssinatura.getProperty("keyAlias")
                keyPassword = propsAssinatura.getProperty("keyPassword")
            }
        }
    }

    // O lint de release rebenta a analisar o firebase_core (NoSuchMethodError dentro do próprio lint,
    // CI de 7/12/2026). O lint não muda o APK; fica desligado só no build de release.
    lint {
        checkReleaseBuilds = false
    }

    buildTypes {
        release {
            signingConfig = signingConfigs.findByName("quizlux") ?: signingConfigs.getByName("debug")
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
