# Clear and Continue Hook Example

This example demonstrates how to save session context before `/clear` and automatically restore it afterward, allowing you to continue where you left off.

## Problem

When you use `/clear` to reset your conversation, you lose all context. This example shows how to:
1. Save your current task/context before clearing
2. Automatically restore it after `/clear`
3. Continue the session seamlessly

## How It Works

### Components

1. **UserPromptSubmit Hook** (`save-context-hook.sh`)
   - Detects when you type `/save-and-clear [instructions]`
   - Saves your continuation instructions to a state file
   - Confirms the save via `additionalContext`

2. **SessionStart Hook** (`restore-context-hook.sh`)
   - Runs at session start (including after `/clear`)
   - Checks for saved state
   - Injects saved context via `additionalContext` if found

3. **Hook Configuration** (`hooks.json`)
   - Wires both hooks into the Claude Code hook system

## Installation

### Option 1: Copy to Your Project

```bash
# Copy hooks to your project
mkdir -p .claude/hooks
cp save-context-hook.sh .claude/hooks/
cp restore-context-hook.sh .claude/hooks/
chmod +x .claude/hooks/*.sh

# Copy or merge hooks.json
cp hooks.json hooks/hooks.json
```

### Option 2: Use as Plugin

```bash
# Symlink this directory as a plugin
ln -s $(pwd) ~/.claude/plugins/clear-and-continue
```

## Usage

### Basic Workflow

```bash
# 1. Save context before clearing
/save-and-clear Continue implementing the authentication feature with JWT tokens

# 2. Manually type /clear
/clear

# 3. Context automatically restored!
# Claude receives: "Continue implementing the authentication feature with JWT tokens"
```

### Advanced Example

```bash
# Save detailed instructions
/save-and-clear Fix the bug in user registration where email validation fails for addresses with plus signs. Already identified the issue in validators/email.ts line 42.

/clear

# After clear, Claude gets full context and continues debugging
```

## Technical Details

### State File Location

State is saved to:
```
${CLAUDE_PROJECT_DIR}/.claude/session-states/${SESSION_ID}.json
```

This ensures:
- Each session has its own state
- State is project-specific
- Files use `.local.md` convention (git-ignored)

### Hook Output Format

Both hooks use the `additionalContext` mechanism:

```json
{
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": "Your context here..."
  }
}
```

### Security Considerations

- State files are stored locally in `.claude/` directory
- Automatically cleaned up after restoration
- No sensitive data is transmitted externally
- State is session-scoped (doesn't leak between sessions)

## Customization

### Change the Command Trigger

Edit `save-context-hook.sh` line 8:
```bash
# Change from /save-and-clear to /save
if [[ "$user_prompt" =~ ^/save ]]; then
```

### Auto-Save on Every /clear

Modify `save-context-hook.sh` to detect `/clear` instead:
```bash
if [[ "$user_prompt" == "/clear" ]]; then
  # Extract last 100 lines of transcript as context
  last_context=$(tail -n 100 "$transcript_path")
  # Save automatically...
fi
```

### Add Timestamp to Context

In `restore-context-hook.sh`:
```bash
cat <<EOF
{
  "hookSpecificOutput": {
    "hookEventName": "SessionStart",
    "additionalContext": "Session restored from state saved at $cleared_at\n\n$continuation_prompt"
  }
}
EOF
```

## Troubleshooting

### Hook not firing

1. Verify hooks are executable:
   ```bash
   chmod +x .claude/hooks/*.sh
   ```

2. Check hook configuration:
   ```bash
   cat hooks/hooks.json | jq
   ```

3. Test hook manually:
   ```bash
   echo '{"session_id":"test","user_prompt":"/save-and-clear Test"}' | bash .claude/hooks/save-context-hook.sh | jq
   ```

### Context not restored

1. Check if state file exists:
   ```bash
   ls -la .claude/session-states/
   ```

2. Verify SessionStart hook output:
   ```bash
   # Add debug logging to restore-context-hook.sh
   echo "DEBUG: State file: $STATE_FILE" >> /tmp/hook-debug.log
   ```

### State persists across sessions

If you want to clear old state files:
```bash
rm -rf .claude/session-states/
```

## Alternative Approaches

### Approach 1: Slash Command (No Hooks)

Create `.claude/commands/clear-continue.md`:
```markdown
---
description: Clear and continue with saved context
---
Save the current task context and instruct user to /clear manually.
After they clear and run /restore, continue from saved state.
```

### Approach 2: Automatic Context Extraction

Use a prompt hook to intelligently summarize context:
```json
{
  "type": "prompt",
  "prompt": "Read last 100 lines of transcript and create 3-5 bullet summary of current task. Save to state file."
}
```

See `../examples/intelligent-summary/` for full implementation.

## Related Examples

- `examples/hooks/session-persistence/` - Persist state across all sessions
- `examples/hooks/context-injection/` - Advanced context injection patterns
- `plugins/ralph-wiggum/` - Stop hook with prompt re-injection

## Contributing

To improve this example:
1. Fork the repo
2. Make your changes
3. Submit a PR with description

## License

Same as claude-code repository.
