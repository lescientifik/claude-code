#!/usr/bin/env bash
# SessionStart hook to restore saved context after /clear
#
# This hook runs at session start and checks for saved state.
# If found, it injects the saved context via additionalContext.

set -euo pipefail

# Read JSON input from stdin
input=$(cat)

# Extract session ID
session_id=$(echo "$input" | jq -r '.session_id')

# Define state file location
STATE_DIR="${CLAUDE_PROJECT_DIR}/.claude/session-states"
STATE_FILE="${STATE_DIR}/${session_id}.json"

# Check if saved state exists
if [[ -f "$STATE_FILE" ]]; then
  # Read saved context
  continuation_prompt=$(jq -r '.continuation_prompt' "$STATE_FILE")
  saved_at=$(jq -r '.saved_at' "$STATE_FILE")

  # Delete state file after reading (one-time restoration)
  rm "$STATE_FILE"

  # Inject saved context via additionalContext
  cat <<EOF
{
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": "🔄 Session context restored from state saved at $saved_at\n\n📋 Continuation instructions:\n$continuation_prompt\n\nPlease continue the task from where it was left off before /clear."
  }
}
EOF
else
  # No saved state, return empty JSON (normal session start)
  echo '{}'
fi

exit 0
