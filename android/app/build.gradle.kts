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
    // apply(plugin = "com.google.gms.google-services")  // no Firebase in this app
    // apply(plugin = "com.google.firebase.crashlytics")  // no Firebase in this app
}

// AdMob application id for the manifest placeholder. The real id arrives from
// CI (ADMOB_APP_ID_ANDROID). When nothing supplies one, this falls back to
// Google's test app id: a missing or empty
// com.google.android.gms.ads.APPLICATION_ID is not "ads off", it is a startup
// crash in the SDK's init provider. The test publisher is safe because
// AdConfig refuses to request an ad on it, so a build with no real id shows
// no ads at all.
val admobAppId: String =
    (System.getenv("ADMOB_APP_ID_ANDROID")
        ?: (project.findProperty("ADMOB_APP_ID_ANDROID") as String?))
        ?.trim()
        ?.takeIf { it.startsWith("ca-app-pub-") && !it.startsWith("ca-app-pub-3940256099942544") }
        ?: run {
                // Conditional on purpose. Twenty-five apps in this fleet have no AdMob record
                // yet, so a missing id there would stop every build of every variant with nothing
                // to put in its place; the test publisher is what lets those apps build at all.
                // Where the repo carries its own id the fallback is gone and a missing id throws.
                // Google's test publisher is only ever a debug or proof fallback. A release
                // build that resolves to it ships test ads, earns nothing and looks fine, so
                // it fails here unless the build explicitly opts in. Pass -PallowTestAdmob=true
                // (or ALLOW_TEST_ADMOB=true) to say out loud that this is a proof build.
                val allowTest = (project.findProperty("allowTestAdmob") as String?) == "true" ||
                    System.getenv("ALLOW_TEST_ADMOB") == "true"
                val wantsRelease = gradle.startParameter.taskNames.any { it.contains("Release", ignoreCase = true) } ||
                    System.getenv("ADMOB_RELEASE") == "true"
                if (wantsRelease && !allowTest) {
                    throw GradleException(
                        "ADMOB_APP_ID_ANDROID resolved to Google's test publisher for a release build. " +
                            "Inject the app's real AdMob application id, or pass -PallowTestAdmob=true " +
                            "for a deliberate proof build."
                    )
                }
                "ca-app-pub-3940256099942544~3347511713"
            }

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
