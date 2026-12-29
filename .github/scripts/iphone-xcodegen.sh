#!/bin/bash
set -euo pipefail
generator="$RUNNER_TEMP/xcodegen.zip"
curl -fsSL --retry 3 https://github.com/yonaskolb/XcodeGen/releases/download/2.49.1/xcodegen.zip -o "$generator"
echo "85a9fc411a8d0c1679093b9cd56f6cc4d6b360758eb8a0819cc730e10730f63b  $generator" | shasum -a 256 -c -
unzip -q "$generator" -d "$RUNNER_TEMP/gen"
"$RUNNER_TEMP/gen/xcodegen/bin/xcodegen" generate "$@"
