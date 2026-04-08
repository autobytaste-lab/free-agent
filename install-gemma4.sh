#!/usr/bin/env bash
# ============================================================
# install-gemma4.sh
# Deploy google/gemma-4-26B-A4B-it via Ollama and configure
# it as the default OpenClaw model, then restart the gateway.
# ============================================================
set -euo pipefail

# ── Config ───────────────────────────────────────────────────
OLLAMA_MODEL_TAG="gemma4:e4b"           # Ollama tag for Gemma 4 Effective 4B (edge/local optimized)
PROVIDER_ID="ollama-local"
PROVIDER_BASE_URL="http://localhost:11434/v1"
MODEL_ID="gemma4:e4b"
MODEL_NAME="Gemma 4 E4B (Ollama Local)"
OPENCLAW_CONFIG="$HOME/Library/Application Support/openclaw/openclaw.json"

# Fallback: check ~/.openclaw/openclaw.json too
if [ ! -f "$OPENCLAW_CONFIG" ]; then
  OPENCLAW_CONFIG="$HOME/.openclaw/openclaw.json"
fi

echo "╔══════════════════════════════════════════════════════╗"
echo "║  Gemma 4 26B-A4B-IT  ×  Ollama  ×  OpenClaw Setup   ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""

# ── 1. Install Ollama if missing ──────────────────────────────
if ! command -v ollama &>/dev/null; then
  echo "📦 Ollama not found — installing..."
  curl -fsSL https://ollama.ai/install.sh | sh
  echo "✅ Ollama installed."
else
  echo "✅ Ollama already installed: $(ollama --version 2>&1 | head -1)"
fi

# ── 2. Ensure Ollama service is running ───────────────────────
if ! curl -sf http://localhost:11434/ &>/dev/null; then
  echo "🚀 Starting Ollama service..."
  ollama serve > /tmp/ollama.log 2>&1 &
  echo "   Waiting for Ollama to be ready..."
  for i in $(seq 1 15); do
    sleep 1
    if curl -sf http://localhost:11434/ &>/dev/null; then
      echo "   Ollama ready after ${i}s."
      break
    fi
    if [ "$i" -eq 15 ]; then
      echo "❌ Ollama did not start in time. Check /tmp/ollama.log"
      exit 1
    fi
  done
else
  echo "✅ Ollama service already running."
fi

# ── 3. Pull the model ─────────────────────────────────────────
echo ""
echo "📥 Pulling $OLLAMA_MODEL_TAG (this may take a while for 26B)..."
ollama pull "$OLLAMA_MODEL_TAG"
echo "✅ Model pulled successfully."

# ── 4. Update openclaw.json ───────────────────────────────────
echo ""
echo "⚙️  Updating OpenClaw config: $OPENCLAW_CONFIG"

if [ ! -f "$OPENCLAW_CONFIG" ]; then
  echo "❌ openclaw.json not found at: $OPENCLAW_CONFIG"
  exit 1
fi

# Check jq is available
if ! command -v jq &>/dev/null; then
  echo "📦 Installing jq..."
  brew install jq
fi

# Backup original
BACKUP="${OPENCLAW_CONFIG}.bak.$(date +%Y%m%d_%H%M%S)"
cp "$OPENCLAW_CONFIG" "$BACKUP"
echo "   Backup saved → $BACKUP"

# Patch config using jq:
#   • Add ollama-local provider with the model
#   • Set as default primary model
#   • Register alias "gemma4"
jq \
  --arg pid   "$PROVIDER_ID" \
  --arg url   "$PROVIDER_BASE_URL" \
  --arg mid   "$MODEL_ID" \
  --arg mname "$MODEL_NAME" \
  '
  # Add / replace ollama-local provider
  .models.providers[$pid] = {
    "baseUrl": $url,
    "apiKey":  "ollama",
    "api":     "openai-completions",
    "models":  [{
      "id":            $mid,
      "name":          $mname,
      "reasoning":     false,
      "input":         ["text"],
      "cost":          {"input": 0, "output": 0, "cacheRead": 0, "cacheWrite": 0},
      "contextWindow": 32768,
      "maxTokens":     4096
    }]
  } |

  # Set as default primary model for all agents
  .agents.defaults.model.primary = ($pid + "/" + $mid) |

  # Register in allowed models with alias
  .agents.defaults.models[$pid + "/" + $mid] = {"alias": "gemma4"}
  ' \
  "$OPENCLAW_CONFIG" > "${OPENCLAW_CONFIG}.tmp"

# Validate output is valid JSON before replacing
if jq empty "${OPENCLAW_CONFIG}.tmp" 2>/dev/null; then
  mv "${OPENCLAW_CONFIG}.tmp" "$OPENCLAW_CONFIG"
  echo "✅ openclaw.json updated."
else
  echo "❌ JSON validation failed — config NOT changed. Tmp at: ${OPENCLAW_CONFIG}.tmp"
  exit 1
fi

# ── 5. Restart OpenClaw gateway ───────────────────────────────
echo ""
echo "🔄 Restarting OpenClaw gateway..."
openclaw gateway restart
echo "✅ Gateway restarted."

# ── Done ──────────────────────────────────────────────────────
echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║  ✅ All done!                                        ║"
echo "╠══════════════════════════════════════════════════════╣"
echo "║  Model   : $OLLAMA_MODEL_TAG                           ║"
echo "║  Alias   : gemma4                                    ║"
echo "║  Provider: $PROVIDER_ID / $PROVIDER_BASE_URL  ║"
echo "║  Default : YES (all agents)                          ║"
echo "╚══════════════════════════════════════════════════════╝"
echo ""
echo "  Use in OpenClaw: /model gemma4  (or model alias)"
