allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

// A safe optional output location avoids Windows batch parsing of an ampersand
// in an inherited workspace path. Normal builds preserve Flutter's default.
val newBuildDir: Directory =
    System.getenv("JIMMY_WAX_BUILD_DIR")
        ?.takeIf { it.isNotBlank() }
        ?.let { rootProject.layout.dir(providers.provider { rootProject.file(it) }).get() }
        ?: rootProject.layout.buildDirectory
            .dir("../../build")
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
