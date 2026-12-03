#!/usr/bin/env bash
set -euo pipefail

if [[ $# -lt 2 || $# -gt 3 ]]; then
  echo "Usage: $0 FLUTTER_SDK GOOGLE_FONTS_CACHE [OUTPUT_DIRECTORY]" >&2
  exit 2
fi

sdk=$(cd "$1" && pwd)
font_cache=$(cd "$2" && pwd)
cd "$(dirname "$0")/.."
mkdir -p "${3:-build/ui-screenshots}"
output=$(cd "${3:-build/ui-screenshots}" && pwd)
cache="$sdk/bin/cache"

case "$(uname -s)" in
  Darwin) host=darwin ;;
  Linux) host=linux ;;
  *) echo 'This script requires macOS or Linux.' >&2; exit 2 ;;
esac

case "$(uname -m)" in
  arm64|aarch64) arch=arm64 ;;
  *) arch=x64 ;;
esac

engine="$cache/artifacts/engine/$host-$arch"
if [[ ! -x "$engine/flutter_tester" && "$host" = darwin ]]; then
  engine="$cache/artifacts/engine/darwin-x64"
fi
export SCREENSHOT_FLUTTER_TESTER="$engine/flutter_tester"
if [[ ! -x "$SCREENSHOT_FLUTTER_TESTER" ]]; then
  echo "Flutter's cached test engine is missing. Run flutter precache first." >&2
  exit 1
fi

# Use the SDK's own engine with the test-only Ahem switch removed. The chat
# uses the platform sans-serif font, so Ahem would render its text as blocks.
shim=$(mktemp -d)
trap 'rm -rf -- "$shim"' EXIT
local_engine="$shim/out/host_debug"
mkdir -p "$local_engine/gen/dart-pkg" "$output/fonts"
ln -s "$cache/pkg/sky_engine" "$local_engine/gen/dart-pkg/sky_engine"
ln -s "$cache/dart-sdk" "$local_engine/dart-sdk"
ln -s "$cache/artifacts/engine/common/flutter_patched_sdk" "$local_engine/flutter_patched_sdk"
ln -s "$engine/icudtl.dat" "$local_engine/icudtl.dat"
cat > "$local_engine/flutter_tester" <<'RUNNER'
#!/usr/bin/env bash
args=()
for arg in "$@"; do
  if [[ "$arg" != --use-test-fonts ]]; then
    args+=("$arg")
  fi
done
exec "$SCREENSHOT_FLUTTER_TESTER" "${args[@]}"
RUNNER
chmod +x "$local_engine/flutter_tester"

cp "$font_cache"/PatrickHand_regular_*.ttf "$font_cache"/VT323_regular_*.ttf "$output/fonts/"
"$sdk/bin/flutter" \
  --local-engine-src-path="$shim" \
  --local-engine=host_debug \
  --local-engine-host=host_debug \
  test --no-pub tool/responsive_audit_test.dart \
  --dart-define=AUDIT_SCREENSHOTS=true \
  --dart-define=AUDIT_PERSONA=short \
  --dart-define=AUDIT_OUT="$output" \
  --dart-define=FLUTTER_ROOT="$sdk" \
  --reporter expanded
