import java.io.File
import java.util.Properties

plugins {
    id("com.android.application")
    // The Flutter Gradle Plugin must be applied after the Android and Kotlin Gradle plugins.
    id("dev.flutter.flutter-gradle-plugin")
    // Applied last so it sees the final minSdk/abiFilters from the block below.
    id("com.chaquo.python")
}

val productionSigningPropertiesFile =
    System.getenv("DOMARK_SIGNING_PROPERTIES")
        ?.takeIf(String::isNotBlank)
        ?.let(::File)
        ?: rootProject.file("key.properties")
val productionSigningProperties = Properties().apply {
    if (productionSigningPropertiesFile.isFile) {
        productionSigningPropertiesFile.inputStream().use(::load)
    }
}
val requiredProductionSigningProperties =
    listOf("storeFile", "storePassword", "keyAlias", "keyPassword")
val missingProductionSigningProperties = requiredProductionSigningProperties.filter {
    productionSigningProperties.getProperty(it).isNullOrBlank()
}
val productionKeystorePath = productionSigningProperties.getProperty("storeFile")
val productionSigningConfigured =
    missingProductionSigningProperties.isEmpty() &&
        productionKeystorePath != null &&
        File(productionKeystorePath).let { it.isAbsolute && it.isFile }

val verifyProductionSigning = tasks.register("verifyProductionSigning") {
    group = "verification"
    description = "Memastikan signing release production memakai keystore lokal."
    doLast {
        check(productionSigningPropertiesFile.isFile) {
            "File konfigurasi signing tidak ditemukan. Atur DOMARK_SIGNING_PROPERTIES " +
                "atau sediakan android/key.properties lokal."
        }
        check(missingProductionSigningProperties.isEmpty()) {
            "Properti signing belum lengkap: " +
                missingProductionSigningProperties.joinToString(", ")
        }
        val keystorePath = productionKeystorePath.orEmpty()
        check(File(keystorePath).isAbsolute) {
            "storeFile harus menunjuk ke path absolut di luar repository."
        }
        val keystoreFile = File(keystorePath).canonicalFile
        val repositoryRoot = rootProject.projectDir.parentFile.canonicalFile.toPath()
        check(!keystoreFile.toPath().startsWith(repositoryRoot)) {
            "Keystore production harus disimpan di luar repository."
        }
        check(keystoreFile.isFile) {
            "File keystore pada path lokal yang dikonfigurasi tidak ditemukan."
        }
    }
}

tasks.configureEach {
    if (name == "packageProductionRelease" || name == "bundleProductionRelease") {
        dependsOn(verifyProductionSigning)
    }
}

android {
    namespace = "com.domark.domark"
    compileSdk = flutter.compileSdkVersion
    // Flutter's Gradle plugin injects this onto the android extension itself
    // (FlutterExtension.kt), so the NDK must be installed even though Chaquopy
    // ships pre-compiled native libs and this spike compiles no C/C++.
    ndkVersion = flutter.ndkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        applicationId = "com.domark.domark"
        // Chaquopy 17 requires minSdk >= 24 (was >= 21 in Chaquopy 13).
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        // ABI default production. Flutter Gradle Plugin otherwise injects
        // its default platform list, which would re-add armeabi-v7a.
        ndk {
            abiFilters += listOf("arm64-v8a")
        }
    }

    // DoMark.apk is downloaded directly, so its size is the download. Compressed
    // native libraries more than halve it. Android then extracts them at install,
    // which also lets an x86_64 emulator run the arm64 build.
    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }

    flavorDimensions += "distribution"

    signingConfigs {
        create("production") {
            if (productionSigningConfigured) {
                storeFile = File(productionKeystorePath!!)
                storePassword = productionSigningProperties.getProperty("storePassword")
                keyAlias = productionSigningProperties.getProperty("keyAlias")
                keyPassword = productionSigningProperties.getProperty("keyPassword")
            }
        }
    }

    productFlavors {
        create("development") {
            dimension = "distribution"
            signingConfig = signingConfigs.getByName("debug")
            ndk {
                abiFilters.clear()
                abiFilters += listOf("armeabi-v7a", "arm64-v8a", "x86_64")
            }
        }

        create("production") {
            dimension = "distribution"
            if (productionSigningConfigured) {
                signingConfig = signingConfigs.getByName("production")
            }
            // x86_64 would add about 42 MB only for emulators and a few Chromebooks.
            ndk {
                abiFilters.clear()
                abiFilters += listOf("arm64-v8a")
            }
        }

        create("validation") {
            dimension = "distribution"
            applicationIdSuffix = ".validation.keystore.lifecycle"
            signingConfig = signingConfigs.getByName("debug")
            ndk {
                abiFilters.clear()
                abiFilters += listOf("arm64-v8a")
            }
        }

        create("validationBackupRestore") {
            dimension = "distribution"
            applicationIdSuffix = ".validation.keystore.backuprestore"
            signingConfig = signingConfigs.getByName("debug")
            ndk {
                abiFilters.clear()
                abiFilters += listOf("arm64-v8a")
            }
        }
    }

    buildTypes {
        release {
            // Signing ditentukan per flavor agar production tidak memakai debug key.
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

// Flavor validation membutuhkan integration_test saat runtime untuk hasil tes.
dependencies {
    // Pemeriksaan pembaruan harian (UpdateWorker).
    implementation("androidx.work:work-runtime-ktx:2.10.1")
    add("validationImplementation", project(":integration_test"))
    add("validationImplementation", "com.google.guava:guava:28.1-android")
    add("validationBackupRestoreImplementation", project(":integration_test"))
    add("validationBackupRestoreImplementation", "com.google.guava:guava:28.1-android")
}

// FASE 0 spike - Chaquopy DSL (Chaquopy 17 top-level `chaquopy { defaultConfig { } }`).
// Python 3.11 is the newest version that still supports the armeabi-v7a ABI that
// ARCHITECTURE.md section 7 requires.
chaquopy {
    defaultConfig {
        version = "3.11"
        // Chaquopy 17 requires a build-machine Python matching the app's version.
        buildPython("C:/Users/LENOVO/AppData/Local/Programs/Python/Python311/python.exe")

        pip {
            // Fully offline wheel mirror. The connection to pypi.org and the
            // Chaquopy CDN is unreliable on this machine: pip's downloader
            // hangs on connections that stay ESTABLISHED while transferring
            // zero bytes, with no timeout to break out of it. `--no-index`
            // disables the remote indexes entirely so pip resolves everything
            // from the local mirror and never touches the network. This is the
            // documented Chaquopy approach for an unreliable pip repository,
            // and it also makes the build reproducible.
            // android/wheels holds every wheel for all three ABIs plus the
            // pure-Python dependencies, so add new deps there too.
            options("--no-index", "--find-links", "../wheels")

            // SPEC.md section 2.1 - core converters
            install("python-docx")
            install("python-pptx")
            install("openpyxl")
            // FASE 0 verdict: PyMuPDF has no Android wheel and pdfplumber has
            // no x86_64 wheel, so neither can ship alongside the three ABIs
            // required by ARCHITECTURE.md section 7. pypdf is the PDF engine:
            // pure Python, and verified to satisfy both paths of SPEC.md 3.4
            // (reader.outline for the outline-first route, plus
            // extract_text(visitor_text=...) font sizes for the fallback).
            install("pypdf")
        }
    }
}
