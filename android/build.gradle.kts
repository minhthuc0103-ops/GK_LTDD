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
// biometric_storage 5.0.1 tự đặt compileSdk 31, nhưng các thư viện AndroidX nó
// dùng yêu cầu >= 34, nên build bị lỗi checkAarMetadata. Ép compileSdk 36 cho
// plugin sau khi nó cấu hình xong. Khối này phải đứng TRƯỚC evaluationDependsOn.
subprojects {
    if (project.name == "biometric_storage") {
        afterEvaluate {
            val android = extensions.getByName("android")
            android.javaClass
                .getMethod("compileSdkVersion", Int::class.javaPrimitiveType)
                .invoke(android, 36)
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
