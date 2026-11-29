import java.util.Properties
import java.io.FileInputStream
plugins {
    id("com.android.application")
    id("kotlin-android")
    id("dev.flutter.flutter-gradle-plugin")
}
val signingFile = rootProject.file("key.properties")
val signing = Properties()
if (signingFile.exists()) FileInputStream(signingFile).use { signing.load(it) }
android {
    namespace = "uz.sysone.mizon"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
        isCoreLibraryDesugaringEnabled = true
    }
    kotlinOptions { jvmTarget = JavaVersion.VERSION_17.toString() }
    defaultConfig {
        applicationId = "uz.sysone.mizon"
        minSdk = 24
        targetSdk = flutter.targetSdkVersion
        versionCode = flutter.versionCode
        versionName = flutter.versionName
    }
    signingConfigs {
        create("production") {
            if (signingFile.exists()) {
                keyAlias = signing.getProperty("keyAlias")
                keyPassword = signing.getProperty("keyPassword")
                storeFile = file(signing.getProperty("storeFile"))
                storePassword = signing.getProperty("storePassword")
            }
        }
    }
    flavorDimensions += "distribution"
    productFlavors {
        create("qa") {
            dimension = "distribution"
            applicationIdSuffix = ".qa"
            resValue("string", "app_name", "MIZON QA")
            signingConfig = signingConfigs.getByName("debug")
        }
        create("production") {
            dimension = "distribution"
            resValue("string", "app_name", "MIZON")
            signingConfig = signingConfigs.getByName("production")
        }
    }
    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
        }
    }
}
dependencies {
    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")
    implementation("androidx.appcompat:appcompat:1.7.1")
}
flutter { source = "../.." }
