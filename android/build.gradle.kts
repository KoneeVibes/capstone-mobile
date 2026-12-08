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
// Plugin subprojects ship their own (older) compileSdk; flutter_plugin_android_lifecycle
// requires consumers at 36+. Force every Android subproject up to the app's level.
// Reflection keeps this working across AGP DSL changes.
subprojects {
    afterEvaluate {
        val ext = extensions.findByName("android")
        if (ext != null) {
            try {
                val cur = ext.javaClass.methods
                    .first { it.name == "getCompileSdk" }
                    .invoke(ext) as? Int
                if (cur == null || cur < 36) {
                    ext.javaClass.methods
                        .first { it.name == "setCompileSdk" && it.parameterCount == 1 }
                        .invoke(ext, 36)
                }
            } catch (e: Exception) {
                println("compileSdk override skipped for $name: ${e.message}")
            }
        }
    }
}

subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
