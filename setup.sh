#!/bin/bash

set -e

CLAUDE_CONFIG="$HOME/Library/Application Support/Claude/claude_desktop_config.json"

echo ""
echo "╔══════════════════════════════════════════╗"
echo "║   Oska Pipedrive MCP – Setup             ║"
echo "╚══════════════════════════════════════════╝"
echo ""

# Check Node.js
if ! command -v node &> /dev/null; then
  echo "❌  Node.js nicht gefunden."
  echo "    Bitte installieren: https://nodejs.org (LTS-Version)"
  echo ""
  exit 1
fi
echo "✅  Node.js gefunden ($(node -v))"

# Check Claude Desktop config directory
if [ ! -d "$HOME/Library/Application Support/Claude" ]; then
  echo "❌  Claude Desktop nicht gefunden."
  echo "    Bitte installieren: https://claude.ai/download"
  echo ""
  exit 1
fi
echo "✅  Claude Desktop gefunden"

# Ask for API token
echo ""
echo "👉  Pipedrive API Token eingeben:"
echo "    (zu finden unter: Pipedrive > Einstellungen > API)"
echo "    (Eingabe wird nicht angezeigt – einfach einfügen und Enter drücken)"
echo ""
IFS= read -rs PIPEDRIVE_TOKEN < /dev/tty
echo ""

if [ -z "$PIPEDRIVE_TOKEN" ]; then
  echo "❌  Kein Token eingegeben. Abbruch."
  exit 1
fi
echo "✅  Token eingegeben"

# Build the mcpServers block
MCP_BLOCK=$(cat <<EOF
{
  "command": "npx",
  "args": ["-y", "@iamsamuelfraga/mcp-pipedrive"],
  "env": {
    "PIPEDRIVE_API_TOKEN": "$PIPEDRIVE_TOKEN"
  }
}
EOF
)

# Create or update config
if [ -f "$CLAUDE_CONFIG" ]; then
  # Check if mcpServers key already exists
  if python3 -c "import json,sys; d=json.load(open(sys.argv[1])); exit(0 if 'mcpServers' in d else 1)" "$CLAUDE_CONFIG" 2>/dev/null; then
    # Update existing pipedrive entry
    python3 - "$CLAUDE_CONFIG" "$PIPEDRIVE_TOKEN" <<'PYEOF'
import json, sys

path = sys.argv[1]
token = sys.argv[2]

with open(path, "r") as f:
    config = json.load(f)

config.setdefault("mcpServers", {})
config["mcpServers"]["pipedrive"] = {
    "command": "npx",
    "args": ["-y", "@iamsamuelfraga/mcp-pipedrive"],
    "env": {
        "PIPEDRIVE_API_TOKEN": token
    }
}

with open(path, "w") as f:
    json.dump(config, f, indent=2, ensure_ascii=False)
PYEOF
  else
    # Add mcpServers to existing config
    python3 - "$CLAUDE_CONFIG" "$PIPEDRIVE_TOKEN" <<'PYEOF'
import json, sys

path = sys.argv[1]
token = sys.argv[2]

with open(path, "r") as f:
    config = json.load(f)

config["mcpServers"] = {
    "pipedrive": {
        "command": "npx",
        "args": ["-y", "@iamsamuelfraga/mcp-pipedrive"],
        "env": {
            "PIPEDRIVE_API_TOKEN": token
        }
    }
}

with open(path, "w") as f:
    json.dump(config, f, indent=2, ensure_ascii=False)
PYEOF
  fi
else
  # Create new config file
  python3 - "$CLAUDE_CONFIG" "$PIPEDRIVE_TOKEN" <<'PYEOF'
import json, sys, os

path = sys.argv[1]
token = sys.argv[2]

os.makedirs(os.path.dirname(path), exist_ok=True)

config = {
    "mcpServers": {
        "pipedrive": {
            "command": "npx",
            "args": ["-y", "@iamsamuelfraga/mcp-pipedrive"],
            "env": {
                "PIPEDRIVE_API_TOKEN": token
            }
        }
    }
}

with open(path, "w") as f:
    json.dump(config, f, indent=2, ensure_ascii=False)
PYEOF
fi

echo ""
echo "✅  Konfiguration gespeichert"
echo ""
echo "╔══════════════════════════════════════════╗"
echo "║   Fertig! Nächste Schritte:              ║"
echo "║                                          ║"
echo "║   1. Claude Desktop neu starten          ║"
echo "║   2. Neuen Chat öffnen                   ║"
echo "║   3. Fragen: 'Zeig mir meine Deals'      ║"
echo "╚══════════════════════════════════════════╝"
echo ""
