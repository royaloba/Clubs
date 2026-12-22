allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// Force every plugin subproject onto compileSdk 36.
//
// `flutter_plugin_android_lifecycle` (pulled in by file_picker and others)
// requires compileSdk 36, and a plugin that pins a lower one fails the
// AAR metadata check with a message that does not name the culprit.
//
// This is done reflectively because the setter moved between the AGP
// DSLs: `compileSdkVersion(Int)` on the old BaseExtension, and
// `compileSdk` on the new CommonExtension. Reflection survives both
// without a deprecation warning or a smart-cast error.
subprojects {
    afterEvaluate {
        extensions.findByName("android")?.let { ext ->
            val setter = ext.javaClass.methods.firstOrNull {
                it.name == "compileSdkVersion" &&
                    it.parameterCount == 1 &&
                    it.parameterTypes[0] == Int::class.javaPrimitiveType
            }
            setter?.invoke(ext, 36)
        }
    }
}

// The Android build writes hundreds of small intermediates (CMake caches,
// R-class jars, .so copies). Under heavy build IO, freshly-written files in
// the user profile — "3D Objects" is a Windows known folder with special
// indexer treatment — were observed being written as zero-filled or locked
// (AccessDeniedException) by whatever scans new files on this machine, at
// a rate of roughly one corrupt file per build. Parking the build tree
// outside the user profile avoids that treatment entirely. Override with
// the CLUBES_BUILD_DIR environment variable if C: space is tight.
val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir(System.getenv("CLUBES_BUILD_DIR") ?: "C:/clubes-build")
        .get()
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
