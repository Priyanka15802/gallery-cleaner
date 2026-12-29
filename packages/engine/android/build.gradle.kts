group = "app.shuddhify.engine"
version = "1.0-SNAPSHOT"

buildscript {
    val kotlinVersion = "2.4.20"
    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:9.3.1")
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

plugins {
    id("com.android.library")
}

android {
    namespace = "app.shuddhify.engine"

    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    sourceSets {
        getByName("main") {
            java.srcDirs("src/main/kotlin")
        }
    }

    defaultConfig {
        minSdk = 30
        consumerProguardFiles("consumer-rules.pro")
    }
}

// A search that goes on behind other apps needs permissions that Google Play wants declared
// first. So they are only in builds made with `flutter build ... -P searchBehind=true`.
if (providers.gradleProperty("searchBehind").orNull == "true") {
    androidComponents {
        onVariants { it.sources.manifests.addStaticManifestFile("src/behind/AndroidManifest.xml") }
    }
}

kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
    }
}

dependencies {
    // The models are inside these libraries, so nothing is downloaded on the phone.
    implementation("com.google.mlkit:face-detection:16.1.7")
    implementation("com.google.mlkit:text-recognition-devanagari:16.0.1")
    // C43: the second reading of English letters (SecondReading.kt).
    implementation("com.google.mlkit:text-recognition:16.0.1")
    // Runs our own model that finds whole people, on the processor.
    implementation("com.google.ai.edge.litert:litert:2.5.0")
    // The generated bridge runs its slow calls on coroutines.
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.11.0")
}
