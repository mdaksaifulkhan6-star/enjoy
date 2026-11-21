
import org.gradle.api.file.Directory
import org.gradle.api.tasks.Delete

allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory.dir("../../build").get()

rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory =
        newBuildDir.dir(project.name)

    project.layout.buildDirectory.value(newSubprojectBuildDir)
}

subprojects {
    project.evaluationDependsOn(":app")
}

fun org.gradle.api.Project.forceAndroidCompileSdk36() {
    val androidExt = extensions.findByName("android") ?: return

    val setter = androidExt.javaClass.methods.firstOrNull { method ->
        (method.name == "setCompileSdk" ||
         method.name == "setCompileSdkVersion") &&
        method.parameterCount == 1 &&
        method.parameterTypes[0] == Integer.TYPE
    }

    if (setter != null) {
        runCatching {
            setter.invoke(androidExt, 36)
        }.onFailure {
            logger.warn("Could not set compileSdk 36 for $name: ${it.message}")
        }
    } else {
        logger.warn("No compileSdk setter found for $name")
    }
}

subprojects {
    plugins.withId("com.android.library") {
        forceAndroidCompileSdk36()
    }

    plugins.withId("com.android.application") {
        forceAndroidCompileSdk36()
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
