plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "app.clubes.clubes"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "app.clubes.clubes"

        // Android 7.0 (API 24), which is Flutter 3.47's own floor. It
        // covers the entry-level Android Go devices that Nigerian students
        // carry, and staying at Flutter's floor avoids pulling a plugin
        // that needs a newer API than the app declares.
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion

        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // Ship arm64-v8a only (the Redmi 13C target). Without this, AGP 9
        // runs the Flutter wrapper CMake configure for every ABI even when
        // the two-phase build script passes -Ptarget-platform=android-arm64,
        // and the unused armeabi-v7a configure has intermittently written
        // zero-filled CMake cache files that abort the build with
        // "[CXX1429] Parse error ... bad character". Aligns with the
        // jniLibs excludes below, which already strip non-arm64 libraries.
        ndk {
            abiFilters.clear()
            // Default is the Redmi 13C target: arm64 only. Set
            // CLUBES_EMULATOR_ABI=1 for a local x86_64 emulator run;
            // release builds never set it.
            if (System.getenv("CLUBES_EMULATOR_ABI") == "1") {
                abiFilters.add("x86_64")
            } else {
                abiFilters.add("arm64-v8a")
            }
        }
    }

    // Nigerian languages are handled by the app's own translation layer, so
    // the APK only ships English resources and stays small.
    androidResources {
        localeFilters += listOf("en")
    }

    buildTypes {
        release {
            // TODO: Replace with a real upload key before shipping.
            signingConfig = signingConfigs.getByName("debug")

            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro",
            )
        }
    }

    // Per-ABI APKs are produced with `flutter build apk --split-per-abi`
    // rather than a `splits { abi { } }` block: the Flutter Gradle plugin
    // already sets `ndk.abiFilters`, and a splits block that disagrees
    // with it fails the configuration outright. Splitting matters here —
    // most low-end Nigerian phones are armeabi-v7a, so the split means
    // they download roughly half the bytes.

    packaging {
        // This APK is built for arm64-v8a only (the Redmi 13C target).
        // A few plugins ship prebuilt JNI libraries for every ABI; without
        // these excludes the APK advertises 32-bit support it cannot honour
        // because libflutter.so and libapp.so are arm64-only.
        jniLibs {
            excludes += if (System.getenv("CLUBES_EMULATOR_ABI") == "1") {
                setOf("lib/armeabi-v7a/**", "lib/x86/**", "lib/arm64-v8a/**")
            } else {
                setOf("lib/armeabi-v7a/**", "lib/x86/**", "lib/x86_64/**")
            }
        }
        resources {
            excludes += "/META-INF/{AL2.0,LGPL2.1}"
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
