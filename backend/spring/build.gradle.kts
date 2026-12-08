import java.util.zip.ZipFile

plugins {
    java
    id("org.springframework.boot") version "3.5.16"
    id("io.spring.dependency-management") version "1.1.7"
}

group = "com.sablesit"
version = "0.1.0"

java {
    // Java 17 is the language level and the bytecode target. A newer JDK may
    // run the build; the compiled classes still run on 17.
    sourceCompatibility = JavaVersion.VERSION_17
    targetCompatibility = JavaVersion.VERSION_17
}

tasks.withType<JavaCompile> {
    options.release.set(17)
    options.encoding = "UTF-8"
}

repositories {
    mavenCentral()
}

dependencies {
    implementation("org.springframework.boot:spring-boot-starter-web")
    implementation("org.springframework.boot:spring-boot-starter-data-jpa")
    implementation("org.flywaydb:flyway-core")
    runtimeOnly("org.flywaydb:flyway-database-postgresql")
    // H2 file database for development; PostgreSQL for staging/production.
    runtimeOnly("com.h2database:h2")
    runtimeOnly("org.postgresql:postgresql")
    testImplementation("org.springframework.boot:spring-boot-starter-test")
    testRuntimeOnly("org.junit.platform:junit-platform-launcher")
}

tasks.withType<Test> {
    useJUnitPlatform()
    systemProperty("file.encoding", "UTF-8")
}

// ---- admin UI inside the jar ------------------------------------------------------------------
// The React admin UI (../../admin-ui) is served by this jar from /admin. Its built files are committed
// under src/main/resources/static/admin, so a normal build needs no Node. To rebuild the UI from source
// as part of the same build (needs Node 22+ and npm), add -PadminUi=build:
//     ./gradlew bootJar -PadminUi=build
val buildAdminUi by tasks.registering(Exec::class) {
    description = "Builds admin-ui and copies it into src/main/resources/static/admin (only with -PadminUi=build)."
    workingDir = projectDir.resolve("../..")
    commandLine("bash", "scripts/build-admin-ui.sh")
    onlyIf { project.findProperty("adminUi") == "build" }
}
tasks.processResources { dependsOn(buildAdminUi) }

// Whatever way the jar was built, fail if the UI is missing from it or its page points at files that are not there.
val verifyAdminUiInJar by tasks.registering {
    description = "Checks that the boot jar contains the admin UI and every asset its index.html loads."
    val jarFile = tasks.bootJar.flatMap { it.archiveFile }
    inputs.file(jarFile)
    doLast {
        ZipFile(jarFile.get().asFile).use { zip ->
            val prefix = "BOOT-INF/classes/static/admin/"
            val index = zip.getEntry(prefix + "index.html")
                ?: throw GradleException("The jar has no static/admin/index.html: run scripts/build-admin-ui.sh or build with -PadminUi=build")
            val html = zip.getInputStream(index).bufferedReader().readText()
            val refs = Regex("""/admin/(assets/[^"']+)""").findAll(html).map { it.groupValues[1] }.toList()
            if (refs.isEmpty()) throw GradleException("static/admin/index.html in the jar references no assets")
            val missing = refs.filter { zip.getEntry(prefix + it) == null }
            if (missing.isNotEmpty()) throw GradleException("Admin UI files missing from the jar: $missing")
            logger.lifecycle("Admin UI is in the jar: index.html and ${refs.size} asset files")
        }
    }
}
tasks.bootJar { finalizedBy(verifyAdminUiInJar) }
