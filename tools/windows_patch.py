# Runs only inside the Windows CI workspace. Never committed.
# Notifications (Firebase) do not exist on Windows, so a failure there must
# not stop the app from starting.
import sys

p = "lib/main.dart"
s = open(p, encoding="utf-8").read()
old = "  await Notif.init();\n"
if s.count(old) != 1:
    print("main.dart: Notif.init() line not found (found %d)" % s.count(old))
    sys.exit(1)
s = s.replace(old, "  try {\n    await Notif.init();\n  } catch (_) {}\n")
open(p, "w", encoding="utf-8").write(s)
print("windows patch OK")
