#!/usr/bin/env bash
# Test script for clear-and-continue hooks
#
# This script validates that both hooks work correctly by simulating their inputs

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Test counter
TESTS_PASSED=0
TESTS_FAILED=0

# Get script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "🧪 Testing clear-and-continue hooks..."
echo ""

# Setup test environment
export CLAUDE_PROJECT_DIR="/tmp/claude-test-$$"
mkdir -p "$CLAUDE_PROJECT_DIR/.claude/session-states"
TEST_SESSION_ID="test-session-123"

cleanup() {
  rm -rf "$CLAUDE_PROJECT_DIR"
}
trap cleanup EXIT

# Test 1: Save context hook with valid input
echo -n "Test 1: Save context with valid prompt... "
output=$(echo '{"session_id":"'$TEST_SESSION_ID'","user_prompt":"/save-and-clear Continue implementing feature X"}' | \
  bash "$SCRIPT_DIR/save-context-hook.sh")

if echo "$output" | jq -e '.hookSpecificOutput.additionalContext' > /dev/null 2>&1; then
  echo -e "${GREEN}✓ PASSED${NC}"
  ((TESTS_PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  echo "Output: $output"
  ((TESTS_FAILED++))
fi

# Test 2: Verify state file was created
echo -n "Test 2: State file created... "
STATE_FILE="$CLAUDE_PROJECT_DIR/.claude/session-states/$TEST_SESSION_ID.json"
if [[ -f "$STATE_FILE" ]]; then
  saved_prompt=$(jq -r '.continuation_prompt' "$STATE_FILE")
  if [[ "$saved_prompt" == "Continue implementing feature X" ]]; then
    echo -e "${GREEN}✓ PASSED${NC}"
    ((TESTS_PASSED++))
  else
    echo -e "${RED}✗ FAILED${NC}"
    echo "Expected: 'Continue implementing feature X', got: '$saved_prompt'"
    ((TESTS_FAILED++))
  fi
else
  echo -e "${RED}✗ FAILED${NC}"
  echo "State file not found: $STATE_FILE"
  ((TESTS_FAILED++))
fi

# Test 3: Restore context hook
echo -n "Test 3: Restore saved context... "
output=$(echo '{"session_id":"'$TEST_SESSION_ID'"}' | \
  bash "$SCRIPT_DIR/restore-context-hook.sh")

if echo "$output" | jq -e '.hookSpecificOutput.additionalContext' > /dev/null 2>&1; then
  restored_context=$(echo "$output" | jq -r '.hookSpecificOutput.additionalContext')
  if echo "$restored_context" | grep -q "Continue implementing feature X"; then
    echo -e "${GREEN}✓ PASSED${NC}"
    ((TESTS_PASSED++))
  else
    echo -e "${RED}✗ FAILED${NC}"
    echo "Context doesn't contain expected prompt"
    ((TESTS_FAILED++))
  fi
else
  echo -e "${RED}✗ FAILED${NC}"
  echo "Output: $output"
  ((TESTS_FAILED++))
fi

# Test 4: State file deleted after restoration
echo -n "Test 4: State file cleaned up after restore... "
if [[ ! -f "$STATE_FILE" ]]; then
  echo -e "${GREEN}✓ PASSED${NC}"
  ((TESTS_PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  echo "State file still exists: $STATE_FILE"
  ((TESTS_FAILED++))
fi

# Test 5: Save without prompt text (should fail gracefully)
echo -n "Test 5: Save with empty prompt... "
output=$(echo '{"session_id":"'$TEST_SESSION_ID'","user_prompt":"/save-and-clear   "}' | \
  bash "$SCRIPT_DIR/save-context-hook.sh")

if echo "$output" | jq -e '.systemMessage' > /dev/null 2>&1; then
  echo -e "${GREEN}✓ PASSED${NC}"
  ((TESTS_PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  echo "Should return systemMessage warning"
  ((TESTS_FAILED++))
fi

# Test 6: Restore with no saved state (should return empty)
echo -n "Test 6: Restore with no saved state... "
output=$(echo '{"session_id":"nonexistent-session"}' | \
  bash "$SCRIPT_DIR/restore-context-hook.sh")

if [[ "$output" == "{}" ]]; then
  echo -e "${GREEN}✓ PASSED${NC}"
  ((TESTS_PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  echo "Should return empty JSON, got: $output"
  ((TESTS_FAILED++))
fi

# Test 7: Non-matching prompt (should return empty)
echo -n "Test 7: Non-matching prompt... "
output=$(echo '{"session_id":"'$TEST_SESSION_ID'","user_prompt":"regular prompt"}' | \
  bash "$SCRIPT_DIR/save-context-hook.sh")

if [[ "$output" == "{}" ]]; then
  echo -e "${GREEN}✓ PASSED${NC}"
  ((TESTS_PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  echo "Should return empty JSON, got: $output"
  ((TESTS_FAILED++))
fi

# Test 8: JSON structure validation
echo -n "Test 8: Valid JSON output from save hook... "
output=$(echo '{"session_id":"'$TEST_SESSION_ID'","user_prompt":"/save-and-clear Test"}' | \
  bash "$SCRIPT_DIR/save-context-hook.sh")

if echo "$output" | jq empty 2>/dev/null; then
  echo -e "${GREEN}✓ PASSED${NC}"
  ((TESTS_PASSED++))
else
  echo -e "${RED}✗ FAILED${NC}"
  echo "Invalid JSON: $output"
  ((TESTS_FAILED++))
fi

# Summary
echo ""
echo "========================================="
echo "Test Results:"
echo -e "  ${GREEN}Passed: $TESTS_PASSED${NC}"
echo -e "  ${RED}Failed: $TESTS_FAILED${NC}"
echo "========================================="

if [[ $TESTS_FAILED -eq 0 ]]; then
  echo -e "${GREEN}All tests passed! ✓${NC}"
  exit 0
else
  echo -e "${RED}Some tests failed! ✗${NC}"
  exit 1
fi
