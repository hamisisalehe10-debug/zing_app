# Runs in CI after "Patch Android": wires Firebase Cloud Messaging into the generated android/ project.
import glob, os, re, shutil, sys
GS = 'android_patch/google-services.json'
if not os.path.exists(GS):
    print('firebase_patch: android_patch/google-services.json missing -> push disabled in this build')
    sys.exit(0)
A = 'android'
shutil.copy(GS, A + '/app/google-services.json')

# 1) manifest: permission + default icon/colour/channel
m = A + '/app/src/main/AndroidManifest.xml'
s = open(m).read()
if 'POST_NOTIFICATIONS' not in s:
    s = s.replace('<application', '<uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>\n    <application', 1)
if 'default_notification_icon' not in s:
    meta = ('\n        <meta-data android:name="com.google.firebase.messaging.default_notification_icon" android:resource="@drawable/ic_stat_zing"/>'
            '\n        <meta-data android:name="com.google.firebase.messaging.default_notification_color" android:resource="@color/zing_notif"/>'
            '\n        <meta-data android:name="com.google.firebase.messaging.default_notification_channel_id" android:value="zing_default"/>')
    s = re.sub(r'(<application[^>]*>)', lambda mo: mo.group(1) + meta, s, count=1)
open(m, 'w').write(s)

# 2) resources: white status-bar icon + colour
os.makedirs(A + '/app/src/main/res/drawable', exist_ok=True)
os.makedirs(A + '/app/src/main/res/values', exist_ok=True)
open(A + '/app/src/main/res/drawable/ic_stat_zing.xml', 'w').write(
    '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24">'
    '<path android:fillColor="#FFFFFF" android:pathData="M13,2 L5,14 L11,14 L10,22 L19,9 L13,9 Z"/></vector>')
open(A + '/app/src/main/res/values/zing_colors.xml', 'w').write(
    '<?xml version="1.0" encoding="utf-8"?><resources><color name="zing_notif">#08C49A</color></resources>')

# 3) MainActivity: create the high-importance channel the server uses
for f in glob.glob(A + '/app/src/main/**/MainActivity.kt', recursive=True):
    pkg = re.search(r'^package\s+[\w.]+', open(f).read(), re.M).group(0)
    open(f, 'w').write(pkg + '''

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val ch = NotificationChannel("zing_default", "Zing", NotificationManager.IMPORTANCE_HIGH)
            ch.description = "New lessons and reminders"
            getSystemService(NotificationManager::class.java).createNotificationChannel(ch)
        }
    }
}
''')

# 4) gradle: google-services plugin (Kotlin DSL, Groovy, or legacy buildscript)
VER = '4.4.2'
def patch(path, fn):
    if os.path.exists(path):
        t = open(path).read()
        if 'com.google.gms' in t:
            return True
        n = fn(t)
        if n != t:
            open(path, 'w').write(n); return True
    return False
done_settings = (
    patch(A + '/settings.gradle.kts', lambda t: re.sub(r'(id\("com\.android\.application"\)[^\n]*\n)', r'\1    id("com.google.gms.google-services") version "%s" apply false\n' % VER, t, count=1)) or
    patch(A + '/settings.gradle', lambda t: re.sub(r'(id\s+"com\.android\.application"[^\n]*\n)', r'\1    id "com.google.gms.google-services" version "%s" apply false\n' % VER, t, count=1)))
done_app = (
    patch(A + '/app/build.gradle.kts', lambda t: re.sub(r'(id\("com\.android\.application"\)\n)', r'\1    id("com.google.gms.google-services")\n', t, count=1)) or
    patch(A + '/app/build.gradle', lambda t: re.sub(r'(id\s+"com\.android\.application"\n)', r'\1    id "com.google.gms.google-services"\n', t, count=1)))
if not (done_settings and done_app):
    # legacy layout: classpath + apply plugin
    patch(A + '/build.gradle', lambda t: re.sub(r'(dependencies\s*\{)', r"\1\n        classpath 'com.google.gms:google-services:%s'" % VER, t, count=1))
    p = A + '/app/build.gradle'
    if os.path.exists(p):
        t = open(p).read()
        if 'com.google.gms' not in t:
            open(p, 'a').write("\napply plugin: 'com.google.gms.google-services'\n")
print('firebase_patch: done (settings=%s app=%s)' % (done_settings, done_app))
