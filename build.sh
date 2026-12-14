#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ASAR_BIN="${ASAR_BIN:-asar}"
EXPECTED_USA_MD5="120abf304f0c40fe059f6a192ed4f947"

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: $0 <path_to_DKC3_USA.sfc> [output_rom.sfc]" >&2
  exit 1
fi

INPUT_ROM="$1"
OUTPUT_ROM="${2:-$SCRIPT_DIR/Project_Pacifica_Alpha.sfc}"

if [[ ! -f "$INPUT_ROM" ]]; then
  echo "Error: Input ROM not found: $INPUT_ROM" >&2
  exit 1
fi

if ! command -v python3 >/dev/null 2>&1; then
  echo "Error: python3 is required." >&2
  exit 1
fi

if ! command -v "$ASAR_BIN" >/dev/null 2>&1 && [[ ! -x "$ASAR_BIN" ]]; then
  echo "Error: asar binary not found (checked '$ASAR_BIN'). Install Asar (v1.81+) or set ASAR_BIN=/path/to/asar." >&2
  exit 1
fi

ROM_SIZE="$(wc -c < "$INPUT_ROM" | tr -d ' ')"
if [[ "$ROM_SIZE" -eq 4194816 ]]; then
  echo "Warning: Detected 512-byte SMC header. Stripping header into temporary copy..."
elif [[ "$ROM_SIZE" -ne 4194304 ]]; then
  echo "Warning: Expected unheadered 4 MB (4194304 bytes) DKC3 (USA) v1.0 ROM, got $ROM_SIZE bytes." >&2
fi

if command -v md5 >/dev/null 2>&1; then
  ACTUAL_MD5="$(md5 -q "$INPUT_ROM")"
elif command -v md5sum >/dev/null 2>&1; then
  ACTUAL_MD5="$(md5sum "$INPUT_ROM" | awk '{print $1}')"
else
  ACTUAL_MD5="unknown"
fi

if [[ "$ACTUAL_MD5" != "unknown" && "$ACTUAL_MD5" != "$EXPECTED_USA_MD5" ]]; then
  echo "Warning: Input ROM MD5 ($ACTUAL_MD5) differs from clean DKC3 (USA) v1.0 ($EXPECTED_USA_MD5)." >&2
fi

TEMP_MAINMAP_PATH="$SCRIPT_DIR/assets/Pacifica_MainMapPath.bin"
cleanup() {
  rm -f "$TEMP_MAINMAP_PATH"
}
trap cleanup EXIT

echo "1/3 Generating Main Map path tiles from your clean DKC3 (USA) ROM..."
python3 "$SCRIPT_DIR/scripts/generate_mainmap_path.py" "$INPUT_ROM" "$TEMP_MAINMAP_PATH"

echo "2/3 Copying base ROM to $OUTPUT_ROM..."
if [[ "$ROM_SIZE" -eq 4194816 ]]; then
  dd if="$INPUT_ROM" of="$OUTPUT_ROM" bs=512 skip=1 status=none
else
  cp "$INPUT_ROM" "$OUTPUT_ROM"
fi
chmod u+w "$OUTPUT_ROM"

echo "3/3 Applying Project: Pacifica patch with Asar..."
"$ASAR_BIN" --fix-checksum=on "$SCRIPT_DIR/patch/build.asm" "$OUTPUT_ROM"

echo ""
echo "Success! Built: $OUTPUT_ROM"
