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
// file_picker 11 bỏ plugin Kotlin khi chạy AGP 9 (trông vào "built-in Kotlin"),
// nhưng project này đang tắt built-in Kotlin (android.builtInKotlin=false) nên
// mã Kotlin của plugin không được biên dịch -> lỗi "cannot find symbol
// FilePickerPlugin". Tự áp plugin Kotlin cho riêng file_picker.
subprojects {
    if (project.name == "file_picker") {
        pluginManager.withPlugin("com.android.library") {
            pluginManager.apply("org.jetbrains.kotlin.android")
            // Java của plugin dịch ra JVM 17, cho Kotlin dịch ra JVM 17 luôn.
            tasks.withType<org.jetbrains.kotlin.gradle.tasks.KotlinCompile>()
                .configureEach {
                    compilerOptions.jvmTarget.set(
                        org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17,
                    )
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
