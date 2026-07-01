# local-coder — Qwen3-Coder on LM Studio + opencode

A self-contained local coding stack for this Mac (**M1 Max, 32 GB**). It runs
**Qwen3-Coder-30B-A3B-Instruct** locally via LM Studio's MLX engine and drives it
through **opencode** for agentic work across Go, Elixir, Nim, Scala, Rails,
JS/TS, Kotlin, Swift, and Python.

Everything lives in this folder. The project-local `opencode.json` is read only when
you run opencode **from here** — your global `~/.config/opencode/opencode.json` is
untouched.

---

## Why this model (the honest picture)

The model weights are the small part — **the KV cache is what eats your 32 GB at high
context.** That forces a tradeoff:

| Goal | Model | Context that fits 32 GB |
|---|---|---|
| **Best agentic coder** (this setup's default) | Qwen3-Coder-30B-A3B (MLX 4-bit, ~17 GB) | **~32 k** safe · ~64 k with KV quant |
| Full 256 k context, one-time chats | Qwen3-4B-Instruct-2507 (~2.5 GB) | 256 k (weaker at multi-file coding) |

The 30B is a **Mixture-of-Experts with only 3 B active params**, so it runs fast on the
M1 Max while reasoning like a 30B. It can't hold 256 k on 32 GB — but 32–64 k covers
the vast majority of agentic coding sessions. For the rare huge-context one-shot, the
optional 4B model (`qwen-256k`) is wired up and ready (see below).

> Note: "Qwen 3.6" isn't a real release — these are **Qwen3**. The 256 k variant is the
> July **`-2507`** refresh of Qwen3-4B-Instruct.

---

## One-time setup

1. **Open the LM Studio app once** (it registers the runtime; the CLI needs this).
2. **Download the model** — in the app's search tab, or:
   ```sh
   ~/.lmstudio/bin/lms get lmstudio-community/Qwen3-Coder-30B-A3B-Instruct-MLX-4bit
   ```
   (~17 GB. If `~/.lmstudio/bin/lms` doesn't exist yet, run LM Studio once, then
   `"/Applications/LM Studio.app/Contents/Resources/app/.webpack/lms" bootstrap`.)
3. Make the launcher executable: `chmod +x start.sh` (already done).

---

## Daily use

```sh
cd ~/Desktop/local-coder
./start.sh            # starts server, loads model @32k, opens opencode
```

Want more context for one session (uses more RAM):
```sh
CONTEXT=49152 ./start.sh
```

`start.sh` is idempotent — it won't double-load a model that's already up.

---

## Tuning context vs. RAM

Default is **32 k** (`CONTEXT=32768`), which fits comfortably with the default fp16 KV
cache. To go higher, lower the KV cache precision so it fits:

- **~64 k:** in LM Studio, open the model's load settings and set **K/V Cache
  Quantization → Q8**, then launch with `CONTEXT=65536 ./start.sh`.
- **Bigger one-time chats (true 256 k):** download the small model and switch to it:
  ```sh
  ~/.lmstudio/bin/lms get lmstudio-community/Qwen3-4B-Instruct-2507-MLX-4bit
  ~/.lmstudio/bin/lms load Qwen3-4B-Instruct-2507-MLX-4bit --identifier qwen-256k -c 262144 --gpu max -y
  ```
  Then in opencode run `/models` and pick **qwen-256k**.

⚠️ Keep `limit.context` in `opencode.json` **≤** the context you actually loaded, or
opencode will overflow the server and error. The two model entries are already matched
(32768 and 262144).

---

## Using opencode here

- **Default agent = `build`** (full read/write/edit tools) on `qwen-coder`. Just code.
- **Brainstorm agent** (read-only ideation, "superpowers"-style): press **Tab** to cycle
  agents and pick **brainstorm**, or start with `opencode --agent brainstorm`. It
  surfaces assumptions, asks one targeted question, proposes 2–3 approaches with
  tradeoffs, then hands off a plan — no code until you approve. Edit its behavior in
  `prompts/brainstorm.md`.
- **Switch models** mid-session: `/models` → `lm-studio/qwen-coder` or
  `lm-studio/qwen-256k`.

---

## Troubleshooting

- **opencode can't reach the model** → confirm the server + exact id:
  ```sh
  curl -s http://127.0.0.1:1234/v1/models | python3 -m json.tool
  ```
  The `id` field must match a key in `opencode.json` (`qwen-coder` / `qwen-256k`).
  We load with `--identifier` to keep these stable.
- **System gets sluggish / model fails to load** → context too high for RAM. Drop
  `CONTEXT`, or enable Q8/Q4 KV cache quant in LM Studio.
- **Want max context over max speed?** MLX has no reliable KV-cache quant in some LM
  Studio versions. If so, download the **GGUF** build instead (llama.cpp engine, solid
  Q8/Q4 KV cache + flash attention) — slightly slower, but lets you push context much
  further on 32 GB.

---

## Files

```
local-coder/
├─ README.md             # this file
├─ opencode.json         # project-local: provider, both models, brainstorm agent
├─ start.sh              # server -> load -> opencode launcher
└─ prompts/
   └─ brainstorm.md      # system prompt for the read-only brainstorm agent
```
