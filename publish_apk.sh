#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

# APKを検査し、manifestを更新してGitHub Releaseへ公開する。
# 例:
#   ./publish_apk.sh app-store build/app-store.apk --changelog '設定に自動更新を追加'
#   ./publish_apk.sh foo foo-arm64.apk --artifact armeabi-v7a=foo-arm32.apk

if [ "$#" -lt 2 ]; then
  echo "usage: $0 APP_ID APK [--changelog TEXT] [--artifact ABI=APK]..." >&2
  exit 2
fi

app_id="$1"
apk="$2"
shift 2
[ -f "$apk" ] || { echo "APK not found: $apk" >&2; exit 1; }

command -v aapt >/dev/null || { echo "aapt is required" >&2; exit 1; }
command -v gh >/dev/null || { echo "GitHub CLI (gh) is required" >&2; exit 1; }

repo_dir="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
cd "$repo_dir"
version_code="$(aapt dump badging "$apk" | sed -n "s/.*versionCode='\([0-9][0-9]*\)'.*/\1/p" | head -1)"
[ -n "$version_code" ] || { echo "versionCode could not be read" >&2; exit 1; }

artifact_args=()
upload_files=("$apk")
manifest_args=(apk "$app_id" "$apk")
while [ "$#" -gt 0 ]; do
  case "$1" in
    --artifact)
      spec="$2"; shift 2
      abi="${spec%%=*}"; artifact="${spec#*=}"
      [ "$abi" != "$spec" ] && [ -f "$artifact" ] || { echo "invalid artifact: $spec" >&2; exit 2; }
      artifact_args+=(--artifact "${abi}=${artifact}")
      manifest_args+=(--artifact "${abi}=${artifact}")
      upload_files+=("$artifact")
      ;;
    --changelog)
      changelog="$2"; shift 2
      manifest_args+=(--changelog "$changelog")
      ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

python3 gen_manifest.py "${manifest_args[@]}" >/dev/null
git add manifest.json
git diff --cached --quiet || git commit -m "publish ${app_id} v${version_code}"
git push origin main

tag="${app_id}-v${version_code}"
if gh release view "$tag" >/dev/null 2>&1; then
  gh release upload "$tag" "${upload_files[@]}" --clobber
else
  gh release create "$tag" "${upload_files[@]}" --title "${app_id} v${version_code}" --notes "${changelog:-Automated APK release}"
fi
echo "published ${app_id} v${version_code}"
