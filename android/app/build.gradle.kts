plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("org.jetbrains.kotlin.plugin.compose")
}

android {
    namespace = "cat.sergicastillo.clau"
    compileSdk = 36

    defaultConfig {
        applicationId = "cat.sergicastillo.clau"
        minSdk = 29
        // Google Play demana l'API 36 (Android 16) a les apps noves des de l'agost del 2026.
        targetSdk = 36
        // Cada paquet que es puja a Google Play ha de tenir un versionCode més alt que l'anterior.
        versionCode = 100
        versionName = "1.0"
    }

    signingConfigs {
        // Per instal·lar-la a mà (sense Google Play): totes les versions s'han de signar amb la mateixa clau, o el telèfon
        // no deixa actualitzar-la. Per això la clau és al repositori. Per a Google Play caldria una clau de pujada a part.
        create("clau") {
            storeFile = file("clau-instal.keystore")
            storePassword = "clau-android"
            keyAlias = "clau"
            keyPassword = "clau-android"
        }
        // La clau de pujada a Google Play: és només al Mac d'en Sergi (~/.clau), mai al repositori.
        val upload = File(System.getProperty("user.home"), ".clau/clau-pujada.jks")
        if (upload.exists()) create("pujada") {
            val password = File(upload.parentFile, ".contrasenya").readText().trim()
            storeFile = upload
            storePassword = password
            keyAlias = "pujada"
            keyPassword = password
        }
    }

    buildTypes {
        release {
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")
            // El paquet per a Google Play (`./gradlew bundleRelease`) se signa amb la clau de pujada, que només és al Mac
            // d'en Sergi. L'APK per instal·lar a mà continua signat amb la clau del repositori.
            val bundle = gradle.startParameter.taskNames.any { it.contains("bundle", ignoreCase = true) }
            if (bundle && signingConfigs.findByName("pujada") == null)
                throw GradleException("Falta la clau de pujada a ~/.clau: el paquet per a Google Play només es fa al Mac d'en Sergi.")
            signingConfig = signingConfigs.getByName(if (bundle) "pujada" else "clau")
        }
    }
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    kotlinOptions {
        jvmTarget = "17"
        freeCompilerArgs += listOf("-opt-in=androidx.compose.foundation.ExperimentalFoundationApi", "-opt-in=androidx.compose.foundation.layout.ExperimentalLayoutApi")
    }
    buildFeatures { compose = true; buildConfig = true }
    testOptions {
        unitTests.isIncludeAndroidResources = true
        unitTests.all { it.maxHeapSize = "3g"; it.systemProperty("robolectric.graphicsMode", "NATIVE"); it.systemProperty("roborazzi.test.record", "true")
            it.systemProperty("robolectric.dependency.repo.url", "https://maven-central.storage-download.googleapis.com/maven2/")
            // Les lliçons de què PantallesTest.llicons fa una captura de cada pas: -Pllicons=64,65 o -Pllicons=totes.
            it.systemProperty("clau.llicons", project.findProperty("llicons")?.toString() ?: "") }
    }
}

dependencies {
    val bom = platform("androidx.compose:compose-bom:2024.12.01")
    implementation(bom)
    implementation("androidx.activity:activity-compose:1.9.3")
    // Les compres dels nivells 3, 4 i 5 (Google Play Billing).
    implementation("com.android.billingclient:billing-ktx:8.0.0")
    // La de Google Play porta una versió vella de Fragment, que no deixa demanar el micròfon bé: aquesta la substitueix.
    implementation("androidx.fragment:fragment-ktx:1.8.5")
    implementation("androidx.compose.ui:ui")
    implementation("androidx.compose.foundation:foundation")
    implementation("androidx.compose.material3:material3")
    implementation("androidx.compose.material:material-icons-extended")
    implementation("androidx.lifecycle:lifecycle-runtime-compose:2.8.7")
    testImplementation("junit:junit:4.13.2")
    // Proves a l'ordinador: l'app sencera dibuixada a les mides del Fold, sense emulador.
    testImplementation("org.robolectric:robolectric:4.14.1")
    testImplementation(bom)
    testImplementation("androidx.compose.ui:ui-test-junit4")
    testImplementation("androidx.test:core:1.6.1")
    testImplementation("io.github.takahirom.roborazzi:roborazzi:1.39.0")
    testImplementation("io.github.takahirom.roborazzi:roborazzi-compose:1.39.0")
    debugImplementation("androidx.compose.ui:ui-test-manifest")
}

