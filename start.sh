#!/usr/bin/env bash
# Launch the local Qwen3-Coder stack: LM Studio server -> load model -> opencode.
# Self-contained. Reads the opencode.json in this same folder.
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# --- locate the lms CLI (bootstrapped path first, then the app bundle) ---
if [ -x "$HOME/.lmstudio/bin/lms" ]; then
  LMS="$HOME/.lmstudio/bin/lms"
elif [ -x "/Applications/LM Studio.app/Contents/Resources/app/.webpack/lms" ]; then
  LMS="/Applications/LM Studio.app/Contents/Resources/app/.webpack/lms"
else
  echo "ERROR: lms CLI not found. Install LM Studio from https://lmstudio.ai and open it once." >&2
  exit 1
fi

# Model + runtime config. Bump CONTEXT only as far as your RAM allows (see README).
MODEL_KEY="Qwen3-Coder-30B-A3B-Instruct-MLX-4bit"
SERVED_ID="qwen-coder"     # must match the model key in opencode.json
CONTEXT="${CONTEXT:-32768}" # override per-run:  CONTEXT=49152 ./start.sh

# --- 1. start the OpenAI-compatible server on :1234 (idempotent) ---
echo ">> starting LM Studio server on :1234"
"$LMS" server start --port 1234 >/dev/null 2>&1 || true

# --- 2. make sure the model is downloaded ---
if ! "$LMS" ls 2>/dev/null | grep -qi "Qwen3-Coder-30B-A3B"; then
  echo "ERROR: model not downloaded. Get it with:" >&2
  echo "    \"$LMS\" get lmstudio-community/Qwen3-Coder-30B-A3B-Instruct-MLX-4bit" >&2
  echo "  (or use the search tab in the LM Studio app)" >&2
  exit 1
fi

# --- 3. load it with a stable identifier (skip if already loaded) ---
if ! "$LMS" ps 2>/dev/null | grep -qi "$SERVED_ID"; then
  echo ">> loading $MODEL_KEY  (context=$CONTEXT, id=$SERVED_ID)"
  "$LMS" load "$MODEL_KEY" --identifier "$SERVED_ID" -c "$CONTEXT" --gpu max -y
else
  echo ">> model '$SERVED_ID' already loaded"
fi

# --- 4. launch opencode against the local config ---
echo ">> launching opencode"
cd "$HERE"
exec opencode
