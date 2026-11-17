import sys
p = 'android/app/build.gradle.kts'
s = open(p).read()
block = '''    signingConfigs {
        create("release") {
            storeFile = file("zing-release.jks")
            storePassword = System.getenv("KS_PASS")
            keyAlias = "zing"
            keyPassword = System.getenv("KS_PASS")
        }
    }

'''
if '    buildTypes {' not in s or 'signingConfigs.getByName("debug")' not in s:
    sys.exit('build.gradle.kts layout changed')
s = s.replace('    buildTypes {', block + '    buildTypes {', 1)
s = s.replace('signingConfigs.getByName("debug")', 'signingConfigs.getByName("release")')
open(p, 'w').write(s)
