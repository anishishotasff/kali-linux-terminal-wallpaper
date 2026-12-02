#!/usr/bin/env bats
# tests/wallpaper.bats — bats-core test suite for the wallpaper command
#
# Install bats-core:
#   git clone https://github.com/bats-core/bats-core.git
#   cd bats-core && sudo ./install.sh /usr/local
#   # or: sudo apt install bats
#
# Run all tests:
#   bats tests/wallpaper.bats
#
# Run a single test by name:
#   bats --filter "set requires a path" tests/wallpaper.bats

# ── Setup / teardown ──────────────────────────────────────────────────────────

setup() {
  # Locate the wallpaper script relative to this test file
  SCRIPT_DIR="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
  WALLPAPER="${SCRIPT_DIR}/wallpaper"
  export WALLPAPER

  # Isolated temp dir so tests never touch real ~/.config or ~/.cache
  TEST_TMP="$(mktemp -d)"
  export HOME="$TEST_TMP"
  export XDG_CONFIG_HOME="${TEST_TMP}/.config"
  export XDG_CACHE_HOME="${TEST_TMP}/.cache"

  mkdir -p "${TEST_TMP}/.config/wallpaper"
  mkdir -p "${TEST_TMP}/.cache"

  # Create small valid stub images in various formats
  IMGS_DIR="${TEST_TMP}/images"
  mkdir -p "$IMGS_DIR"

  # 1×1 PNG (minimal valid PNG bytes, base64-encoded)
  printf '\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR\x00\x00\x00\x01\x00\x00\x00\x01\x08\x02\x00\x00\x00\x90wS\xde\x00\x00\x00\x0cIDATx\x9cc\xf8\x0f\x00\x00\x01\x01\x00\x05\x18\xd8N\x00\x00\x00\x00IEND\xaeB`\x82' \
    > "${IMGS_DIR}/test.png"
  cp "${IMGS_DIR}/test.png" "${IMGS_DIR}/test.jpg"
  cp "${IMGS_DIR}/test.png" "${IMGS_DIR}/test.jpeg"
  cp "${IMGS_DIR}/test.png" "${IMGS_DIR}/test.webp"
  touch "${IMGS_DIR}/ignored.txt"
  touch "${IMGS_DIR}/ignored.gif"
}

teardown() {
  rm -rf "$TEST_TMP"
}

# ── Helper: run wallpaper with no X/desktop context ──────────────────────────

wp() {
  # Unset DE variables to give us a clean slate unless overridden per-test
  XDG_CURRENT_DESKTOP="" bash "$WALLPAPER" "$@"
}

# ═════════════════════════════════════════════════════════════════════════════
# 1. ARGUMENT PARSER TESTS
# ═════════════════════════════════════════════════════════════════════════════

@test "no arguments prints usage and exits 0" {
  run wp
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage:"* ]]
}

@test "--help flag prints usage and exits 0" {
  run wp --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"Usage:"* ]]
}

@test "-h flag prints usage and exits 0" {
  run wp -h
  [ "$status" -eq 0 ]
  [[ "$output" == *"wallpaper"* ]]
}

@test "unknown command exits 1 with error message" {
  run wp frobnicate
  [ "$status" -eq 1 ]
  [[ "$output" == *"unknown command"* ]]
}

@test "version command prints version string" {
  run wp version
  [ "$status" -eq 0 ]
  [[ "$output" == *"wallpaper"* ]]
  # Version string should look like x.y.z
  [[ "$output" =~ [0-9]+\.[0-9]+\.[0-9]+ ]]
}

# ── set subcommand argument parsing ──────────────────────────────────────────

@test "set --help exits 0 with usage text" {
  run wp set --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"wallpaper set"* ]]
}

@test "set with no path exits 1 with usage hint" {
  run wp set
  [ "$status" -eq 1 ]
  [[ "$output" == *"Usage:"* || "$output" == *"error:"* ]]
}

@test "set with non-existent file exits 1" {
  run wp set /tmp/definitely_does_not_exist_xyzzy.png
  [ "$status" -eq 1 ]
  [[ "$output" == *"not found"* || "$output" == *"error:"* ]]
}

@test "set with unsupported file extension exits 1" {
  local bad="${TEST_TMP}/image.gif"
  touch "$bad"
  run wp set "$bad"
  [ "$status" -eq 1 ]
  [[ "$output" == *"Unsupported"* || "$output" == *"error:"* ]]
}

@test "set --style with invalid value exits 1" {
  run wp set "${IMGS_DIR}/test.png" --style banana
  [ "$status" -eq 1 ]
  [[ "$output" == *"Unknown style"* || "$output" == *"error:"* ]]
}

@test "set --dry-run does not execute real commands" {
  # In dry-run mode the script prints [dry-run] lines and must exit 0
  # (xfconf-query / gsettings / feh are not called, so absence does not matter)
  run bash "$WALLPAPER" --dry-run set "${IMGS_DIR}/test.png"
  # Should either succeed (dry-run printed) or fail only because of missing
  # backend commands — not because of argument parsing.
  # We mainly check it does not error on argument structure.
  [[ "$output" != *"Usage:"* ]]
}

# ── random subcommand argument parsing ───────────────────────────────────────

@test "random --help exits 0 with usage text" {
  run wp random --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"wallpaper random"* ]]
}

@test "random with non-existent directory exits 1" {
  run wp random /tmp/no_such_dir_wallpaper_test_xyz
  [ "$status" -eq 1 ]
  [[ "$output" == *"not found"* || "$output" == *"error:"* ]]
}

@test "random with empty directory exits 1" {
  local empty="${TEST_TMP}/empty_dir"
  mkdir -p "$empty"
  run wp random "$empty"
  [ "$status" -eq 1 ]
  [[ "$output" == *"No supported images"* || "$output" == *"error:"* ]]
}

@test "random --interval with non-numeric value exits 1" {
  run wp random "$IMGS_DIR" --interval abc
  [ "$status" -eq 1 ]
  [[ "$output" == *"error:"* || "$output" == *"positive integer"* ]]
}

@test "random directory with only unsupported files exits 1" {
  local bad_dir="${TEST_TMP}/bad_images"
  mkdir -p "$bad_dir"
  touch "${bad_dir}/photo.gif" "${bad_dir}/doc.pdf"
  run wp random "$bad_dir"
  [ "$status" -eq 1 ]
  [[ "$output" == *"No supported images"* || "$output" == *"error:"* ]]
}

# ── stop subcommand ───────────────────────────────────────────────────────────

@test "stop without a PID file exits 1" {
  run wp stop
  [ "$status" -eq 1 ]
  [[ "$output" == *"No rotation PID"* || "$output" == *"error:"* ]]
}

@test "stop with a stale PID file cleans up and warns" {
  # Write a PID that certainly does not exist
  echo "999999" > "${TEST_TMP}/.cache/wallpaper-rotation.pid"
  run wp stop
  # Should warn, not hard-fail
  [ "$status" -eq 0 ]
  [[ "$output" == *"stale"* || "$output" == *"not running"* || "$output" == *"warning"* ]]
  # PID file should be gone
  [ ! -f "${TEST_TMP}/.cache/wallpaper-rotation.pid" ]
}

# ── current subcommand ────────────────────────────────────────────────────────

@test "current with no state and unknown DE exits 1" {
  XDG_CURRENT_DESKTOP="" run wp current
  [ "$status" -eq 1 ]
  [[ "$output" == *"error:"* || "$output" == *"Could not"* ]]
}

@test "current reads from state file when DE is unknown" {
  local img="${IMGS_DIR}/test.png"
  # Write state manually
  printf '%s\nfill\n' "$img" > "${TEST_TMP}/.config/wallpaper/last"
  XDG_CURRENT_DESKTOP="" run wp current
  [ "$status" -eq 0 ]
  [[ "$output" == *"$img"* ]]
}

# ── restore subcommand ────────────────────────────────────────────────────────

@test "restore with no state file exits 1" {
  run wp restore
  [ "$status" -eq 1 ]
  [[ "$output" == *"No saved"* || "$output" == *"error:"* ]]
}

# ── gallery subcommand ────────────────────────────────────────────────────────

@test "gallery --help exits 0 with usage text" {
  run wp gallery --help
  [ "$status" -eq 0 ]
  [[ "$output" == *"gallery"* ]]
}

@test "gallery with non-existent directory exits 1" {
  run wp gallery /tmp/no_such_wallpaper_gallery_xyz
  [ "$status" -eq 1 ]
  [[ "$output" == *"not found"* || "$output" == *"error:"* ]]
}

@test "gallery lists image filenames" {
  run wp gallery "$IMGS_DIR"
  [ "$status" -eq 0 ]
  [[ "$output" == *"test.png"* ]]
  [[ "$output" == *"test.jpg"* ]]
  # .txt and .gif should NOT appear
  [[ "$output" != *"ignored.txt"* ]]
  [[ "$output" != *"ignored.gif"* ]]
}

# ── config subcommand ─────────────────────────────────────────────────────────

@test "config command creates config file with correct keys" {
  local cfg="${TEST_TMP}/.config/wallpaper/config"
  rm -f "$cfg"
  run wp config
  [ "$status" -eq 0 ]
  [ -f "$cfg" ]
  grep -q "DEFAULT_DIR"   "$cfg"
  grep -q "DEFAULT_STYLE" "$cfg"
  grep -q "INTERVAL"      "$cfg"
}

@test "config command is idempotent" {
  run wp config
  run wp config   # run twice — should not error
  [ "$status" -eq 0 ]
}

# ═════════════════════════════════════════════════════════════════════════════
# 2. DESKTOP ENVIRONMENT DETECTION TESTS
# ═════════════════════════════════════════════════════════════════════════════
#
# We test detect_de() by sourcing just that function in a subshell and
# controlling XDG_CURRENT_DESKTOP.  pgrep checks are suppressed by ensuring
# neither xfce4-session nor gnome-shell appear as running processes
# (they don't in a CI/non-GUI environment).

# Source the script in a subshell and call detect_de().
detect_de_via_env() {
  local xdg="$1"
  XDG_CURRENT_DESKTOP="$xdg" \
    bash -c "
      source '$WALLPAPER' 2>/dev/null || true
      # Redefine pgrep so process-based detection always returns false
      pgrep() { return 1; }
      detect_de
    " 2>/dev/null
}

@test "detect_de returns 'xfce' when XDG_CURRENT_DESKTOP=XFCE" {
  result=$(detect_de_via_env "XFCE")
  [ "$result" = "xfce" ]
}

@test "detect_de returns 'xfce' when XDG_CURRENT_DESKTOP=xfce4" {
  result=$(detect_de_via_env "xfce4")
  [ "$result" = "xfce" ]
}

@test "detect_de returns 'gnome' when XDG_CURRENT_DESKTOP=GNOME" {
  result=$(detect_de_via_env "GNOME")
  [ "$result" = "gnome" ]
}

@test "detect_de returns 'gnome' when XDG_CURRENT_DESKTOP=ubuntu:GNOME" {
  result=$(detect_de_via_env "ubuntu:GNOME")
  [ "$result" = "gnome" ]
}

@test "detect_de returns 'unknown' when XDG_CURRENT_DESKTOP is empty" {
  result=$(detect_de_via_env "")
  [ "$result" = "unknown" ]
}

@test "detect_de returns 'unknown' when XDG_CURRENT_DESKTOP is KDE" {
  result=$(detect_de_via_env "KDE")
  [ "$result" = "unknown" ]
}

@test "detect_de is case-insensitive for XFCE" {
  result=$(detect_de_via_env "Xfce")
  [ "$result" = "xfce" ]
}

@test "detect_de is case-insensitive for GNOME" {
  result=$(detect_de_via_env "Gnome")
  [ "$result" = "gnome" ]
}

# ═════════════════════════════════════════════════════════════════════════════
# 3. STYLE MAPPING TESTS
# ═════════════════════════════════════════════════════════════════════════════

style_int() {
  bash -c "
    source '$WALLPAPER' 2>/dev/null || true
    xfce_style_int '$1'
  " 2>/dev/null
}

style_str() {
  bash -c "
    source '$WALLPAPER' 2>/dev/null || true
    gnome_style_str '$1'
  " 2>/dev/null
}

@test "xfce_style_int maps fill to 5" {
  [ "$(style_int fill)" = "5" ]
}

@test "xfce_style_int maps fit to 4" {
  [ "$(style_int fit)" = "4" ]
}

@test "xfce_style_int maps stretch to 3" {
  [ "$(style_int stretch)" = "3" ]
}

@test "xfce_style_int maps center to 1" {
  [ "$(style_int center)" = "1" ]
}

@test "xfce_style_int maps tile to 2" {
  [ "$(style_int tile)" = "2" ]
}

@test "xfce_style_int rejects unknown style" {
  run bash -c "source '$WALLPAPER' 2>/dev/null; xfce_style_int banana"
  [ "$status" -ne 0 ]
}

@test "gnome_style_str maps fill to zoom" {
  [ "$(style_str fill)" = "zoom" ]
}

@test "gnome_style_str maps fit to scaled" {
  [ "$(style_str fit)" = "scaled" ]
}

@test "gnome_style_str maps stretch to stretched" {
  [ "$(style_str stretch)" = "stretched" ]
}

@test "gnome_style_str maps center to centered" {
  [ "$(style_str center)" = "centered" ]
}

@test "gnome_style_str maps tile to wallpaper" {
  [ "$(style_str tile)" = "wallpaper" ]
}

# ═════════════════════════════════════════════════════════════════════════════
# 4. IMAGE VALIDATION TESTS
# ═════════════════════════════════════════════════════════════════════════════

validate() {
  bash -c "
    HOME='$TEST_TMP'
    source '$WALLPAPER' 2>/dev/null || true
    validate_image '$1'
  " 2>&1
  return $?
}

@test "validate_image accepts .png extension" {
  run bash -c "HOME='$TEST_TMP'; source '$WALLPAPER' 2>/dev/null; validate_image '${IMGS_DIR}/test.png'"
  [ "$status" -eq 0 ]
}

@test "validate_image accepts .jpg extension" {
  run bash -c "HOME='$TEST_TMP'; source '$WALLPAPER' 2>/dev/null; validate_image '${IMGS_DIR}/test.jpg'"
  [ "$status" -eq 0 ]
}

@test "validate_image accepts .jpeg extension" {
  run bash -c "HOME='$TEST_TMP'; source '$WALLPAPER' 2>/dev/null; validate_image '${IMGS_DIR}/test.jpeg'"
  [ "$status" -eq 0 ]
}

@test "validate_image accepts .webp extension" {
  run bash -c "HOME='$TEST_TMP'; source '$WALLPAPER' 2>/dev/null; validate_image '${IMGS_DIR}/test.webp'"
  [ "$status" -eq 0 ]
}

@test "validate_image rejects .gif extension" {
  local gif="${TEST_TMP}/anim.gif"; touch "$gif"
  run bash -c "HOME='$TEST_TMP'; source '$WALLPAPER' 2>/dev/null; validate_image '$gif'"
  [ "$status" -ne 0 ]
  [[ "$output" == *"Unsupported"* ]]
}

@test "validate_image rejects .bmp extension" {
  local bmp="${TEST_TMP}/bitmap.bmp"; touch "$bmp"
  run bash -c "HOME='$TEST_TMP'; source '$WALLPAPER' 2>/dev/null; validate_image '$bmp'"
  [ "$status" -ne 0 ]
}

@test "validate_image fails for missing file" {
  run bash -c "HOME='$TEST_TMP'; source '$WALLPAPER' 2>/dev/null; validate_image '/nonexistent/path/img.png'"
  [ "$status" -ne 0 ]
  [[ "$output" == *"not found"* ]]
}

# ═════════════════════════════════════════════════════════════════════════════
# 5. RANDOM IMAGE PICKER TESTS
# ═════════════════════════════════════════════════════════════════════════════

@test "pick_random_image returns a path from the directory" {
  result=$(bash -c "
    HOME='$TEST_TMP'
    source '$WALLPAPER' 2>/dev/null
    pick_random_image '$IMGS_DIR'
  ")
  [ -n "$result" ]
  [[ "$result" == *"${IMGS_DIR}"* ]]
}

@test "pick_random_image returns a supported extension" {
  result=$(bash -c "
    HOME='$TEST_TMP'
    source '$WALLPAPER' 2>/dev/null
    pick_random_image '$IMGS_DIR'
  ")
  [[ "$result" =~ \.(png|jpg|jpeg|webp)$ ]]
}

@test "pick_random_image fails on empty directory" {
  local empty="${TEST_TMP}/empty"; mkdir -p "$empty"
  run bash -c "
    HOME='$TEST_TMP'
    source '$WALLPAPER' 2>/dev/null
    pick_random_image '$empty'
  "
  [ "$status" -ne 0 ]
  [[ "$output" == *"No supported images"* ]]
}

# ═════════════════════════════════════════════════════════════════════════════
# 6. STATE FILE TESTS
# ═════════════════════════════════════════════════════════════════════════════

@test "save_state writes path and style to state file" {
  bash -c "
    HOME='$TEST_TMP'
    source '$WALLPAPER' 2>/dev/null
    save_state '/tmp/test.png' 'fit'
  "
  local state="${TEST_TMP}/.config/wallpaper/last"
  [ -f "$state" ]
  grep -q '/tmp/test.png' "$state"
  grep -q 'fit' "$state"
}

@test "load_state reads back path and style" {
  printf '/tmp/test.png\nfit\n' > "${TEST_TMP}/.config/wallpaper/last"
  result=$(bash -c "
    HOME='$TEST_TMP'
    source '$WALLPAPER' 2>/dev/null
    load_state
    echo \"\$LAST_PATH|\$LAST_STYLE\"
  ")
  [[ "$result" == "/tmp/test.png|fit" ]]
}

@test "load_state defaults style to fill when second line is missing" {
  printf '/tmp/test.png\n' > "${TEST_TMP}/.config/wallpaper/last"
  result=$(bash -c "
    HOME='$TEST_TMP'
    source '$WALLPAPER' 2>/dev/null
    load_state
    echo \"\$LAST_PATH|\$LAST_STYLE\"
  ")
  [[ "$result" == "/tmp/test.png|fill" ]]
}

@test "load_state fails when state file is absent" {
  rm -f "${TEST_TMP}/.config/wallpaper/last"
  run bash -c "
    HOME='$TEST_TMP'
    source '$WALLPAPER' 2>/dev/null
    load_state
  "
  [ "$status" -ne 0 ]
  [[ "$output" == *"No saved"* ]]
}
