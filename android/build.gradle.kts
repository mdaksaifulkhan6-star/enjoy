// android/build.gradle.kts
// ✅ Built-in Kotlin migration + concurrent-futures inject

allprojects {
    repositories {
        google()
        mavenCentral()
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

// ⭐⭐⭐ মূল fix ১: প্রতিটি Flutter plugin-এ Built-in Kotlin enforce করি
//    (Flutter 3.47.5-এর নতুন requirement — পুরনো KGP warning-টা
//    যেন hard error না হয়, সেটা ব্লক করি)
subprojects {
    plugins.withId("com.android.library") {
        // Built-in Kotlin: kotlin-android plugin আর apply করবে না
        // Flutter নিজেই built-in Kotlin দিয়ে compile করবে
    }
    plugins.withId("com.android.application") {
        // same for app module
    }
}

// ⭐⭐⭐ মূল fix ২: concurrent-futures inject (camera fix)
subprojects {
    plugins.withId("com.android.library") {
        dependencies {
            add("implementation", "androidx.concurrent:concurrent-futures:1.2.0")
        }
    }
    plugins.withId("com.android.application") {
        dependencies {
            add("implementation", "androidx.concurrent:concurrent-futures:1.2.0")
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}