buildscript {
    val kotlinVersion = "1.7.20"  // Use a stable Kotlin version compatible with your project

    repositories {
        google()
        mavenCentral()
    }

    dependencies {
        classpath("com.android.tools.build:gradle:7.4.1") // Latest stable AGP
        classpath("org.jetbrains.kotlin:kotlin-gradle-plugin:$kotlinVersion")
    }
}

allprojects {
    repositories {
        google()
        mavenCentral()
    }

    // Add dependency resolution strategy here
    configurations.all {
        resolutionStrategy.eachDependency {
            if (requested.group == "androidx.camera" && requested.name.startsWith("camera-")) {
                useVersion("1.1.0")
                because("Force stable CameraX version to avoid RC")
            }
            if (requested.group == "androidx.concurrent") {
                useVersion("1.1.0")
                because("Ensure stable concurrent-futures version presence")
            }
        }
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
