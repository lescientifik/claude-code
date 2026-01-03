# Quick Start Guide: Clear and Continue

Get up and running in 2 minutes!

## Installation

### 1. Copy Hooks to Your Project

```bash
# Navigate to your project directory
cd your-project

# Create hooks directory
mkdir -p .claude/hooks

# Copy the hook scripts
curl -o .claude/hooks/save-context-hook.sh https://raw.githubusercontent.com/anthropics/claude-code/main/examples/hooks/clear-and-continue/save-context-hook.sh

curl -o .claude/hooks/restore-context-hook.sh https://raw.githubusercontent.com/anthropics/claude-code/main/examples/hooks/clear-and-continue/restore-context-hook.sh

# Make them executable
chmod +x .claude/hooks/*.sh
```

### 2. Configure Hooks

Create or edit `hooks/hooks.json`:

```json
{
  "description": "Save context before /clear and restore after",
  "hooks": {
    "UserPromptSubmit": [
      {
        "matcher": "*",
        "hooks": [
          {
            "type": "command",
            "command": "bash .claude/hooks/save-context-hook.sh",
            "timeout": 5
          }
        ]
      }
    ],
    "SessionStart": [
      {
        "matcher": "*",
        "hooks": [
          {
            "type": "command",
            "command": "bash .claude/hooks/restore-context-hook.sh",
            "timeout": 5
          }
        ]
      }
    ]
  }
}
```

**Note:** If you already have hooks configured, merge these entries with your existing `hooks.json`.

### 3. Restart Claude Code

For hooks to take effect:
```bash
# Exit current session and restart
exit
claude
```

## Usage

### Basic Usage

```
You: /save-and-clear Continue implementing the user authentication feature

Claude: 💾 Session context saved!

Continuation instructions: "Continue implementing the user authentication feature"

You can now type /clear to reset the conversation. Your context will be automatically restored.

You: /clear

[Session clears]

Claude: 🔄 Session context restored from state saved at 2026-01-03T12:34:56Z

📋 Continuation instructions:
Continue implementing the user authentication feature

Please continue the task from where it was left off before /clear.
```

### Example Workflows

**Workflow 1: Complex debugging session getting too long**
```
/save-and-clear Fix the race condition in payment processing. Already narrowed it down to the async callback in payment-service.ts line 156.
/clear
# Continue debugging with fresh context
```

**Workflow 2: Switching context but want to return**
```
/save-and-clear Refactor the API response handler to use the new error format
/clear
# Work on something else...
/clear
# When ready to return, start new session - context auto-restores!
```

**Workflow 3: Long implementation task**
```
/save-and-clear Continue building the invoice PDF generator. Next step: add company logo and styling to the header section.
/clear
# Fresh session with clear instructions
```

## Verification

### Test the Installation

1. **Test save hook:**
   ```bash
   export CLAUDE_PROJECT_DIR=$(pwd)
   echo '{"session_id":"test","user_prompt":"/save-and-clear Test message"}' | bash .claude/hooks/save-context-hook.sh | jq
   ```

   Expected output:
   ```json
   {
     "hookSpecificOutput": {
       "hookEventName": "UserPromptSubmit",
       "additionalContext": "💾 Session context saved!..."
     }
   }
   ```

2. **Verify state file:**
   ```bash
   cat .claude/session-states/test.json
   ```

   Should show:
   ```json
   {
     "continuation_prompt": "Test message",
     "saved_at": "2026-01-03T..."
   }
   ```

3. **Test restore hook:**
   ```bash
   export CLAUDE_PROJECT_DIR=$(pwd)
   echo '{"session_id":"test"}' | bash .claude/hooks/restore-context-hook.sh | jq
   ```

   Should restore the saved context.

## Troubleshooting

### "Command not found" error

Make sure scripts are executable:
```bash
chmod +x .claude/hooks/*.sh
```

### Hooks not firing

1. Check hooks.json syntax:
   ```bash
   cat hooks/hooks.json | jq empty
   ```

2. Verify file paths in hooks.json match your setup

3. Restart Claude Code session

### Context not restoring

1. Confirm state file exists:
   ```bash
   ls -la .claude/session-states/
   ```

2. Check session ID matches

3. Verify SessionStart hook is configured

### State files accumulating

Clean up old state files:
```bash
# Remove all state files
rm -rf .claude/session-states/

# Or just old ones (older than 7 days)
find .claude/session-states/ -type f -mtime +7 -delete
```

## Tips & Best Practices

### 🎯 Be Specific

Good:
```
/save-and-clear Fix email validation bug in validators/email.ts:42 - regex doesn't handle plus signs
```

Not ideal:
```
/save-and-clear Continue working
```

### 🧹 Clean Sessions

Use `/clear` + restore when:
- Session getting too long (>100 messages)
- Too much context is slowing responses
- You want to focus on a specific subtask

### 💡 Save Often

Before doing exploratory work:
```
/save-and-clear Return to implementing the payment webhook handler after investigating the API docs
```

Then explore freely, and `/clear` back when ready.

## Advanced

### Custom Trigger Command

Edit `save-context-hook.sh` line 18 to change from `/save-and-clear` to your preference:

```bash
if [[ "$user_prompt" =~ ^/mycommand ]]; then
```

### Add to .gitignore

```bash
echo ".claude/session-states/" >> .gitignore
```

### Integration with CI/CD

These hooks work locally and won't affect CI/CD as they're in `.claude/` directory.

## What's Next?

- See [README.md](./README.md) for detailed documentation
- Check [examples/hooks/](../) for more hook examples
- Read about [hook development](../../../plugins/plugin-dev/skills/hook-development/SKILL.md)

## Support

- Issues: https://github.com/anthropics/claude-code/issues
- Docs: https://github.com/anthropics/claude-code

---

**Ready to try it?** Just follow the 3 installation steps above and start using `/save-and-clear`!
