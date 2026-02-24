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
    plugins.withId("com.android.library") {
        val androidExtension = extensions.findByName("android") ?: return@withId
        val getNamespace = androidExtension.javaClass.methods.firstOrNull {
            it.name == "getNamespace" && it.parameterCount == 0
        }
        val setNamespace = androidExtension.javaClass.methods.firstOrNull {
            it.name == "setNamespace" && it.parameterCount == 1
        }

        val currentNamespace = getNamespace?.invoke(androidExtension) as? String
        if (!currentNamespace.isNullOrBlank() || setNamespace == null) {
            return@withId
        }

        val manifestFile = project.file("src/main/AndroidManifest.xml")
        val manifestNamespace = manifestFile
            .takeIf { it.exists() }
            ?.readText()
            ?.let { Regex("""package="([^"]+)"""").find(it)?.groupValues?.getOrNull(1) }

        val fallbackNamespace = manifestNamespace ?: "com.compat.${project.name.replace('-', '_')}"
        setNamespace.invoke(androidExtension, fallbackNamespace)
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
