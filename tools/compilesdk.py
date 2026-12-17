import glob, os, re
root = os.path.join(os.environ.get('PUB_CACHE', os.path.expanduser('~/.pub-cache')), 'hosted', 'pub.dev')
TARGET = 36
pat = re.compile(r'(compileSdk(?:Version)?)(\s*=\s*|\s*\(\s*|\s+)(\d+)')
n = 0
for f in glob.glob(root + '/*/android/build.gradle*'):
    s = open(f).read()
    def fix(m):
        if int(m.group(3)) < TARGET:
            return m.group(1) + m.group(2) + str(TARGET)
        return m.group(0)
    t = pat.sub(fix, s)
    if t != s:
        open(f, 'w').write(t)
        n += 1
        print('fixed', f)
print('jumla', n)
