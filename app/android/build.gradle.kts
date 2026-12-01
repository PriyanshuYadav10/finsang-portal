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
// Some plugins are still compiled against an older Android API than their own dependencies require.
subprojects {
    afterEvaluate {
        val android = extensions.findByName("android")
        if (android is com.android.build.gradle.BaseExtension) {
            android.compileSdkVersion(36)
        }
    }
}
// Android's release-time "lint vital" check crashes on some machines (JDK 17: NoSuchMethodError List.removeLast)
// while reading plugin sources. It only reports problems, so it is switched off for every module.
subprojects {
    tasks.configureEach {
        if (name.startsWith("lintVital") || name == "lintVitalRelease") enabled = false
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
