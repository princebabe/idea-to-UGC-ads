#!/usr/bin/env bash
#
# fetch-screens.sh — Download images and code for all Trash-mail-UI Stitch screens.
#
# Prerequisites:
#   - Set STITCH_API_KEY environment variable with a valid Stitch API key.
#     Alternatively, set STITCH_ACCESS_TOKEN and STITCH_PROJECT_ID for OAuth.
#   - curl and jq must be installed.
#
# Usage:
#   export STITCH_API_KEY="your-api-key"
#   ./fetch-screens.sh
#

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
MANIFEST="$SCRIPT_DIR/screens.json"
STITCH_URL="${STITCH_HOST:-https://stitch.googleapis.com/mcp}"
SCREENS_DIR="$SCRIPT_DIR/screens"

if [ ! -f "$MANIFEST" ]; then
  echo "Error: screens.json manifest not found at $MANIFEST" >&2
  exit 1
fi

PROJECT_ID=$(jq -r '.project.id' "$MANIFEST")

mkdir -p "$SCREENS_DIR/images" "$SCREENS_DIR/code"

# Build auth headers
AUTH_HEADERS=()
if [ -n "${STITCH_API_KEY:-}" ]; then
  AUTH_HEADERS=(-H "X-Goog-Api-Key: $STITCH_API_KEY")
elif [ -n "${STITCH_ACCESS_TOKEN:-}" ]; then
  AUTH_HEADERS=(-H "Authorization: Bearer $STITCH_ACCESS_TOKEN")
  if [ -n "${STITCH_PROJECT_ID:-}" ]; then
    AUTH_HEADERS+=(-H "X-Goog-User-Project: $STITCH_PROJECT_ID")
  fi
else
  echo "Error: Set STITCH_API_KEY or STITCH_ACCESS_TOKEN to authenticate." >&2
  exit 1
fi

# Call a Stitch MCP tool via JSON-RPC
call_tool() {
  local tool_name="$1"
  local arguments="$2"

  local payload
  payload=$(cat <<EOF
{
  "method": "tools/call",
  "jsonrpc": "2.0",
  "params": {
    "name": "$tool_name",
    "arguments": $arguments
  },
  "id": 1
}
EOF
  )

  curl -sS -L "$STITCH_URL" \
    "${AUTH_HEADERS[@]}" \
    -H "Content-Type: application/json" \
    -H "Accept: application/json, text/event-stream" \
    -d "$payload"
}

# Fetch screen list from the API
echo "Fetching screen list for project $PROJECT_ID..."
SCREENS_RESPONSE=$(call_tool "list_screens" "{\"projectId\": \"$PROJECT_ID\"}")

# Parse screen data — extract screen count
SCREENS_TEXT=$(echo "$SCREENS_RESPONSE" | jq -r '.result.content[]?.text // empty' 2>/dev/null || true)
SCREEN_COUNT=0
if [ -n "$SCREENS_TEXT" ]; then
  SCREEN_COUNT=$(echo "$SCREENS_TEXT" | jq -r '.screens | length' 2>/dev/null || echo "0")
fi

if [ "$SCREEN_COUNT" = "0" ]; then
  echo "Warning: Could not parse screens from API response. Falling back to manifest." >&2
  echo "API response:" >&2
  echo "$SCREENS_RESPONSE" | head -c 500 >&2
  echo "" >&2

  echo "Using screens.json manifest to fetch individual screens..."
  SCREEN_IDS=$(jq -r '.screens[].id' "$MANIFEST")

  for SCREEN_ID in $SCREEN_IDS; do
    SCREEN_TITLE=$(jq -r ".screens[] | select(.id == \"$SCREEN_ID\") | .title" "$MANIFEST")
    echo "Fetching screen: $SCREEN_TITLE ($SCREEN_ID)..."

    # Get screen details
    SCREEN_RESPONSE=$(call_tool "get_screen" "{\"projectId\": \"$PROJECT_ID\", \"screenId\": \"$SCREEN_ID\"}")

    # Extract download URLs from response
    SCREEN_TEXT=$(echo "$SCREEN_RESPONSE" | jq -r '.result.content[]?.text // empty' 2>/dev/null || true)
    CODE_URL=""
    IMAGE_URL=""
    if [ -n "$SCREEN_TEXT" ]; then
      CODE_URL=$(echo "$SCREEN_TEXT" | jq -r '.htmlCode.downloadUrl // empty' 2>/dev/null || true)
      IMAGE_URL=$(echo "$SCREEN_TEXT" | jq -r '.screenshot.downloadUrl // empty' 2>/dev/null || true)
    fi

    # Download code
    if [ -n "$CODE_URL" ]; then
      echo "  Downloading code..."
      curl -sS -L -o "$SCREENS_DIR/code/${SCREEN_ID}.html" "$CODE_URL"
    else
      echo "  Warning: No code URL found for screen $SCREEN_ID" >&2
    fi

    # Download image
    if [ -n "$IMAGE_URL" ]; then
      echo "  Downloading image..."
      curl -sS -L -o "$SCREENS_DIR/images/${SCREEN_ID}.png" "$IMAGE_URL"
    else
      echo "  Warning: No image URL found for screen $SCREEN_ID" >&2
    fi
  done
else
  echo "Found $SCREEN_COUNT screens."

  # Parse and download each screen
  echo "$SCREENS_TEXT" | jq -c '.screens[]' | while IFS= read -r screen; do
    SCREEN_NAME=$(echo "$screen" | jq -r '.name // empty')
    SCREEN_ID=$(echo "$SCREEN_NAME" | sed 's|.*/screens/||')
    SCREEN_TITLE=$(echo "$screen" | jq -r '.title // empty')
    CODE_URL=$(echo "$screen" | jq -r '.htmlCode.downloadUrl // empty')
    IMAGE_URL=$(echo "$screen" | jq -r '.screenshot.downloadUrl // empty')

    echo "Processing: $SCREEN_TITLE ($SCREEN_ID)..."

    # Download code
    if [ -n "$CODE_URL" ]; then
      echo "  Downloading code..."
      curl -sS -L -o "$SCREENS_DIR/code/${SCREEN_ID}.html" "$CODE_URL"
    fi

    # Download image
    if [ -n "$IMAGE_URL" ]; then
      echo "  Downloading image..."
      curl -sS -L -o "$SCREENS_DIR/images/${SCREEN_ID}.png" "$IMAGE_URL"
    fi
  done
fi

echo ""
echo "Done! Downloaded screens to:"
echo "  Images: $SCREENS_DIR/images/"
echo "  Code:   $SCREENS_DIR/code/"
echo ""
echo "Image count: $(find "$SCREENS_DIR/images" -name '*.png' | wc -l)"
echo "Code count:  $(find "$SCREENS_DIR/code" -name '*.html' | wc -l)"
