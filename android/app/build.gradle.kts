plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
}

android {
    namespace = "com.arjun.tickbook"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        // TODO: Specify your own unique Application ID (https://developer.android.com/studio/build/application-id.html).
        applicationId = "com.arjun.tickbook"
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

    buildTypes {
        release {
            // TODO: Add your own signing config for the release build.
            // Signing with the debug keys for now, so `flutter run --release` works.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

base {
    archivesName.set("tickbook-v${flutter.versionName}")
}

listOf("Debug", "Profile", "Release").forEach { buildType ->
    val modeDirName = buildType.lowercase()
    tasks.matching { it.name == "assemble$buildType" }.configureEach {
        val apkSourceDir = layout.buildDirectory.dir("outputs/apk/$modeDirName")
        val flutterApkDir = layout.buildDirectory.dir("outputs/flutter-apk")
        doLast {
            val srcDir = apkSourceDir.get().asFile
            val dstDir = flutterApkDir.get().asFile
            dstDir.mkdirs()
            srcDir.listFiles { file -> file.extension == "apk" }?.forEach { apkFile ->
                apkFile.copyTo(File(dstDir, apkFile.name), overwrite = true)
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
