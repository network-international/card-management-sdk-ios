#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 1 || $# -gt 3 ]]; then
  echo "Usage: $0 <test-config.local.json> [xcode-destination] [test-identifier]" >&2
  exit 2
fi

config_path="$1"
destination="${2:-}"
test_identifier="${3:-}"
if [[ ! -f "$config_path" ]]; then
  echo "Configuration file not found: $config_path" >&2
  exit 2
fi
if [[ -z "$destination" ]]; then
  simulator_id="$(
    xcrun simctl list devices available --json | ruby -rjson -e '
      devices = JSON.parse(STDIN.read).fetch("devices")
      simulator = devices
        .select { |runtime, _| runtime.start_with?("com.apple.CoreSimulator.SimRuntime.iOS-") }
        .values
        .flatten
        .find { |device| device["isAvailable"] && device["name"].start_with?("iPhone") }
      abort "No available iPhone simulator found" unless simulator
      puts simulator.fetch("udid")
    '
  )"
  destination="platform=iOS Simulator,id=$simulator_id"
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
result_dir="$repo_root/performance-results"
result_bundle="$result_dir/ios-$(date +%Y%m%d-%H%M%S).xcresult"
test_log="${result_bundle%.xcresult}.log"
encoded_config="$(python3 -c 'import base64, pathlib, sys; print(base64.b64encode(pathlib.Path(sys.argv[1]).read_bytes()).decode())' "$config_path")"
run_dir="$(mktemp -d "${TMPDIR:-/tmp}/ni-ios-performance.XXXXXX")"
derived_data="$run_dir/DerivedData"
trap 'rm -rf "$run_dir"' EXIT

mkdir -p "$result_dir"
xcodebuild build-for-testing \
  -project "$repo_root/Example/CardManagementSDKSwiftSample.xcodeproj" \
  -scheme CardManagementSDKSwiftSamplePerformance \
  -configuration Release \
  -destination "$destination" \
  -derivedDataPath "$derived_data"

xctestrun="$(find "$derived_data/Build/Products" -name '*.xctestrun' -print -quit)"
if [[ -z "$xctestrun" ]]; then
  echo "Generated .xctestrun specification was not found" >&2
  exit 1
fi

performance_xctestrun="$(dirname "$xctestrun")/performance.xctestrun"
NI_PERF_CONFIG_BASE64="$encoded_config" python3 - "$xctestrun" "$performance_xctestrun" <<'PY'
import os
import pathlib
import plistlib
import sys

source = pathlib.Path(sys.argv[1])
destination = pathlib.Path(sys.argv[2])
document = plistlib.loads(source.read_bytes())
config = os.environ["NI_PERF_CONFIG_BASE64"]
targets = [
    value
    for key, value in document.items()
    if key != "__xctestrun_metadata__" and isinstance(value, dict) and value.get("IsUITestBundle")
]
if len(targets) != 1:
    raise SystemExit(f"Expected one UI test target, found {len(targets)}")
targets[0].setdefault("EnvironmentVariables", {})["NI_PERF_CONFIG_BASE64"] = config
destination.write_bytes(plistlib.dumps(document))
PY

if [[ -n "$test_identifier" ]]; then
  python3 "$repo_root/scripts/run-xcodebuild-tests.py" \
    --log "$test_log" \
    test-without-building \
    -xctestrun "$performance_xctestrun" \
    -destination "$destination" \
    -resultBundlePath "$result_bundle" \
    -parallel-testing-enabled NO \
    "-only-testing:$test_identifier"
else
  python3 "$repo_root/scripts/run-xcodebuild-tests.py" \
    --log "$test_log" \
    test-without-building \
    -xctestrun "$performance_xctestrun" \
    -destination "$destination" \
    -resultBundlePath "$result_bundle" \
    -parallel-testing-enabled NO
fi

if [[ ! -f "$result_bundle/Info.plist" ]]; then
  echo "XCTest completed, but Xcode did not finalize the result bundle: $result_bundle" >&2
  echo "Raw test log: $test_log" >&2
  exit 1
fi

echo "Result bundle: $result_bundle"
xcrun xcresulttool get test-results metrics \
  --path "$result_bundle" \
  > "${result_bundle%.xcresult}.metrics.json"
echo "Metrics summary: ${result_bundle%.xcresult}.metrics.json"
