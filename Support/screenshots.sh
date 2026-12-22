#!/bin/bash
# Runs the real app in a simulator, sideways, and photographs a few places.
set -eo pipefail
xcodebuild -project Rivers.xcodeproj -scheme Rivers -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build-sim ARCHS=$(uname -m) build 2>&1 | grep -E "error:|BUILD"
ID=$(xcrun simctl list devices available -j | python3 -c "
import json,sys
d=json.load(sys.stdin)['devices']
print([x['udid'] for k in sorted(d) if 'iOS' in k for x in d[k] if x['name'].startswith('iPhone') and 'Pro' in x['name'] and 'Max' not in x['name']][-1])")
xcrun simctl boot "$ID"; xcrun simctl bootstatus "$ID" -b >/dev/null
xcrun simctl install "$ID" build-sim/Build/Products/Debug-iphonesimulator/Rivers.app
mkdir -p shots
shot() { xcrun simctl terminate "$ID" com.camren.rivers 2>/dev/null || true; xcrun simctl launch "$ID" com.camren.rivers -demo "$2" >/dev/null; sleep "$3"; xcrun simctl io "$ID" screenshot "shots/$1.png" >/dev/null 2>&1; L=$(xcrun simctl spawn "$ID" launchctl list); if [[ "$L" == *com.camren.rivers* ]]; then echo "RUNNING $1"; else echo "NOT RUNNING $1"; ls -t ~/Library/Logs/DiagnosticReports/Rivers* 2>/dev/null | head -2; fi; }
shot 0-warm title 25
RUNNING=$(xcrun simctl spawn "$ID" launchctl list)
if [[ "$RUNNING" != *com.camren.rivers* ]]; then
  echo "The app stopped by itself"; sleep 8
  xcrun simctl spawn "$ID" log show --last 2m --style compact --predicate 'process == "Rivers"' 2>/dev/null | grep -iE "error|assert|fail|terminat|exception|gpu|pipeline|metal" | cut -c1-400 | tail -25
  python3 - <<'PY'
import glob,json,os
for f in sorted(glob.glob(os.path.expanduser('~/Library/Logs/DiagnosticReports/Rivers*.ips')))[-1:]:
    d=json.loads(open(f).read().split('\n',1)[1]); print('CRASH',d.get('exception'),d.get('termination'),d.get('asi')); im=d['usedImages']
    for t in d['threads']:
        if t.get('triggered'):
            for q in t['frames'][:26]: print('CRASH  ',im[q['imageIndex']].get('name'),q.get('symbol'),q.get('sourceFile',''),q.get('sourceLine',''))
    for q in (d.get('lastExceptionBacktrace') or [])[:14]: print('CRASH EX',im[q['imageIndex']].get('name'),q.get('symbol'))
PY
  exit 1
fi
W=0; [ "$(uname -m)" = x86_64 ] && W=22 # the older Macs are much slower
shot 02-home home $((10+W))
shot 03-fight fight $((9+W))
shot 04-sea sea $((12+W))
if [ -n "$ALL_SHOTS" ]; then
  shot 05-world world $((12+W))
  shot 06-village village $((12+W))
  shot 07-boss boss $((9+W))
  shot 08-temple temple $((9+W))
  shot 09-train train $((12+W))
  shot 10-snow snow $((12+W))
  shot 11-isle isle $((12+W))
  shot 12-night night $((12+W))
  shot 13-map map $((12+W))
fi
shot 01-title title 8
