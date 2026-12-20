import com.android.build.api.dsl.ApplicationExtension
import org.jetbrains.kotlin.gradle.dsl.JvmTarget
import java.io.FileInputStream
import java.net.URI
import java.util.Properties

/**
 * Generates `res/xml/network_security_config.xml` for the release variant from the
 * API domain + CA SPKI pins resolved at configuration time.
 *
 * AGP 9 refuses `Provider<Directory>` values in the AndroidSourceSet API, so the output
 * is wired through the Variant API (`SourceDirectories.addGeneratedSourceDirectory`)
 * instead — that also carries the task dependency into `mergeReleaseResources`
 * automatically, which the old `tasks.configureEach { dependsOn(...) }` hack had to fake.
 */
abstract class GenerateNetworkSecurityConfigTask : DefaultTask() {
    @get:Input
    abstract val apiDomain: Property<String>

    @get:Input
    abstract val spkiPins: ListProperty<String>

    @get:Input
    abstract val pinExpiration: Property<String>

    @get:OutputDirectory
    abstract val outputDir: DirectoryProperty

    @TaskAction
    fun generate() {
        val domain = apiDomain.get()
        val pins = spkiPins.get()
        val expiration = pinExpiration.get()

        if (domain.isBlank() || domain.equals("api.example.com", ignoreCase = true)) {
            throw GradleException(
                "Release builds require -PAPI_DOMAIN=<your-api-host> (or API_DOMAIN env var). " +
                    "Placeholder or empty domains are rejected."
            )
        }
        if (pins.size < 2) {
            throw GradleException(
                "Release builds require at least two CA SPKI pins via -PSPKI_PINS=sha256/...,sha256/... " +
                    "(or SPKI_PIN_PRIMARY + SPKI_PIN_BACKUP) to allow safe rotation."
            )
        }

        val xmlDir = outputDir.get().asFile.resolve("xml")
        xmlDir.mkdirs()
        val pinLines = pins.joinToString("\n") { pin ->
            val digest = pin.removePrefix("sha256/")
            "            <pin digest=\"SHA-256\">$digest</pin>"
        }
        val xmlContent = """
            <?xml version="1.0" encoding="utf-8"?>
            <network-security-config>
                <base-config cleartextTrafficPermitted="false">
                    <trust-anchors>
                        <certificates src="system" />
                    </trust-anchors>
                </base-config>
                <domain-config cleartextTrafficPermitted="false">
                    <domain includeSubdomains="false">$domain</domain>
                    <pin-set expiration="$expiration">
            $pinLines
                    </pin-set>
                </domain-config>
            </network-security-config>
        """.trimIndent() + "\n"
        xmlDir.resolve("network_security_config.xml").writeText(xmlContent)
    }
}

plugins {
    id("com.android.application")
    // AGP 9 uses the new ApplicationExtension DSL and Kotlin compilerOptions;
    // do not apply the legacy kotlin-android plugin here.
    id("dev.flutter.flutter-gradle-plugin")
}

val keystoreProperties = Properties()
val keystorePropertiesFile = rootProject.file("key.properties")
val hasCustomKeystore = keystorePropertiesFile.exists()
if (hasCustomKeystore) {
    FileInputStream(keystorePropertiesFile).use { keystoreProperties.load(it) }
}

fun resolveBuildParam(name: String): String {
    val prop = (project.findProperty(name) as? String)?.trim()
    if (!prop.isNullOrEmpty()) return prop
    val env = System.getenv(name)?.trim()
    if (!env.isNullOrEmpty()) return env
    return ""
}

fun extractHostFromUrl(rawUrl: String): String {
    if (rawUrl.isBlank()) return ""
    return try {
        val uri = URI(rawUrl)
        uri.host?.trim().orEmpty()
    } catch (_: Exception) {
        ""
    }
}

val resolvedApiDomain: String = run {
    val direct = resolveBuildParam("API_DOMAIN")
    if (direct.isNotEmpty()) direct else extractHostFromUrl(resolveBuildParam("API_BASE_URL"))
}

val resolvedSpkiPins: List<String> = run {
    val csv = resolveBuildParam("SPKI_PINS")
    val rawList = if (csv.isNotEmpty()) {
        csv.split(",")
    } else {
        listOf(resolveBuildParam("SPKI_PIN_PRIMARY"), resolveBuildParam("SPKI_PIN_BACKUP"))
    }
    rawList.map { it.trim() }
        .filter { it.isNotEmpty() }
        .map { if (it.startsWith("sha256/")) it else "sha256/$it" }
        .distinct()
}

val resolvedPinExpiration: String = resolveBuildParam("SPKI_PIN_EXPIRATION").ifEmpty { "2028-06-01" }

fun escapeBuildConfigString(value: String): String =
    "\"" + value.replace("\\", "\\\\").replace("\"", "\\\"") + "\""

extensions.configure<ApplicationExtension> {
    namespace = "com.persiaping.app"
    compileSdk = 36

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_21
        targetCompatibility = JavaVersion.VERSION_21
    }

    buildFeatures {
        buildConfig = true
    }

    defaultConfig {
        applicationId = "com.persiaping.app"
        minSdk = 24
        targetSdk = 35
        versionCode = flutter.versionCode
        versionName = flutter.versionName

        buildConfigField("String", "API_DOMAIN", escapeBuildConfigString(resolvedApiDomain))
        buildConfigField(
            "String",
            "SPKI_PINS",
            escapeBuildConfigString(resolvedSpkiPins.joinToString(","))
        )
    }

    signingConfigs {
        if (hasCustomKeystore) {
            create("persiaKeystore") {
                val storePass = keystoreProperties.getProperty("storePassword") ?: ""
                keyAlias = keystoreProperties.getProperty("keyAlias") ?: "persiaping"
                keyPassword = keystoreProperties.getProperty("keyPassword") ?: storePass
                storePassword = storePass
                storeFile = file(
                    keystoreProperties.getProperty("storeFile") ?: "persiaping-release.jks"
                )
            }
        }
    }

    buildTypes {
        getByName("debug") {
            if (hasCustomKeystore) {
                signingConfig = signingConfigs.getByName("persiaKeystore")
            }
            isMinifyEnabled = false
            isShrinkResources = false
        }
        getByName("release") {
            signingConfig = if (hasCustomKeystore) {
                signingConfigs.getByName("persiaKeystore")
            } else {
                signingConfigs.getByName("debug")
            }
            isMinifyEnabled = true
            isShrinkResources = true
            proguardFiles(
                getDefaultProguardFile("proguard-android-optimize.txt"),
                "proguard-rules.pro"
            )
        }
    }

    packaging {
        jniLibs {
            useLegacyPackaging = true
        }
    }
}

kotlin {
    compilerOptions {
        jvmTarget.set(JvmTarget.JVM_21)
    }
}

flutter {
    source = "../.."
}

val verifyLibboxAar = tasks.register("verifyLibboxAar") {
    doLast {
        val libboxFile = file("libs/libbox.aar")
        if (!libboxFile.exists() || libboxFile.length() == 0L) {
            throw GradleException(
                "Missing required sing-box core at ${libboxFile.absolutePath}. " +
                    "Build it from SagerNet/sing-box v1.11.15 using flutter_app/scripts/build_libbox.sh " +
                    "(or let the GitHub Actions build-libbox job produce it)."
            )
        }
    }
}

val generateReleaseNetworkSecurityConfig =
    tasks.register<GenerateNetworkSecurityConfigTask>("generateReleaseNetworkSecurityConfig") {
        apiDomain.set(resolvedApiDomain)
        spkiPins.set(resolvedSpkiPins)
        pinExpiration.set(resolvedPinExpiration)
    }

androidComponents {
    onVariants(selector().withBuildType("release")) { variant ->
        variant.sources.res?.addGeneratedSourceDirectory(
            generateReleaseNetworkSecurityConfig,
            GenerateNetworkSecurityConfigTask::outputDir
        )
    }
}

tasks.named("preBuild") {
    dependsOn(verifyLibboxAar)
}

dependencies {
    implementation(fileTree(mapOf("dir" to "libs", "include" to listOf("*.aar", "*.jar"))))
    implementation("com.squareup.okhttp3:okhttp:4.12.0")
    implementation("com.google.android.play:integrity:1.4.0")
    implementation("org.jetbrains.kotlinx:kotlinx-coroutines-android:1.9.0")
}
