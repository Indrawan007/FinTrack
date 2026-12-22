allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// AGP 9 (dipakai Flutter 3.50+) menolak modul library yang `compileSdk`-nya
// lebih rendah daripada dependency-nya. Beberapa plugin masih memakai nilai
// lama — mis. flutter_native_splash 2.4.4 di-compile terhadap android-31 —
// sementara versi barunya belum bisa dipakai (bentrok `archive` dengan paket
// `excel`). Semua modul Android disamakan ke compileSdk app.
//
// Memakai refleksi supaya skrip root tidak perlu mendeklarasikan kelas AGP di
// buildscript classpath-nya.
fun forceCompileSdk(extension: Any, sdk: Int) {
    for (methodName in listOf("setCompileSdk", "setCompileSdkVersion")) {
        val method = extension.javaClass.methods.firstOrNull {
            it.name == methodName && it.parameterTypes.size == 1
        } ?: continue
        method.invoke(extension, sdk)
        return
    }
    logger.warn("compileSdk tidak bisa dinaikkan untuk ${extension.javaClass.name}")
}

subprojects {
    afterEvaluate {
        val androidExtension = extensions.findByName("android") ?: return@afterEvaluate
        forceCompileSdk(androidExtension, 36)
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
