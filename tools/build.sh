#!/bin/bash
## build.sh — 강남드림 빌드 스크립트
## 사용법:
##   ./tools/build.sh web      → build/web/index.html
##   ./tools/build.sh macos    → build/macos/GangnamDream.zip
##   ./tools/build.sh windows  → build/windows/GangnamDream.exe (Steam용)
##   ./tools/build.sh demo     → legacy 데모 계약 + Win/macOS/Linux 데모 + 체크섬
##   ./tools/build.sh playtest → V2 계약 + Win/macOS/Linux playtest + 체크섬
##   ./tools/build.sh full-rc  → clean full Win/macOS/Linux + 통합 체크섬
##   ./tools/build.sh all      → 전부
##
## 전제조건:
##   Godot.app이 ~/Downloads/Godot.app 또는 /Applications/Godot.app에 있어야 함
##   Export Templates가 설치돼 있어야 함
##   → Godot 에디터 열기 > Editor 메뉴 > Manage Export Templates > Download
##     (버전: 4.6.2.stable)

set -euo pipefail

# GODOT=경로 환경변수가 있으면 우선 사용 (audit.sh와 동일)
GODOT="${GODOT:-}"
if [[ -z "$GODOT" ]]; then
  GODOT_PATHS=(
    "$HOME/Downloads/Godot.app/Contents/MacOS/Godot"
    "/Applications/Godot.app/Contents/MacOS/Godot"
    "/Applications/Godot_4.app/Contents/MacOS/Godot"
  )
  for p in "${GODOT_PATHS[@]}"; do
    if [[ -x "$p" ]]; then GODOT="$p"; break; fi
  done
fi

if [[ -z "$GODOT" || ! -x "$GODOT" ]]; then
  echo "❌ Godot 바이너리를 찾지 못했습니다."
  echo "   ~/Downloads/Godot.app 또는 /Applications/Godot.app에 설치하거나"
  echo "   GODOT=/경로/Godot ./tools/build.sh 로 지정하세요."
  exit 1
fi

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
echo "📂 프로젝트: $PROJECT_DIR"
echo "🔧 Godot:    $GODOT ($("$GODOT" --version 2>&1 | head -1))"
TARGET="${1:-web}"

read_string_const() {
  local file="$1"
  local name="$2"
  local value
  value=$(sed -nE "s/^const[[:space:]]+${name}[[:space:]]*:?=[[:space:]]*\"([^\"]+)\".*/\1/p" "$file" | head -1)
  if [[ -z "$value" ]]; then
    echo "❌ 빌드 식별 상수 누락: $name ($file)" >&2
    exit 1
  fi
  printf '%s' "$value"
}

read_int_const() {
  local file="$1"
  local name="$2"
  local value
  value=$(sed -nE "s/^const[[:space:]]+${name}[[:space:]]*=[[:space:]]*([0-9]+).*/\1/p" "$file" | head -1)
  if [[ -z "$value" ]]; then
    echo "❌ 빌드 식별 상수 누락: $name ($file)" >&2
    exit 1
  fi
  printf '%s' "$value"
}

GD_GAME_VERSION=$(read_string_const "$PROJECT_DIR/systems/BuildInfo.gd" "GAME_VERSION")
GD_BUILD_ID=$(read_string_const "$PROJECT_DIR/systems/BuildInfo.gd" "BUILD_ID")
GD_SAVE_VERSION=$(read_int_const "$PROJECT_DIR/autoloads/SaveManager.gd" "SAVE_VERSION")
GD_DEMO_FEATURE=$(read_string_const "$PROJECT_DIR/systems/BuildFlavor.gd" "_DEMO_FEATURE")
GD_PLAYTEST_FEATURE=$(read_string_const "$PROJECT_DIR/systems/BuildFlavor.gd" "PLAYTEST_FEATURE")
GD_PLAYTEST_FLAVOR=$(read_string_const "$PROJECT_DIR/systems/BuildFlavor.gd" "PLAYTEST_FLAVOR_ID")
GD_PLAYTEST_NAMESPACE=$(read_string_const "$PROJECT_DIR/systems/BuildFlavor.gd" "PLAYTEST_SAVE_NAMESPACE")

write_identity_header() {
  local flavor="$1"
  local namespace="$2"
  local features="$3"
  echo "# game_version=$GD_GAME_VERSION"
  echo "# build_id=$GD_BUILD_ID"
  echo "# build_flavor=$flavor"
  echo "# save_namespace=$namespace"
  echo "# save_version=$GD_SAVE_VERSION"
  echo "# features=$features"
}

require_clean_playtest_source() {
  if ! command -v git >/dev/null 2>&1 || \
      ! git -C "$PROJECT_DIR" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "❌ 공개 플레이테스트 빌드는 Git 커밋에서만 만들 수 있습니다."
    exit 1
  fi

  local source_status
  source_status=$(git -C "$PROJECT_DIR" status --porcelain --untracked-files=all)
  if [[ -n "$source_status" ]]; then
    echo "❌ 플레이테스트 RC 빌드 거부: 작업트리가 깨끗하지 않습니다."
    echo "$source_status" | sed 's/^/   /'
    echo "   변경을 커밋하거나 별도 clean worktree에서 다시 실행하세요."
    exit 1
  fi
}

require_current_package_build_id() {
  python3 "$PROJECT_DIR/tools/build_identity_audit.py" --require-head-date
}

require_full_rc_text_server_data() {
  python3 "$PROJECT_DIR/tools/build_identity_audit.py" --require-full-rc-text-server-data
}

prepare_playtest_imports() {
  echo ""
  echo "📦 clean checkout 리소스·전역 클래스 import 준비..."
  local output
  local exit_code=0
  if output=$("$GODOT" --headless --path "$PROJECT_DIR" --import 2>&1); then
    exit_code=0
  else
    exit_code=$?
  fi

  local import_errors
  import_errors=$(echo "$output" | grep -E \
    "SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|Failed loading resource" || true)
  if [[ "$exit_code" -ne 0 || -n "$import_errors" ]]; then
    echo "❌ clean checkout import 실패 (exit=$exit_code)"
    echo "$output"
    exit 1
  fi
  echo "✅ clean checkout import 완료"
}

require_fresh_import_cache() {
  if [[ -e "$PROJECT_DIR/.godot" ]]; then
    echo "❌ full RC fresh import 거부: 시작 전에 .godot 캐시가 이미 존재합니다."
    echo "   새 clean worktree에서 다시 발급하세요."
    exit 1
  fi
}

run_retail_export() {
  local preset="$1"
  local artifact="$2"
  local output
  local exit_code=0
  rm -f -- "$artifact"
  if output=$("$GODOT" --headless --path "$PROJECT_DIR" --export-release \
      "$preset" "$artifact" 2>&1); then
    exit_code=0
  else
    exit_code=$?
  fi
  echo "$output"
  local export_errors
  export_errors=$(echo "$output" | grep -E \
    "SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|Failed loading resource|ERROR:" || true)
  local missing_text_server_data
  missing_text_server_data=$(echo "$output" | grep -F \
    "Missing text server data, text display in the exported project might be broken!" || true)
  if [[ "$exit_code" -ne 0 || -n "$export_errors" \
      || -n "$missing_text_server_data" || ! -f "$artifact" ]]; then
    echo "❌ retail export 실패: preset=$preset exit=$exit_code artifact=$artifact"
    return 1
  fi
}

clear_full_rc_receipts() {
  rm -f -- \
    "$PROJECT_DIR/build/windows/MANIFEST.sha256" \
    "$PROJECT_DIR/build/macos/MANIFEST.sha256" \
    "$PROJECT_DIR/build/linux/MANIFEST.sha256" \
    "$PROJECT_DIR/build/full_rc/MANIFEST.sha256"
}

finalize_macos_archive() {
  local archive="$1"
  local bundle_stem="$2"
  if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "❌ macOS 앱 서명·ZIP 검증은 macOS 호스트에서 마쳐야 합니다."
    return 1
  fi
  local command_name
  for command_name in ditto codesign plutil; do
    if ! command -v "$command_name" >/dev/null 2>&1; then
      echo "❌ macOS 패키지 검증 도구 누락: $command_name"
      return 1
    fi
  done

  # Godot derives the bundle/executable/PCK name from the Korean project name.
  # APFS stores that name decomposed while CodeResources can retain the composed
  # path from export, so an otherwise byte-perfect ZIP fails codesign after it
  # is unpacked. Keep the Korean Finder display name, but normalize the three
  # on-disk bundle names to ASCII and regenerate the ad-hoc test signature.
  local stage_dir
  local verify_dir
  stage_dir=$(mktemp -d "${TMPDIR:-/tmp}/gangnamdream-macos-stage.XXXXXX")
  verify_dir=$(mktemp -d "${TMPDIR:-/tmp}/gangnamdream-macos-verify.XXXXXX")
  local status=0
  (
    set -e
    shopt -s nullglob
    ditto -x -k "$archive" "$stage_dir"
    local apps=("$stage_dir"/*.app)
    if [[ ${#apps[@]} -ne 1 ]]; then
      echo "❌ macOS ZIP의 .app 개수가 1개가 아닙니다: ${#apps[@]}"
      exit 1
    fi
    local source_app="${apps[0]}"
    local info_plist="$source_app/Contents/Info.plist"
    local old_executable
    old_executable=$(plutil -extract CFBundleExecutable raw "$info_plist")
    local old_binary="$source_app/Contents/MacOS/$old_executable"
    local old_pck="$source_app/Contents/Resources/$old_executable.pck"
    if [[ ! -f "$old_binary" || ! -f "$old_pck" ]]; then
      echo "❌ macOS 앱의 실행 파일 또는 PCK를 찾지 못했습니다."
      exit 1
    fi
    if [[ "$old_executable" != "$bundle_stem" ]]; then
      mv "$old_binary" "$source_app/Contents/MacOS/$bundle_stem"
      mv "$old_pck" "$source_app/Contents/Resources/$bundle_stem.pck"
    fi
    plutil -replace CFBundleExecutable -string "$bundle_stem" "$info_plist"
    local final_app="$stage_dir/$bundle_stem.app"
    if [[ "$source_app" != "$final_app" ]]; then
      mv "$source_app" "$final_app"
    fi
    codesign --force --deep --sign - --options runtime "$final_app"
    codesign --verify --deep --strict "$final_app"

    local repacked="$stage_dir/$bundle_stem.zip"
    ditto -c -k --sequesterRsrc --keepParent "$final_app" "$repacked"
    ditto -x -k "$repacked" "$verify_dir"
    local verified_app="$verify_dir/$bundle_stem.app"
    codesign --verify --deep --strict "$verified_app"
    if [[ ! -x "$verified_app/Contents/MacOS/$bundle_stem" ]]; then
      echo "❌ 재포장한 macOS 실행 파일이 없거나 실행 가능하지 않습니다."
      exit 1
    fi
    mv "$repacked" "$archive"
  ) || status=$?
  rm -rf -- "$stage_dir" "$verify_dir"
  if [[ $status -ne 0 ]]; then
    echo "❌ macOS 앱 영문 내부 이름·서명·ZIP 재검증 실패"
    return "$status"
  fi
  echo "✅ macOS 앱 내부 이름·서명·ZIP 재검증 완료 ($bundle_stem.app)"
}

# 템플릿 확인 (macOS / Linux 경로 모두 지원)
TEMPLATES_DIR="$HOME/Library/Application Support/Godot/export_templates"
if [[ ! -d "$TEMPLATES_DIR" ]]; then
  TEMPLATES_DIR="$HOME/.local/share/godot/export_templates"
fi
if [[ "$TARGET" != "demo-check" && "$TARGET" != "playtest-check" \
    && "$TARGET" != "full-rc-self-test" \
    && -z "$(ls "$TEMPLATES_DIR" 2>/dev/null)" ]]; then
  echo ""
  echo "⚠️  Export Templates가 설치되지 않았습니다."
  echo "   설치 방법:"
  echo "   1. Godot 에디터 실행"
  echo "   2. Editor 메뉴 → Manage Export Templates"
  echo "   3. Download (4.6.2.stable) 클릭"
  echo "   또는 수동 다운로드:"
  echo "   https://github.com/godotengine/godot/releases/download/4.6.2-stable/Godot_v4.6.2-stable_export_templates.tpz"
  echo "   → 다운로드 후 위 다이얼로그에서 'Install from File' 선택"
  exit 1
fi

build_web() {
  echo ""
  echo "🌐 Web 빌드 시작..."
  mkdir -p "$PROJECT_DIR/build/web"
  "$GODOT" --headless --path "$PROJECT_DIR" --export-release "Web" "$PROJECT_DIR/build/web/index.html" 2>&1
  if [[ -f "$PROJECT_DIR/build/web/index.html" ]]; then
    write_retail_manifest "web" "$PROJECT_DIR/build/web/index.html"
    SIZE=$(du -sh "$PROJECT_DIR/build/web" | cut -f1)
    echo "✅ Web 빌드 완료 → build/web/ ($SIZE)"
    echo "   로컬 테스트: python3 -m http.server 8000 --directory build/web"
  else
    echo "❌ Web 빌드 실패"
    exit 1
  fi
}

build_macos() {
  echo ""
  echo "🍎 macOS 빌드 시작..."
  mkdir -p "$PROJECT_DIR/build/macos"
  run_retail_export "macOS" "$PROJECT_DIR/build/macos/GangnamDream.zip"
  if [[ -f "$PROJECT_DIR/build/macos/GangnamDream.zip" ]]; then
    finalize_macos_archive "$PROJECT_DIR/build/macos/GangnamDream.zip" \
      "GangnamDream"
    write_retail_manifest "macos" "$PROJECT_DIR/build/macos/GangnamDream.zip"
    SIZE=$(du -sh "$PROJECT_DIR/build/macos/GangnamDream.zip" | cut -f1)
    echo "✅ macOS 빌드 완료 → build/macos/GangnamDream.zip ($SIZE)"
  else
    echo "❌ macOS 빌드 실패"
    exit 1
  fi
}

build_windows() {
  echo ""
  echo "🪟 Windows 빌드 시작..."
  mkdir -p "$PROJECT_DIR/build/windows"
  run_retail_export "Windows" "$PROJECT_DIR/build/windows/GangnamDream.exe"
  if [[ -f "$PROJECT_DIR/build/windows/GangnamDream.exe" ]]; then
    write_retail_manifest "windows" "$PROJECT_DIR/build/windows/GangnamDream.exe"
    SIZE=$(du -sh "$PROJECT_DIR/build/windows/" | cut -f1)
    echo "✅ Windows 빌드 완료 → build/windows/GangnamDream.exe ($SIZE)"
    echo "   Steam 업로드: build/windows/ 폴더 전체 압축"
  else
    echo "❌ Windows 빌드 실패"
    echo "   Windows export template 필요:"
    echo "   Godot 에디터 > Editor > Manage Export Templates > Download"
    exit 1
  fi
}

build_linux() {
  echo ""
  echo "🐧 Linux / Steam Deck 빌드 시작..."
  mkdir -p "$PROJECT_DIR/build/linux"
  run_retail_export "Linux / Steam Deck" "$PROJECT_DIR/build/linux/GangnamDream.x86_64"
  if [[ -f "$PROJECT_DIR/build/linux/GangnamDream.x86_64" ]]; then
    chmod +x "$PROJECT_DIR/build/linux/GangnamDream.x86_64"
    write_retail_manifest "linux" "$PROJECT_DIR/build/linux/GangnamDream.x86_64"
    SIZE=$(du -sh "$PROJECT_DIR/build/linux/" | cut -f1)
    echo "✅ Linux 빌드 완료 → build/linux/GangnamDream.x86_64 ($SIZE)"
    echo "   Steam Deck: Depots에 이 파일 업로드 (Linux 전용 depot 권장)"
  else
    echo "❌ Linux 빌드 실패"
    exit 1
  fi
}

run_demo_contract() {
  echo ""
  echo "🧪 데모 flavor·1~8주·24주 차단 계약 검사..."
  local output
  local exit_code=0
  if output=$("$GODOT" --headless --path "$PROJECT_DIR" --quit-after 3600 \
      res://tools/DemoBuildCheck.tscn -- --demo-build 2>&1); then
    exit_code=0
  else
    exit_code=$?
  fi
  local runtime_errors
  runtime_errors=$(echo "$output" | grep -E \
    "DEMO_BUILD_CHECK_FAIL|SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|Failed loading resource|ERROR:" || true)
  echo "$output" | grep -E \
    "DEMO_BUILD_(CHECK_OK|CHECK_FAIL)|SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|Failed loading resource|ERROR:" || true
  if [[ "$exit_code" -ne 0 || -n "$runtime_errors" ]] \
      || ! echo "$output" | grep -Eq '^DEMO_BUILD_CHECK_OK([[:space:]]|$)'; then
    echo "❌ 데모 계약 검사 실패 (exit=$exit_code)"
    echo "$output"
    exit 1
  fi
}

run_playtest_contract() {
  echo ""
  echo "🧪 V2 playtest flavor·진입·세이브 분리 계약 검사..."
  local output
  local exit_code=0
  if output=$("$GODOT" --headless --path "$PROJECT_DIR" --quit-after 3600 \
      res://tools/PlaytestFlavorCheck.tscn -- \
      --demo-build --core-loop-v2-playtest-build 2>&1); then
    exit_code=0
  else
    exit_code=$?
  fi
  local runtime_errors
  runtime_errors=$(echo "$output" | grep -E \
    "PLAYTEST_FLAVOR_CHECK_FAIL|SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|Failed loading resource|ERROR:" || true)
  echo "$output" | grep -E \
    "PLAYTEST_FLAVOR_CHECK_(OK|FAIL)|SCRIPT ERROR|Parse Error|Compile Error|Failed to load script|Failed loading resource|ERROR:" || true
  if [[ "$exit_code" -ne 0 || -n "$runtime_errors" ]] \
      || ! echo "$output" | grep -Eq '^PLAYTEST_FLAVOR_CHECK_OK([[:space:]]|$)'; then
    echo "❌ V2 playtest 계약 검사 실패 (exit=$exit_code)"
    echo "$output"
    exit 1
  fi
}

build_windows_demo() {
  echo ""
  echo "🪟 Windows 데모 빌드 시작..."
  mkdir -p "$PROJECT_DIR/build/demo/windows"
  "$GODOT" --headless --path "$PROJECT_DIR" --export-release "Windows Demo" \
    "$PROJECT_DIR/build/demo/windows/GangnamDreamDemo.exe" 2>&1
  if [[ ! -f "$PROJECT_DIR/build/demo/windows/GangnamDreamDemo.exe" ]]; then
    echo "❌ Windows 데모 빌드 실패"
    exit 1
  fi
  echo "✅ Windows 데모 → build/demo/windows/ ($(du -sh "$PROJECT_DIR/build/demo/windows" | cut -f1))"
}

build_macos_demo() {
  echo ""
  echo "🍎 macOS 데모 빌드 시작..."
  mkdir -p "$PROJECT_DIR/build/demo/macos"
  "$GODOT" --headless --path "$PROJECT_DIR" --export-release "macOS Demo" \
    "$PROJECT_DIR/build/demo/macos/GangnamDreamDemo.zip" 2>&1
  if [[ ! -f "$PROJECT_DIR/build/demo/macos/GangnamDreamDemo.zip" ]]; then
    echo "❌ macOS 데모 빌드 실패"
    exit 1
  fi
  finalize_macos_archive "$PROJECT_DIR/build/demo/macos/GangnamDreamDemo.zip" \
    "GangnamDreamDemo"
  echo "✅ macOS 데모 → build/demo/macos/GangnamDreamDemo.zip ($(du -sh "$PROJECT_DIR/build/demo/macos/GangnamDreamDemo.zip" | cut -f1))"
}

build_linux_demo() {
  echo ""
  echo "🐧 Linux / Steam Deck 데모 빌드 시작..."
  mkdir -p "$PROJECT_DIR/build/demo/linux"
  "$GODOT" --headless --path "$PROJECT_DIR" --export-release "Linux / Steam Deck Demo" \
    "$PROJECT_DIR/build/demo/linux/GangnamDreamDemo.x86_64" 2>&1
  if [[ ! -f "$PROJECT_DIR/build/demo/linux/GangnamDreamDemo.x86_64" ]]; then
    echo "❌ Linux 데모 빌드 실패"
    exit 1
  fi
  chmod +x "$PROJECT_DIR/build/demo/linux/GangnamDreamDemo.x86_64"
  echo "✅ Linux 데모 → build/demo/linux/ ($(du -sh "$PROJECT_DIR/build/demo/linux" | cut -f1))"
}

build_windows_playtest() {
  echo ""
  echo "🪟 Windows V2 playtest 빌드 시작..."
  mkdir -p "$PROJECT_DIR/build/playtest/windows"
  "$GODOT" --headless --path "$PROJECT_DIR" --export-release "Windows V2 Playtest" \
    "$PROJECT_DIR/build/playtest/windows/GangnamDreamV2Playtest.exe" 2>&1
  if [[ ! -f "$PROJECT_DIR/build/playtest/windows/GangnamDreamV2Playtest.exe" ]]; then
    echo "❌ Windows V2 playtest 빌드 실패"
    exit 1
  fi
  echo "✅ Windows V2 playtest → build/playtest/windows/ ($(du -sh "$PROJECT_DIR/build/playtest/windows" | cut -f1))"
}

build_macos_playtest() {
  echo ""
  echo "🍎 macOS V2 playtest 빌드 시작..."
  mkdir -p "$PROJECT_DIR/build/playtest/macos"
  "$GODOT" --headless --path "$PROJECT_DIR" --export-release "macOS V2 Playtest" \
    "$PROJECT_DIR/build/playtest/macos/GangnamDreamV2Playtest.zip" 2>&1
  if [[ ! -f "$PROJECT_DIR/build/playtest/macos/GangnamDreamV2Playtest.zip" ]]; then
    echo "❌ macOS V2 playtest 빌드 실패"
    exit 1
  fi
  finalize_macos_archive \
    "$PROJECT_DIR/build/playtest/macos/GangnamDreamV2Playtest.zip" \
    "GangnamDreamV2Playtest"
  echo "✅ macOS V2 playtest → build/playtest/macos/GangnamDreamV2Playtest.zip ($(du -sh "$PROJECT_DIR/build/playtest/macos/GangnamDreamV2Playtest.zip" | cut -f1))"
}

build_linux_playtest() {
  echo ""
  echo "🐧 Linux / Steam Deck V2 playtest 빌드 시작..."
  mkdir -p "$PROJECT_DIR/build/playtest/linux"
  "$GODOT" --headless --path "$PROJECT_DIR" --export-release \
    "Linux / Steam Deck V2 Playtest" \
    "$PROJECT_DIR/build/playtest/linux/GangnamDreamV2Playtest.x86_64" 2>&1
  if [[ ! -f "$PROJECT_DIR/build/playtest/linux/GangnamDreamV2Playtest.x86_64" ]]; then
    echo "❌ Linux V2 playtest 빌드 실패"
    exit 1
  fi
  chmod +x "$PROJECT_DIR/build/playtest/linux/GangnamDreamV2Playtest.x86_64"
  echo "✅ Linux V2 playtest → build/playtest/linux/ ($(du -sh "$PROJECT_DIR/build/playtest/linux" | cut -f1))"
}

write_retail_manifest() {
  local target="$1"
  local artifact="$2"
  local manifest="$PROJECT_DIR/build/$target/MANIFEST.sha256"
  local revision="unknown"
  local tree="unknown"
  local source_status="dirty"
  if command -v git >/dev/null 2>&1; then
    revision=$(git -C "$PROJECT_DIR" rev-parse HEAD 2>/dev/null || printf 'unknown')
    tree=$(git -C "$PROJECT_DIR" rev-parse 'HEAD^{tree}' 2>/dev/null || printf 'unknown')
    if [[ -z "$(git -C "$PROJECT_DIR" status --porcelain --untracked-files=all)" ]]; then
      source_status="clean"
    fi
  fi
  {
    echo "# Gangnam Dream retail build"
    echo "# profile=full"
    write_identity_header "full" "legacy" "none"
    echo "# revision=$revision"
    echo "# tree=$tree"
    echo "# source_status=$source_status"
    echo "# godot=$("$GODOT" --version 2>&1 | head -1)"
    echo "# generated_utc=$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    if [[ "$target" == "web" ]]; then
      while IFS= read -r -d '' web_artifact; do
        shasum -a 256 "$web_artifact" | sed "s|$PROJECT_DIR/||"
      done < <(find "$PROJECT_DIR/build/web" -type f \
        ! -name 'MANIFEST.sha256' -print0 | sort -z)
    else
      shasum -a 256 "$artifact" | sed "s|$PROJECT_DIR/||"
    fi
  } > "$manifest"
  python3 "$PROJECT_DIR/tools/build_identity_audit.py" \
    --manifest "full=$manifest"
}

write_full_rc_manifest() {
  local manifest="$PROJECT_DIR/build/full_rc/MANIFEST.sha256"
  local revision
  local tree
  mkdir -p "$PROJECT_DIR/build/full_rc"
  revision=$(git -C "$PROJECT_DIR" rev-parse HEAD)
  tree=$(git -C "$PROJECT_DIR" rev-parse 'HEAD^{tree}')
  {
    echo "# Gangnam Dream full release candidate"
    echo "# profile=full"
    write_identity_header "full" "legacy" "none"
    echo "# revision=$revision"
    echo "# tree=$tree"
    echo "# source_status=clean"
    echo "# godot=$("$GODOT" --version 2>&1 | head -1)"
    echo "# generated_utc=$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    for artifact in \
      "$PROJECT_DIR/build/windows/GangnamDream.exe" \
      "$PROJECT_DIR/build/macos/GangnamDream.zip" \
      "$PROJECT_DIR/build/linux/GangnamDream.x86_64"; do
      shasum -a 256 "$artifact" | sed "s|$PROJECT_DIR/||"
    done
  } > "$manifest"
  python3 "$PROJECT_DIR/tools/build_identity_audit.py" \
    --require-full-rc-manifest "$manifest"
  echo "✅ full RC 통합 체크섬 매니페스트 → build/full_rc/MANIFEST.sha256"
}

write_demo_manifest() {
  local manifest="$PROJECT_DIR/build/demo/MANIFEST.sha256"
  local revision="unknown"
  local tree="unknown"
  if command -v git >/dev/null 2>&1; then
    revision=$(git -C "$PROJECT_DIR" rev-parse HEAD 2>/dev/null || printf 'unknown')
    tree=$(git -C "$PROJECT_DIR" rev-parse 'HEAD^{tree}' 2>/dev/null || printf 'unknown')
  fi
  {
    echo "# Gangnam Dream legacy demo build"
    echo "# profile=demo"
    write_identity_header "demo" "legacy" "$GD_DEMO_FEATURE"
    echo "# revision=$revision"
    echo "# tree=$tree"
    echo "# source_status=clean"
    echo "# godot=$($GODOT --version 2>&1 | head -1)"
    echo "# generated_utc=$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    for artifact in \
      "$PROJECT_DIR/build/demo/windows/GangnamDreamDemo.exe" \
      "$PROJECT_DIR/build/demo/macos/GangnamDreamDemo.zip" \
      "$PROJECT_DIR/build/demo/linux/GangnamDreamDemo.x86_64"; do
      shasum -a 256 "$artifact" | sed "s|$PROJECT_DIR/||"
    done
  } > "$manifest"
  python3 "$PROJECT_DIR/tools/build_identity_audit.py" \
    --manifest "demo=$manifest"
  echo "✅ 체크섬 매니페스트 → build/demo/MANIFEST.sha256"
}

write_playtest_manifest() {
  local manifest="$PROJECT_DIR/build/playtest/MANIFEST.sha256"
  local revision="unknown"
  local tree="unknown"
  if command -v git >/dev/null 2>&1; then
    revision=$(git -C "$PROJECT_DIR" rev-parse HEAD 2>/dev/null || printf 'unknown')
    tree=$(git -C "$PROJECT_DIR" rev-parse 'HEAD^{tree}' 2>/dev/null || printf 'unknown')
  fi
  {
    echo "# Gangnam Dream Core Loop V2 playtest build"
    echo "# profile=playtest"
    write_identity_header "$GD_PLAYTEST_FLAVOR" "$GD_PLAYTEST_NAMESPACE" \
      "$GD_DEMO_FEATURE,$GD_PLAYTEST_FEATURE"
    echo "# revision=$revision"
    echo "# tree=$tree"
    echo "# source_status=clean"
    echo "# godot=$($GODOT --version 2>&1 | head -1)"
    echo "# generated_utc=$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    for artifact in \
      "$PROJECT_DIR/build/playtest/windows/GangnamDreamV2Playtest.exe" \
      "$PROJECT_DIR/build/playtest/macos/GangnamDreamV2Playtest.zip" \
      "$PROJECT_DIR/build/playtest/linux/GangnamDreamV2Playtest.x86_64"; do
      shasum -a 256 "$artifact" | sed "s|$PROJECT_DIR/||"
    done
  } > "$manifest"
  python3 "$PROJECT_DIR/tools/build_identity_audit.py" \
    --manifest "playtest=$manifest"
  echo "✅ V2 playtest 체크섬 매니페스트 → build/playtest/MANIFEST.sha256"
}

build_demo() {
  require_clean_playtest_source
  require_current_package_build_id
  prepare_playtest_imports
  require_clean_playtest_source
  run_demo_contract
  build_windows_demo
  build_macos_demo
  build_linux_demo
  require_clean_playtest_source
  write_demo_manifest
}

build_playtest() {
  require_clean_playtest_source
  require_current_package_build_id
  prepare_playtest_imports
  require_clean_playtest_source
  run_demo_contract
  run_playtest_contract
  build_windows_playtest
  build_macos_playtest
  build_linux_playtest
  require_clean_playtest_source
  write_playtest_manifest
}

build_full_rc() {
  require_clean_playtest_source
  require_current_package_build_id
  require_full_rc_text_server_data
  require_fresh_import_cache
  clear_full_rc_receipts
  prepare_playtest_imports
  require_clean_playtest_source
  build_windows
  build_macos
  build_linux
  require_clean_playtest_source
  write_full_rc_manifest
  require_clean_playtest_source
}

run_full_rc_export_guard_self_test() {
  local test_root
  test_root=$(mktemp -d "${TMPDIR:-/tmp}/gangnam-full-rc-guard.XXXXXX")
  PROJECT_DIR="$test_root"
  GODOT="$test_root/mock-godot"
  mkdir -p "$PROJECT_DIR/build/windows"
  printf '%s\n' \
    '#!/bin/bash' \
    'artifact="${@: -1}"' \
    'case "${MOCK_GODOT_MODE:-}" in' \
    '  no_write) exit 0 ;;' \
    '  error) mkdir -p "$(dirname "$artifact")"; printf fresh > "$artifact"; echo "SCRIPT ERROR: synthetic export failure"; exit 0 ;;' \
    '  missing_data) mkdir -p "$(dirname "$artifact")"; printf fresh > "$artifact"; echo "WARNING: Missing text server data, text display in the exported project might be broken!" >&2; exit 0 ;;' \
    '  success) mkdir -p "$(dirname "$artifact")"; printf fresh > "$artifact"; exit 0 ;;' \
    '  template) mkdir -p "$(dirname "$artifact")"; printf fresh > "$artifact"; echo "Using text server data from export templates."; exit 0 ;;' \
    '  embedded) mkdir -p "$(dirname "$artifact")"; printf fresh > "$artifact"; echo "Using editor embedded text server data, text display in the exported project might be broken if export template was built with different ICU version!"; exit 0 ;;' \
    '  *) exit 9 ;;' \
    'esac' > "$GODOT"
  chmod +x "$GODOT"
  local artifact="$PROJECT_DIR/build/windows/GangnamDream.exe"
  printf 'stale' > "$artifact"
  export MOCK_GODOT_MODE=no_write
  if run_retail_export "Windows" "$artifact" >/dev/null 2>&1; then
    echo "FULL_RC_EXPORT_GUARD_SELF_TEST_FAIL stale artifact accepted"
    rm -rf -- "$test_root"
    return 1
  fi
  export MOCK_GODOT_MODE=error
  if run_retail_export "Windows" "$artifact" >/dev/null 2>&1; then
    echo "FULL_RC_EXPORT_GUARD_SELF_TEST_FAIL error output accepted"
    rm -rf -- "$test_root"
    return 1
  fi
  export MOCK_GODOT_MODE=success
  if ! run_retail_export "Windows" "$artifact" >/dev/null 2>&1; then
    echo "FULL_RC_EXPORT_GUARD_SELF_TEST_FAIL valid fresh artifact rejected"
    rm -rf -- "$test_root"
    return 1
  fi
  export MOCK_GODOT_MODE=missing_data
  if run_retail_export "Windows" "$artifact" >/dev/null 2>&1; then
    echo "FULL_RC_EXPORT_GUARD_SELF_TEST_FAIL missing text server data accepted"
    rm -rf -- "$test_root"
    return 1
  fi
  local mode
  for mode in template embedded; do
    export MOCK_GODOT_MODE="$mode"
    if ! run_retail_export "Windows" "$artifact" >/dev/null 2>&1; then
      echo "FULL_RC_EXPORT_GUARD_SELF_TEST_FAIL valid $mode support data rejected"
      rm -rf -- "$test_root"
      return 1
    fi
  done
  unset MOCK_GODOT_MODE
  rm -rf -- "$test_root"
  echo "FULL_RC_EXPORT_GUARD_SELF_TEST_OK cases=6 stale=removed errors=rejected missing_data=rejected template/embedded=accepted"
}

case "$TARGET" in
  web)     build_web ;;
  macos)   build_macos ;;
  windows) build_windows ;;
  linux)   build_linux ;;
  demo-check) run_demo_contract ;;
  playtest-check) run_demo_contract; run_playtest_contract ;;
  windows-demo) run_demo_contract; build_windows_demo ;;
  macos-demo) run_demo_contract; build_macos_demo ;;
  linux-demo) run_demo_contract; build_linux_demo ;;
  windows-playtest) run_demo_contract; run_playtest_contract; build_windows_playtest ;;
  macos-playtest) run_demo_contract; run_playtest_contract; build_macos_playtest ;;
  linux-playtest) run_demo_contract; run_playtest_contract; build_linux_playtest ;;
  demo)     build_demo ;;
  playtest) build_playtest ;;
  full-rc)  build_full_rc ;;
  full-rc-self-test) run_full_rc_export_guard_self_test ;;
  all)     build_web; build_macos; build_windows; build_linux ;;
  *)
    echo "사용법: $0 [web|macos|windows|linux|all|full-rc|full-rc-self-test|demo|demo-check|windows-demo|macos-demo|linux-demo|playtest|playtest-check|windows-playtest|macos-playtest|linux-playtest]"
    exit 1
    ;;
esac

# Published deliveries in Downloads only. Never rotate failed builds or a self-test.
case "$TARGET" in
  macos|macos-demo|demo|full-rc|all)
    if [[ "$OSTYPE" == darwin* && -f "$HOME/Library/Application Support/GangnamDreamBuilds/retention.json" ]]; then
      python3 -IB "$PROJECT_DIR/tools/build_retention.py" --after-build ||
        echo "빌드는 성공했지만 이전 버전 보관은 완료되지 않았습니다." >&2
    fi
    ;;
esac

echo ""
echo "🎉 빌드 완료"
