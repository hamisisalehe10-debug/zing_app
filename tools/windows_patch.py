# Runs only inside the Windows CI workspace. Never committed.
import os, re, sys

def read(p):
    return open(p, encoding="utf-8").read()

def write(p, s):
    open(p, "w", encoding="utf-8").write(s)

def swap(s, old, new, what, p):
    if s.count(old) != 1:
        print("%s: %s not found (found %d)" % (p, what, s.count(old)))
        sys.exit(1)
    return s.replace(old, new)

# 1. main.dart: notifications must not stop the app; phone-width column on wide screens
p = "lib/main.dart"
s = read(p)
s = swap(s, "  await Notif.init();\n", "  try {\n    await Notif.init();\n  } catch (_) {}\n", "Notif.init()", p)
s = swap(s, "child: SeasonalOverlay(child: child ?? const SizedBox.shrink()),",
         "child: _DeskFrame(child: SeasonalOverlay(child: child ?? const SizedBox.shrink())),", "SeasonalOverlay line", p)
s += """

class _DeskFrame extends StatelessWidget {
  final Widget child;
  const _DeskFrame({required this.child});
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    if (mq.size.width <= 700) return child;
    return ColoredBox(
        color: const Color(0xFFE9EEF5),
        child: Center(
            child: ClipRect(
                child: SizedBox(
                    width: 520,
                    child: MediaQuery(
                        data: mq.copyWith(size: Size(520, mq.size.height)),
                        child: child)))));
  }
}
"""
write(p, s)

# 2. every screen that shows lessons: same code, Windows WebView2 underneath
n = 0
for root, _, files in os.walk("lib"):
    for f in files:
        if not f.endswith(".dart"):
            continue
        fp = os.path.join(root, f)
        t = read(fp)
        o = t
        t = t.replace("package:webview_flutter/webview_flutter.dart", "package:webview_all/webview_all.dart")
        t = re.sub(r"^import 'package:webview_flutter_(android|wkwebview)/[^']+';\n", "", t, flags=re.M)
        if t != o:
            write(fp, t); n += 1
print("webview imports changed in %d files" % n)

# 3. video: drop the Android-only full-screen code (the video still plays in its frame)
p = "lib/zing_video.dart"
t = read(p)
a = t.find("      final p = c.platform;\n")
b = t.find("      await c.loadHtmlString(_html(u));", a)
if a < 0 or b < 0:
    print("zing_video.dart: Android block not found"); sys.exit(1)
write(p, t[:a] + t[b:])
print("windows patch OK")
