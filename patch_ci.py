#!/usr/bin/env python3
# Run inside ~/zing_app:  python3 patch_ci.py
import shutil
p = '.github/workflows/build.yml'
shutil.copy(p, p + '.bak')
s = open(p).read()

def rep(old, new):
    global s
    assert s.count(old) == 1, 'not found: ' + old[:40]
    s = s.replace(old, new)

rep("jobs:\n  apk:\n    runs-on: ubuntu-latest\n    steps:\n      - uses: actions/checkout@v4\n",
"""concurrency:
  group: build-${{ github.ref }}
  cancel-in-progress: true
jobs:
  apk:
    runs-on: ubuntu-latest
    timeout-minutes: 45
    steps:
      - name: Free disk space
        run: |
          sudo rm -rf /usr/share/dotnet /opt/ghc /usr/local/share/boost /usr/local/lib/node_modules /opt/hostedtoolcache/CodeQL /usr/local/.ghcup /usr/share/swift
          sudo apt-get clean
          docker system prune -af || true
          df -h /
      - uses: actions/checkout@v4
""")
rep("          java-version: 17\n", "          java-version: 17\n          cache: gradle\n")
rep("          channel: stable\n", "          channel: stable\n          cache: true\n")
open(p, 'w').write(s)
print('OK')
