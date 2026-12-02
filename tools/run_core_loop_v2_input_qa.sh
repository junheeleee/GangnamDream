#!/usr/bin/env bash
set -euo pipefail

qa_timeout_seconds="${GANGNAM_QA_TIMEOUT_SECONDS:-720}"
run_qa_limited() {
  if command -v gtimeout >/dev/null 2>&1; then
    gtimeout "${qa_timeout_seconds}" "$@"
  elif command -v timeout >/dev/null 2>&1; then
    timeout "${qa_timeout_seconds}" "$@"
  elif command -v perl >/dev/null 2>&1; then
    perl -e '$seconds = shift; alarm $seconds; exec @ARGV' \
      "${qa_timeout_seconds}" "$@"
  else
    "$@"
  fi
}

# A recursive engine error can otherwise duplicate gigabytes through Godot's
# own log and tee before a developer can stop it. Normal route evidence is far
# below this per-file ceiling; hitting it is always a failed QA run.
ulimit -f "${GANGNAM_QA_MAX_FILE_BLOCKS:-32768}" 2>/dev/null || true

mode="${1:-}"
case "${mode}" in
  modal-priority-ko-gamepad)
    qa_args=(--qa=core-loop-v2-gamepad --lang=ko --pad=playstation --modal-priority-only)
    marker="CORE_LOOP_V2_MODAL_PRIORITY_OK device=gamepad lang=ko fixture=controlled-w17"
    ;;
  modal-priority-en-keyboard)
    qa_args=(--qa=core-loop-v2-keyboard --lang=en --modal-priority-only)
    marker="CORE_LOOP_V2_MODAL_PRIORITY_OK device=keyboard lang=en fixture=controlled-w17"
    ;;
  *)
    echo "Retired weekly-board route. Run python3 tools/run_story_demo_input.py pad or keyboard." >&2
    exit 2
    ;;
esac

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
project_root="$(cd "${script_dir}/.." && pwd)"
qa_root="$(mktemp -d "${TMPDIR:-/tmp}/gangnamdream-v2-${mode}.XXXXXX")"
output_dir="${GANGNAM_QA_OUT:-${qa_root}/shots}"
log_path="${GANGNAM_QA_LOG:-${qa_root}/${mode}.log}"
godot_bin="${GODOT:-godot}"

isolated_user_dir="${qa_root}/game-user"
mkdir -p "${output_dir}" "$(dirname "${log_path}")" "${isolated_user_dir}"
if [[ "${godot_bin}" == */* ]]; then
  if [[ ! -x "${godot_bin}" ]]; then
    echo "Godot executable is not available: ${godot_bin}" >&2
    exit 2
  fi
elif ! command -v "${godot_bin}" >/dev/null 2>&1; then
  echo "Godot executable is not on PATH: ${godot_bin}" >&2
  exit 2
fi

cd "${project_root}"
qa_command=("${godot_bin}" --headless --audio-driver Dummy
  --log-file "${qa_root}/godot.log"
  --resolution 1280x800 res://tools/ScreenshotQA.tscn --
  "${qa_args[@]}"
  --demo-build --core-loop-v2-playtest-build --qa-isolated-user-data
)
XDG_DATA_HOME="${qa_root}/data" \
XDG_CONFIG_HOME="${qa_root}/config" \
XDG_CACHE_HOME="${qa_root}/cache" \
GANGNAM_QA_OUT="${output_dir}" \
GANGNAM_QA_USER_DIR="${isolated_user_dir}" \
  run_qa_limited "${qa_command[@]}" \
    2>&1 | tee "${log_path}"

grep -F "${marker}" "${log_path}" >/dev/null
runtime_error_pattern='ERROR:|SCRIPT ERROR|Parse Error|Compile Error|Failed to load script'
if {
  grep -iE "${runtime_error_pattern}" "${log_path}" 2>/dev/null
  grep -iE "${runtime_error_pattern}" "${qa_root}/godot.log" 2>/dev/null
} | grep -viE 'ERROR: [0-9]+ resources still in use at exit' >/dev/null; then
  echo "Core Loop V2 QA printed an engine/script error despite its success marker:" >&2
  {
    grep -iE "${runtime_error_pattern}" "${log_path}" 2>/dev/null
    grep -iE "${runtime_error_pattern}" "${qa_root}/godot.log" 2>/dev/null
  } | grep -viE 'ERROR: [0-9]+ resources still in use at exit' \
    | sed 's/^/  /' >&2
  exit 1
fi
echo "CORE_LOOP_V2_QA_EVIDENCE mode=${mode} log=${log_path} shots=${output_dir}"
