#!/bin/bash
# Compila Rayita y sube el .aab a Google Play desde tu Mac (hace lo mismo que
# .github/workflows/deploy-play.yml). Requiere fastlane:  brew install fastlane
#
# Uso:  tool/deploy_play.sh [internal|production] [draft|completed]   (por defecto: internal draft)
# Lee de ../.env.deploy:  PLAY_SA_JSON (ruta al JSON de la cuenta de servicio que PUBLICA),
#                         ADMOB_APP_ID, ADMOB_BANNER_ID
# Además necesita android/key.properties (la llave de subida), igual que build_release.sh.
set -e
cd "$(dirname "$0")/.."

TRACK="${1:-internal}"
STATUS="${2:-draft}"

# shellcheck disable=SC1091
source ../.env.deploy
: "${PLAY_SA_JSON:?Falta PLAY_SA_JSON en .env.deploy (ruta al JSON de la cuenta de servicio)}"
: "${ADMOB_APP_ID:?Falta ADMOB_APP_ID en .env.deploy}"
: "${ADMOB_BANNER_ID:?Falta ADMOB_BANNER_ID en .env.deploy}"
[ -f "$PLAY_SA_JSON" ] || { echo "No existe $PLAY_SA_JSON" >&2; exit 1; }
command -v fastlane >/dev/null || { echo "Instala fastlane: brew install fastlane" >&2; exit 1; }

flutter analyze
flutter test
ADMOB_APP_ID="$ADMOB_APP_ID" ADMOB_BANNER_ID="$ADMOB_BANNER_ID" tool/build_release.sh appbundle

VERSION="$(grep '^version:' pubspec.yaml | awk '{print $2}' | tr '+' '_')"
KEEP="$HOME/rayita-release/${VERSION//_/+}"
mkdir -p "$KEEP"
cp build/app/outputs/bundle/release/app-release.aab "$KEEP/"
cp build/app/outputs/mapping/release/mapping.txt "$KEEP/"
cp -R "build/symbols/$VERSION" "$KEEP/symbols"
echo "Copia de la versión (aab, mapping, símbolos): $KEEP"

fastlane supply \
  --package_name com.rayita.app \
  --json_key "$PLAY_SA_JSON" \
  --aab build/app/outputs/bundle/release/app-release.aab \
  --mapping_paths build/app/outputs/mapping/release/mapping.txt \
  --track "$TRACK" \
  --release_status "$STATUS" \
  --skip_upload_metadata --skip_upload_images --skip_upload_screenshots \
  --skip_upload_changelogs
