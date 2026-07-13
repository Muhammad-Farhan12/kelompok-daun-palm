allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

// INI OBAT UNTUK MEMAKSA FILE PICKER KE SDK 36
// Pakai afterEvaluate karena android/build.gradle file_picker sendiri set
// compileSdk 34 di dalam blok android {} miliknya SENDIRI, yang jalan
// SETELAH withPlugin("com.android.library") fire (langsung saat baris
// "apply plugin" dieksekusi) - jadi override lama selalu ketimpa balik ke 34.
// HARUS didaftarkan SEBELUM blok evaluationDependsOn(":app") di bawah ini,
// karena evaluationDependsOn memaksa evaluasi subproject lebih awal (eager,
// termasuk cascade ke :file_picker lewat project dependency), jadi kalau
// afterEvaluate ini didaftarkan setelahnya, project itu bisa sudah selesai
// dievaluasi duluan -> "Cannot run Project.afterEvaluate() when the project
// is already evaluated".
subprojects {
    afterEvaluate {
        extensions.findByType<com.android.build.gradle.LibraryExtension>()?.let {
            it.compileSdk = 36
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}