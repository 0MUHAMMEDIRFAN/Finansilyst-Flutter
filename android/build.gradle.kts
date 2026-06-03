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
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}

subprojects {
    fun configureNamespace() {
        project.extensions.findByType(com.android.build.gradle.BaseExtension::class.java)?.apply {
            if (namespace == null && project.name == "isar_flutter_libs") {
                namespace = "dev.isar.isar_flutter_libs"
            }
        }
    }
    plugins.withId("com.android.library") { configureNamespace() }
    plugins.withId("com.android.application") { configureNamespace() }
}
