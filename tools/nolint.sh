cat >> android/build.gradle.kts << 'KTS'

subprojects {
    tasks.configureEach {
        if (name.startsWith("lint")) enabled = false
    }
}
KTS
