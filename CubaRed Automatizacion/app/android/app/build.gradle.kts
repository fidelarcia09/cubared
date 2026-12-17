import java.util.Properties
import com.android.build.api.dsl.ApplicationExtension
import org.jetbrains.kotlin.gradle.dsl.JvmTarget

plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
    id("dev.flutter.flutter-gradle-plugin")
}

val localProperties = Properties()
val localPropertiesFile = rootProject.file("local.properties")
if (localPropertiesFile.exists()) localPropertiesFile.inputStream().use { localProperties.load(it) }
val supabaseUrl = providers.gradleProperty("SUPABASE_URL").orElse(localProperties.getProperty("SUPABASE_URL") ?: "https://auocjrjxauoeyrbrmxhy.supabase.co").get()
val supabaseAnonKey = providers.gradleProperty("SUPABASE_ANON_KEY").orElse(localProperties.getProperty("SUPABASE_ANON_KEY") ?: "sb_publishable_4erIFajLhkb8T0iRuNFhxw__o8h8jjQ").get()

extensions.configure<ApplicationExtension>("android") {
    namespace = "com.cubared.automatizacion"
    compileSdk = flutter.compileSdkVersion
    ndkVersion = flutter.ndkVersion
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }
    defaultConfig {
        applicationId = "com.cubared.automatizacion"
        minSdk = 23
        targetSdk = flutter.targetSdkVersion
        versionCode = 1
        versionName = "0.1.0"
        buildConfigField("String", "SUPABASE_URL", "\"$supabaseUrl\"")
        buildConfigField("String", "SUPABASE_ANON_KEY", "\"$supabaseAnonKey\"")
    }
    buildFeatures { buildConfig = true }
    buildTypes {
        getByName("release") {
            // Internal sideload build: sign the release APK so Android can install it.
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_17)
    }
}

flutter { source = "../.." }

dependencies {
    implementation("androidx.work:work-runtime-ktx:2.10.0")
    implementation("androidx.security:security-crypto:1.1.0-alpha06")
    implementation("com.google.errorprone:error_prone_annotations:2.36.0")
    implementation("com.google.code.findbugs:jsr305:3.0.2")
    testImplementation("junit:junit:4.13.2")
}
