# local-coder

A 30B mixture-of-experts coder runs on this Mac's 32 GB and answers to opencode.

**Reviewed 2026-11-27** · 2026-07-01 → 2026-07-01 · 1 commit

- **What it is** — Project-local LM Studio and opencode config, a launcher, and a read-only brainstorm agent
- **Focus** — Agentic coding without cloud inference on an M1 Max with 32 GB
- **Learning outcome** — Load the 30B MoE at 32–64k context, switch agents mid-session, keep model IDs stable
- **Innovation** — Quantized KV cache, not smaller weights, buys the extra context; `--identifier` pins the opencode keys
- **Build** — one-day build, 1 commit

## Screenshots / evidence

No captured visual surface — local LM Studio launcher; the repo holds no UI capture

## Run

```sh
cd ~/Desktop/local-coder
./start.sh            # starts server, loads model @32k, opens opencode
CONTEXT=49152 ./start.sh
~/.lmstudio/bin/lms get lmstudio-community/Qwen3-Coder-30B-A3B-Instruct-MLX-4bit
curl -s http://127.0.0.1:1234/v1/models | python3 -m json.tool
```

## Details

Only 3 B of the 30 B parameters are active. A 4 B `-2507` model is wired for rare 256 k chats; keep `limit.context` in `opencode.json` at or below the loaded context.
