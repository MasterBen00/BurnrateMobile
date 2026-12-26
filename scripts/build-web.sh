#!/usr/bin/env bash
# Builds the web client on Cloudflare, which has no Flutter of its own.
set -euo pipefail
flutter=$(command -v flutter || true)
if [ -z "$flutter" ]; then
  git clone --quiet --depth 1 --branch 3.47.2 https://github.com/flutter/flutter.git "$HOME/flutter"
  flutter="$HOME/flutter/bin/flutter"
fi
"$flutter" build web --dart-define=BURNRATE_BACKEND_URL=https://burnrate.baniamin.com
