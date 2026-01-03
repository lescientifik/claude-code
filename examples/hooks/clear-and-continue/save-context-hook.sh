#!/usr/bin/env bash
# UserPromptSubmit hook to save context before /clear
#
# Usage: User types "/save-and-clear Continue implementing feature X"
# This hook saves "Continue implementing feature X" for restoration after /clear

set -euo pipefail

# Read JSON input from stdin
input=$(cat)

# Extract fields
user_prompt=$(echo "$input" | jq -r '.user_prompt // empty')
session_id=$(echo "$input" | jq -r '.session_id')

# Define state storage location
STATE_DIR="${CLAUDE_PROJECT_DIR}/.claude/session-states"
STATE_FILE="${STATE_DIR}/${session_id}.json"

# Create state directory if it doesn't exist
mkdir -p "$STATE_DIR"

# Check if user wants to save and clear
if [[ "$user_prompt" =~ ^/save-and-clear ]]; then
  # Extract continuation prompt (everything after "/save-and-clear ")
  continuation_prompt="${user_prompt#/save-and-clear }"

  # Trim leading/trailing whitespace
  continuation_prompt=$(echo "$continuation_prompt" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')

  # Validate we have content
  if [[ -z "$continuation_prompt" ]]; then
    cat <<EOF
{
  "systemMessage": "⚠️  No continuation instructions provided. Usage: /save-and-clear [instructions]"
}
EOF
    exit 0
  fi

  # Save state to JSON file
  jq -n \
    --arg prompt "$continuation_prompt" \
    --arg timestamp "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
    '{
      continuation_prompt: $prompt,
      saved_at: $timestamp
    }' > "$STATE_FILE"

  # Confirm save via additionalContext
  cat <<EOF
{
  "hookSpecificOutput": {
    "hookEventName": "UserPromptSubmit",
    "additionalContext": "💾 Session context saved!\n\nContinuation instructions: \"$continuation_prompt\"\n\nYou can now type /clear to reset the conversation. Your context will be automatically restored."
  }
}
EOF
else
  # Not a save-and-clear command, return empty JSON
  echo '{}'
fi

exit 0
