#!/bin/zsh
# Usage: run.sh <simulator udid> <artifacts dir> [Class/test ...]
# The shell app must be installed and the e2e backend running on port 41999.
# SERVER_DATA_DIR is the backend's serverDataDir, from its startup line.
set -euo pipefail
udid=$1 out=${2:A}
shift 2
cd ${0:A:h}
mkdir -p $out
rm -rf $out/result.xcresult $out/shots
xcodegen generate --quiet
only=()
for name in $@; do only+=(-only-testing:ShellUITests/$name); done
export TEST_RUNNER_PAIRING_CODE=$(cd .. && SERVER_URL=${SERVER_URL:-http://127.0.0.1:41999} scripts/mint-pairing-code.sh)
status_code=0
xcodebuild test -project ShellUITests.xcodeproj -scheme ShellUITests \
  -destination "platform=iOS Simulator,id=$udid" -derivedDataPath ${TMPDIR:-/tmp}/shell-uitests \
  -resultBundlePath $out/result.xcresult $only > $out/log.txt 2>&1 || status_code=$?
grep -E "^METRIC|error:|Test Case.*(passed|failed)|\*\* TEST" $out/log.txt || true
xcrun xcresulttool export attachments --path $out/result.xcresult --output-path $out/shots > /dev/null
exit $status_code
