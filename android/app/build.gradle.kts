import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

// Firebase plugins are applied only when google-services.json is present
// (the app builds and runs fully without Firebase; see AppConfig.firebaseEnabled).
val hasGoogleServices = file("google-services.json").exists()
if (hasGoogleServices) {
    apply(plugin = "com.google.gms.google-services")
    apply(plugin = "com.google.firebase.crashlytics")
}

// AdMob application id for the manifest placeholder. The real id arrives from
// CI (ADMOB_APP_ID_ANDROID); empty means the SDK never initialises and no ad is
// requested. Google's sample app id is never a fallback.
val admobAppId: String =
    (System.getenv("ADMOB_APP_ID_ANDROID")
        ?: (project.findProperty("ADMOB_APP_ID_ANDROID") as String?))
        ?.trim()
        ?.takeIf { it.startsWith("ca-app-pub-") && !it.startsWith("ca-app-pub-3940256099942544") }
        ?: ""

if (admobAppId.isEmpty()) {
    val admobMessage = listOf(
        "==============================================================",
        "ADMOB: this build has NO AdMob application id.",
        "  Nothing supplied ADMOB_APP_ID_ANDROID (environment or -P).",
        "  The SDK will not initialise, the app shows no ads, and no",
        "  error appears at runtime: it earns nothing and looks fine.",
        "  Set ADMOB_APP_ID_ANDROID to this app's app id from AdMob.",
        "  Pass -PrequireAdmobAppId=true to make this a build failure.",
        "==============================================================",
    ).joinToString("\n")
    if ((project.findProperty("requireAdmobAppId") as String?) == "true") {
        throw GradleException(admobMessage)
    }
    logger.warn(admobMessage)
} else {
    logger.lifecycle("ADMOB: application id $admobAppId")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
if (keystorePropertiesFile.exists()) {
    keystorePropertiesFile.inputStream().use { keystoreProperties.load(it) }
}

android {
    namespace = "com.roidnet.auscitizenshiptest"
    compileSdk = 37
    ndkVersion = flutter.ndkVersion

    lint {
        checkReleaseBuilds = false
    }

    compileOptions {
        isCoreLibraryDesugaringEnabled = true
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.roidnet.auscitizenshiptest"
        // You can update the following values to match your application needs.
        // For more information, see: https://flutter.dev/to/review-gradle-config.
        minSdk = flutter.minSdkVersion
        targetSdk = 36
        // Uses the version code from pubspec.yaml. When using split APKs, 1000 * ABI_VERSION
        // is added automatically by Flutter. (https://developer.android.com/studio/build/configure-apk-splits#configure-APK-versions)
        // You can force using the value of versionCode by specifying the `-P force-version-code-ignoring-abi=true`
        // flag during build.
        versionCode = flutter.versionCode
        versionName = flutter.versionName
        manifestPlaceholders["admobAppId"] = admobAppId
    }

    signingConfigs {
        if (keystorePropertiesFile.exists()) {
            create("release") {
                keyAlias = keystoreProperties["keyAlias"] as String
                keyPassword = keystoreProperties["keyPassword"] as String
                storeFile = file(keystoreProperties["storeFile"] as String)
                storePassword = keystoreProperties["storePassword"] as String
            }
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
            // Release key comes from CI secrets only; falls back to debug signing for test builds.
            signingConfig = if (keystorePropertiesFile.exists()) {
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

dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
}
