#!/usr/bin/env bash
# Runs every project check in order and keeps going when one fails:
#   1. gdformat --check   2. gdlint   3. Godot headless import
#   4. compile every script (catches type errors in scripts nothing uses yet)   5. GUT tests
#   6. when all of those passed: export the Android debug APK and copy it to Downloads
# Prints one line per check, then the first lines of each failure.
# Exit code: the number of checks that failed (0 = all passed). Missing tools are
# reported as SKIPPED and do not count as failures.
#
# Usage: tools/check.sh            (from anywhere inside the project)
#        GODOT=/path/to/godot tools/check.sh   when godot is not on PATH
#        SKIP_APK=1 tools/check.sh             to skip the APK
#        DOWNLOADS_DIR=/some/folder tools/check.sh   to copy the APK somewhere else
# Downloads is the Windows one under WSL, otherwise the Linux one.

set -u
cd "$(dirname "$0")/.." || exit 1

GODOT="${GODOT:-godot}"
GD_DIRS=(scripts scenes tests tools)
LOG_DIR="$(mktemp -d "${TMPDIR:-/tmp}/sacred-lantern-checks.XXXXXX")"
EXCERPT_LINES=20
failed=0
summary=()
details=()

strip_colours() {
	sed -r 's/\x1b\[[0-9;]*[A-Za-z]//g'
}

record() { # name, result, [log file, [line filter, [max lines]]]: the excerpt shows on FAIL
	summary+=("$(printf '%-16s %s' "$1" "$2")")
	if [[ "$2" == FAIL* ]]; then
		failed=$((failed + 1))
		details+=("---- $1 (full log: $3) ----")
		details+=("$(grep -E "${4:-.}" "$3" | head -n "${5:-$EXCERPT_LINES}")")
	fi
}

# 1. Formatting
if command -v gdformat > /dev/null; then
	if gdformat --check "${GD_DIRS[@]}" > "$LOG_DIR/format.log" 2>&1; then
		record "gdformat" "pass"
	else
		record "gdformat" "FAIL (run: gdformat ${GD_DIRS[*]})" "$LOG_DIR/format.log"
	fi
else
	record "gdformat" "SKIPPED: not installed (pipx install \"gdtoolkit==4.*\")"
fi

# 2. Lint
if command -v gdlint > /dev/null; then
	if gdlint "${GD_DIRS[@]}" > "$LOG_DIR/lint.log" 2>&1; then
		record "gdlint" "pass"
	else
		record "gdlint" "FAIL" "$LOG_DIR/lint.log" "Error|error"
	fi
else
	record "gdlint" "SKIPPED: not installed (pipx install \"gdtoolkit==4.*\")"
fi

# 3, 4 and 5 need Godot.
if ! command -v "$GODOT" > /dev/null; then
	record "godot import" "SKIPPED: godot not found (set GODOT=/path/to/godot)"
	record "compile scripts" "SKIPPED: godot not found"
	record "GUT tests" "SKIPPED: godot not found"
else
	# 3. Import: --import waits for every resource to finish importing, then quits.
	"$GODOT" --headless --path . --import 2>&1 | strip_colours > "$LOG_DIR/import.log"
	if grep -qE "^(SCRIPT )?ERROR" "$LOG_DIR/import.log"; then
		record "godot import" "FAIL" "$LOG_DIR/import.log" "ERROR|at: "
	else
		record "godot import" "pass"
	fi

	# 4. Compile: Godot only reports a broken script when something loads it.
	"$GODOT" --headless --path . -s res://tools/compile_scripts.gd 2>&1 \
		| strip_colours > "$LOG_DIR/compile.log"
	if [[ ${PIPESTATUS[0]} -eq 0 ]]; then
		record "compile scripts" "pass"
	else
		record "compile scripts" "FAIL" "$LOG_DIR/compile.log" \
			"SCRIPT ERROR|Script failed|Compiled|at: "
	fi

	# 5. Tests
	if [[ ! -f addons/gut/gut_cmdln.gd ]]; then
		record "GUT tests" "SKIPPED: addons/gut is missing"
	else
		"$GODOT" --headless --path . -s addons/gut/gut_cmdln.gd \
			-gdir=res://tests -ginclude_subdirs -gexit 2>&1 | strip_colours > "$LOG_DIR/gut.log"
		gut_status=${PIPESTATUS[0]}
		totals="$(grep -E "^(Tests|Passing Tests|Failing Tests|Asserts) " "$LOG_DIR/gut.log" | tr -s ' ' | paste -sd ',' -)"
		if [[ $gut_status -eq 0 ]] && grep -q "All tests passed" "$LOG_DIR/gut.log"; then
			record "GUT tests" "pass ($totals)"
		else
			# The run summary at the end names each failing test, its assertion and line.
			sed -n '/^= Run Summary/,$p' "$LOG_DIR/gut.log" > "$LOG_DIR/gut_summary.log"
			[[ -s "$LOG_DIR/gut_summary.log" ]] || cp "$LOG_DIR/gut.log" "$LOG_DIR/gut_summary.log"
			# Every failing test by name, then the first assertions that failed.
			{
				echo "Failing tests:"
				grep -E "^res://|^- test_" "$LOG_DIR/gut_summary.log"
				echo "First failures:"
				grep -E "\[Failed\]|at line|SCRIPT ERROR|^ERROR" "$LOG_DIR/gut_summary.log" \
					| head -n "$EXCERPT_LINES"
			} > "$LOG_DIR/gut_excerpt.log"
			record "GUT tests" "FAIL ($totals)" "$LOG_DIR/gut_excerpt.log" "." 200
		fi
	fi
fi

# The value of key in the first export preset for platform, from export_presets.cfg.
preset_value() { # platform, key
	awk -v platform="$1" -v key="$2" '
		/^\[preset\.[0-9]+\]$/ { in_preset = 1; found = 0; value = ""; next }
		/^\[/ { in_preset = 0 }
		in_preset && $0 == "platform=\"" platform "\"" { found = 1 }
		in_preset && index($0, key "=") == 1 { value = substr($0, length(key) + 2) }
		in_preset && found && value != "" { gsub(/"/, "", value); print value; exit }
	' export_presets.cfg
}

downloads_dir() {
	if [[ -n "${DOWNLOADS_DIR:-}" ]]; then
		echo "$DOWNLOADS_DIR"
	elif command -v wslpath > /dev/null && command -v cmd.exe > /dev/null; then
		echo "$(wslpath "$(cmd.exe /c 'echo %USERPROFILE%' 2> /dev/null | tr -d '\r')")/Downloads"
	elif command -v xdg-user-dir > /dev/null; then
		xdg-user-dir DOWNLOAD
	else
		echo "$HOME/Downloads"
	fi
}

# 6. Android debug APK, only from a build whose checks all passed.
if [[ -n "${SKIP_APK:-}" ]]; then
	record "android apk" "SKIPPED: SKIP_APK is set"
elif [[ $failed -gt 0 ]]; then
	record "android apk" "SKIPPED: a check failed"
elif ! command -v "$GODOT" > /dev/null; then
	record "android apk" "SKIPPED: godot not found"
else
	preset="$(preset_value Android name)"
	apk="$(preset_value Android export_path)"
	if [[ -z "$preset" || -z "$apk" ]]; then
		record "android apk" "SKIPPED: no Android preset in export_presets.cfg"
	else
		mkdir -p "$(dirname "$apk")"
		rm -f "$apk"
		"$GODOT" --headless --path . --export-debug "$preset" "$PWD/$apk" 2>&1 \
			| strip_colours > "$LOG_DIR/apk.log"
		export_status=${PIPESTATUS[0]}
		target="$(downloads_dir)"
		if grep -qiE "no export template|templates? (not found|missing)|android sdk" \
			"$LOG_DIR/apk.log" && [[ ! -f "$apk" ]]; then
			record "android apk" "SKIPPED: Android export templates or SDK not set up in Godot"
		elif [[ $export_status -ne 0 || ! -f "$apk" ]]; then
			rm -f "$apk"
			record "android apk" "FAIL (export)" "$LOG_DIR/apk.log" "ERROR|error|at: "
		elif mkdir -p "$target" && cp "$apk" "$target/" 2> "$LOG_DIR/apk_copy.log"; then
			record "android apk" "pass ($(du -h "$apk" | cut -f1), copied to $target)"
		else
			record "android apk" "FAIL (copy to $target)" "$LOG_DIR/apk_copy.log"
		fi
	fi
fi

printf '%s\n' "${summary[@]}"
if [[ $failed -gt 0 ]]; then
	echo
	printf '%s\n' "${details[@]}"
	echo
	echo "Logs: $LOG_DIR"
else
	rm -rf "$LOG_DIR"
fi
exit "$failed"
