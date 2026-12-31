#!/bin/bash
# Runs the app in a simulator with a sample drawer and takes pictures of it.
set -e
xcodebuild -project Till.xcodeproj -scheme Till -configuration Debug -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build-sim CODE_SIGNING_ALLOWED=NO build > sim.log 2>&1 || { grep error: sim.log; exit 1; }
RUNTIME=$(xcrun simctl list runtimes -j | python3 -c "import json,sys;print([r['identifier'] for r in json.load(sys.stdin)['runtimes'] if r['isAvailable'] and r['platform']=='iOS'][-1])")
TYPE=$(xcrun simctl list devicetypes -j | python3 -c "import json,sys;d={t['name']:t['identifier'] for t in json.load(sys.stdin)['devicetypes']};print(d.get('iPhone 16') or d['iPhone 17'])")
PHONE=$(xcrun simctl create Till "$TYPE" "$RUNTIME")
xcrun simctl bootstatus "$PHONE" -b
xcrun simctl install "$PHONE" build-sim/Build/Products/Debug-iphonesimulator/Till.app
mkdir -p shots
shot() { # name, saved state, launch arguments
  xcrun simctl terminate "$PHONE" com.camren.till 2>/dev/null || true
  xcrun simctl spawn "$PHONE" defaults write com.camren.till till.v1 -data "$(printf '%s' "$2" | xxd -p | tr -d '\n')"
  xcrun simctl launch "$PHONE" com.camren.till $3
  sleep 5
  xcrun simctl io "$PHONE" screenshot "shots/$1.png"
}
COUNTS='"c1":10,"c5":15,"c10":25,"c25":23,"b1":20,"b5":6,"b10":13,"b20":25'
OPTS='"showRolls":false,"showRare":false,"start":"200","register":"689.10","salesOnly":false'
shot 1-empty "{\"drawer\":{\"counts\":{}},\"selected\":\"c1\",$OPTS}"
shot 2-counting "{\"drawer\":{\"counts\":{$COUNTS}},\"selected\":\"b20\",$OPTS}"
shot 3-everything "{\"drawer\":{\"counts\":{$COUNTS,\"r25\":2}},\"selected\":\"r25\",\"showRolls\":true,\"showRare\":true,\"start\":\"200\",\"register\":\"\",\"salesOnly\":false}"
shot 4-finish "{\"drawer\":{\"counts\":{$COUNTS}},\"selected\":\"b20\",$OPTS}" "-openFinish YES"
