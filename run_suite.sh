#!/usr/bin/env bash
set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: $0 <terminal_name>"
  echo "Run this inside the terminal you want to measure."
  echo "Example: $0 boxxy-mini"
  echo "Example: $0 ghostty"
  exit 1
fi

if ! [ -t 1 ]; then
  echo "Run this directly in a terminal, without redirecting its output." >&2
  exit 1
fi

cd "$(dirname "$0")"
NAME="$1"
OUTPUT_DIR="benchmark_results"
mkdir -p "$OUTPUT_DIR" data
read -r ROWS COLS < <(stty size < /dev/tty)

echo "=== [1/6] Generating Scaled Test Payloads ==="

# 1. Plain ASCII (50MB)
if [ ! -f "data/test_plain_50mb.txt" ]; then
  echo "Generating data/test_plain_50mb.txt (50MB)..."
  head -c 50M < <(base64 /dev/urandom 2>/dev/null) > data/test_plain_50mb.txt
fi

# 2. ANSI Truecolor (Scaled to 250,000 lines, ~22MB)
if [ ! -f "data/test_truecolor_scaled.txt" ]; then
  echo "Generating data/test_truecolor_scaled.txt (250k lines)..."
  python3 -c '
buf = []
for i in range(250000):
    r, g, b = (i * 7) % 256, (i * 13) % 256, (i * 23) % 256
    bg_r, bg_g, bg_b = 255 - r, 255 - g, 255 - b
    buf.append(f"\x1b[38;2;{r};{g};{b}m\x1b[48;2;{bg_r};{bg_g};{bg_b}m\x1b[1mLine {i:07d}: ANSI Truecolor stress test\x1b[0m\n")
with open("data/test_truecolor_scaled.txt", "w") as f:
    f.write("".join(buf))
'
fi

# 3. Unicode, Emojis, CJK, RTL (Scaled to 100,000 lines, ~10MB)
if [ ! -f "data/test_unicode_scaled.txt" ]; then
  echo "Generating data/test_unicode_scaled.txt (100k lines)..."
  python3 -c '
lines = [
    "⚡ 🚀 🦀 測試 🔥 👩‍💻 日本語 🏳️‍🌈 accents: café, naïve, résumé",
    "Box Drawing: ┌─┬┐ ╔═╦╗ │ │║ ╟─╫╢ └─┴┘ ╚═╩╝ ░▒▓█",
    "Math & Greek: ∀x ∈ ℝ: ∇ × B⃗ = μ₀J⃗ + μ₀ε₀(∂E⃗/∂t) αβγδεθλπσω",
    "Arabic & RTL / Ligatures: ==> <= -> != === >= السلام عليكم"
]
with open("data/test_unicode_scaled.txt", "w") as f:
    for i in range(100000):
        f.write(f"[{i:06d}] {lines[i % len(lines)]}\n")
'
fi

# 4. Long Line Wrapping (5,000 lines x 2,000 chars, ~10MB)
if [ ! -f "data/test_longlines.txt" ]; then
  echo "Generating data/test_longlines.txt..."
  python3 -c '
import string, random
chunk = "".join(random.choices(string.ascii_letters + string.digits, k=2000))
with open("data/test_longlines.txt", "w") as f:
    for _ in range(5000):
        f.write(chunk + "\n")
'
fi

# 5. Full-Screen TUI Redraws (5,000 frames at the current window size)
TUI_FILE="data/test_tui_${COLS}x${ROWS}.txt"
if [ ! -f "$TUI_FILE" ]; then
  echo "Generating $TUI_FILE (5000 frames)..."
  python3 -c '
import sys
cols, rows = int(sys.argv[1]), int(sys.argv[2])
with open(sys.argv[3], "w") as f:
    f.write("\x1b[?1049h\x1b[?25l")
    for frame in range(5000):
        char = chr(65 + (frame % 26))
        f.write("\x1b[H" + (char * cols + "\n") * (rows - 1))
        f.write(f"Frame {frame:05d}/5000")
    f.write("\x1b[?25h\x1b[?1049l")
' "$COLS" "$ROWS" "$TUI_FILE"
fi

echo "{\"size\": \"${COLS}x${ROWS}\"}" > "$OUTPUT_DIR/${NAME}_meta.json"

echo "=== [2/6] Test 1: Plain ASCII Throughput (50MB) ==="
hyperfine --show-output --warmup 2 --runs 5 \
  --export-json "$OUTPUT_DIR/${NAME}_1_plain.json" \
  'python3 send_and_wait.py data/test_plain_50mb.txt'

echo "=== [3/6] Test 2: ANSI Truecolor Parsing (250k lines) ==="
hyperfine --show-output --warmup 2 --runs 5 \
  --export-json "$OUTPUT_DIR/${NAME}_2_color.json" \
  'python3 send_and_wait.py data/test_truecolor_scaled.txt'

echo "=== [4/6] Test 3: Complex Unicode & Glyphs (100k lines) ==="
hyperfine --show-output --warmup 2 --runs 5 \
  --export-json "$OUTPUT_DIR/${NAME}_3_unicode.json" \
  'python3 send_and_wait.py data/test_unicode_scaled.txt'

echo "=== [5/6] Test 4: Long Line Wrapping (2000 cols) ==="
hyperfine --show-output --warmup 2 --runs 5 \
  --export-json "$OUTPUT_DIR/${NAME}_4_longlines.json" \
  'python3 send_and_wait.py data/test_longlines.txt'

echo "=== [6/6] Test 5: Full-screen TUI Redraws (5000 frames) ==="
hyperfine --show-output --warmup 2 --runs 5 \
  --export-json "$OUTPUT_DIR/${NAME}_5_tui.json" \
  "python3 send_and_wait.py $TUI_FILE"

echo "Done! All throughput tests saved to $OUTPUT_DIR/${NAME}_*.json"
echo "To compare terminals automatically: ./compare boxxy-mini ghostty"
