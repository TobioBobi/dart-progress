plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

val sampleAppId = "ca-app-pub-3940256099942544~3347511713"
val sampleAdUnit = "ca-app-pub-3940256099942544/1033173712"
val productionAppId = providers.environmentVariable("ADMOB_APP_ID").orNull.orEmpty()
val productionAdUnit = providers.environmentVariable("ADMOB_INTERSTITIAL_ID").orNull.orEmpty()
val productionConfigured = productionAppId.matches(Regex("ca-app-pub-[0-9]{16}~[0-9]{10}")) &&
    productionAdUnit.matches(Regex("ca-app-pub-[0-9]{16}/[0-9]{10}")) &&
    !productionAppId.startsWith("ca-app-pub-3940256099942544") &&
    !productionAdUnit.startsWith("ca-app-pub-3940256099942544")

android {
    namespace = "com.tobiobobi.dart_progress"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.tobiobobi.dart_progress"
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

    buildFeatures {
        resValues = true
    }

    buildTypes {
        debug {
            manifestPlaceholders["admobAppId"] = sampleAppId
            resValue("string", "admob_interstitial_id", sampleAdUnit)
            resValue("bool", "admob_test_consent", (providers.environmentVariable("ADMOB_TEST_CONSENT").orNull == "true").toString())
        }
        release {
            proguardFiles("proguard-rules.pro")
            manifestPlaceholders["admobAppId"] = if (productionConfigured) productionAppId else sampleAppId
            resValue("string", "admob_interstitial_id", if (productionConfigured) productionAdUnit else "")
            resValue("bool", "admob_test_consent", "false")
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    testImplementation("junit:junit:4.12")
    implementation("androidx.activity:activity:1.8.1")
    implementation("com.android.billingclient:billing:8.0.0")
    implementation("com.google.android.gms:play-services-ads:25.6.0")
    implementation("com.google.android.ump:user-messaging-platform:4.0.0")
    implementation("com.google.mlkit:text-recognition:16.0.1")
}

flutter {
    source = "../.."
}
