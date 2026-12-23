#!/bin/bash
set -euo pipefail

hook=${1:-$(dirname -- "$0")/../src/dot_agents/hooks/herdr-labels.sh}
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
export HC_TERMINAL_ID=t-test TEST_TERMINAL="$test_dir/terminal.json"
# Repeated jq calls through mise shims can exceed goss's 10-second timeout.
export PATH="$test_dir:/opt/homebrew/bin:$PATH"
jq -n --argjson pid "$$" '{title: "Checkout | shop", foreground: {pid: $pid}, status: {state: "done"}, labels: {}}' >"$TEST_TERMINAL"

cat >"$test_dir/hc" <<'MOCK'
#!/bin/bash
set -euo pipefail
case $1 in
get) cat "$TEST_TERMINAL" ;;
label)
  shift 2
  jq -n --slurpfile terminal "$TEST_TERMINAL" '
    reduce $ARGS.positional[] as $arg ($terminal[0];
      ($arg | split("=") | first) as $key
      | ($arg | ltrimstr($key + "=")) as $value
      | if $value == "" then del(.labels[$key]) else .labels[$key] = $value end)
  ' --args "$@" >"$TEST_TERMINAL.next"
  mv "$TEST_TERMINAL.next" "$TEST_TERMINAL"
  ;;
esac
MOCK

cat >"$test_dir/codex" <<'MOCK'
#!/bin/bash
set -euo pipefail
while [[ $1 != -o ]]; do shift; done
input=$(cat)
case $(jq -r '.response' <<<"$input") in
initial)
  jq -e '.previous_topic == "" and .terminal_title == "Checkout | shop"' <<<"$input" >/dev/null
  topic='Checkout errors'
  ;;
follow-up)
  jq -e '.previous_topic == "Checkout errors" and .user_prompts == []' <<<"$input" >/dev/null
  topic=''
  ;;
new-topic)
  jq -e '.previous_topic == "Checkout errors"' <<<"$input" >/dev/null
  topic='Access logs'
  ;;
operation-title) topic='chezmoi apply' ;;
goal-title) topic='Herdr session titles' ;;
applied)
  jq -e '.previous_topic == "chezmoi apply" and .terminal_title == "Checkout | shop"
    and .user_prompts == ["Show Herdr session titles", "Keep the title on follow-up turns", "apply"]' <<<"$input" >/dev/null
  topic='Herdr session titles'
  ;;
verified)
  jq -e '.previous_topic == "Herdr session titles"
    and .user_prompts == ["Show Herdr session titles", "verify"]' <<<"$input" >/dev/null
  topic=''
  ;;
esac
jq -n --arg topic "$topic" '{topic: $topic, situation: "Finished", need: "none", ask: ""}' >"$2"
MOCK
# The hook runs only when its parent leads the TTY's foreground process group,
# and the test may run without a TTY.
cat >"$test_dir/ps" <<'MOCK'
#!/bin/bash
echo '1 1'
MOCK
chmod +x "$test_dir/hc" "$test_dir/codex" "$test_dir/ps"

event() {
  jq -n --arg event "$1" --arg session "$2" --arg response "${3:-}" --arg transcript "${4:-}" \
    '{hook_event_name: $event, session_id: $session, last_assistant_message: $response, transcript_path: $transcript}' | bash "$hook"
}

expect_summary() {
  for ((attempt = 0; attempt < 50; attempt++)); do
    if jq -e --arg topic "$1" '.labels["agent.topic"] == $topic and .labels["agent.situation"] == "Finished"' "$TEST_TERMINAL" >/dev/null; then
      return
    fi
    sleep 0.1
  done
  printf 'Expected topic %s and a completed summary\n' "$1" >&2
  return 1
}

event Stop first initial
expect_summary 'Checkout errors'
event UserPromptSubmit first
jq -e '.labels["agent.topic"] == "Checkout errors" and .labels["agent.situation"] == null' "$TEST_TERMINAL" >/dev/null
event Stop first follow-up
expect_summary 'Checkout errors'
event Stop first new-topic
expect_summary 'Access logs'
event SessionEnd first
jq -e '.labels == {}' "$TEST_TERMINAL" >/dev/null

event Stop second initial
expect_summary 'Checkout errors'
event UserPromptSubmit third
jq -e '.labels == {"agent.session": "third"}' "$TEST_TERMINAL" >/dev/null

cat >"$test_dir/codex.jsonl" <<'JSONL'
{"type":"response_item","payload":{"type":"message","role":"user","content":[{"type":"input_text","text":"# AGENTS.md"}]}}
{"type":"event_msg","payload":{"type":"user_message","message":"Show Herdr session titles"}}
{"type":"event_msg","payload":{"type":"item_completed","item":{"type":"UserMessage","content":[{"type":"text","text":"Keep the title on follow-up turns"},{"type":"local_image","path":"image.png"}]}}}
{"type":"event_msg","payload":{"type":"item_completed","item":{"type":"UserMessage","content":[{"type":"text","text":"apply"}]}}}
{"type":"event_msg","payload":{"type":"item_completed","item":
JSONL
cat >"$test_dir/claude.jsonl" <<'JSONL'
{"type":"user","message":{"content":"Show Herdr session titles"}}
{"type":"user","isCompactSummary":true,"message":{"content":"Compaction summary"}}
{"type":"user","isMeta":true,"message":{"content":"Tool notification"}}
{"type":"user","message":{"content":[{"type":"tool_result","content":"Tool result"}]}}
{"type":"user","message":{"content":[{"type":"text","text":"verify"},{"type":"text","text":"<system-reminder>Extra context</system-reminder>"}]}}
JSONL

event Stop codex operation-title
expect_summary 'chezmoi apply'
event Stop codex applied "$test_dir/codex.jsonl"
expect_summary 'Herdr session titles'
event Stop claude goal-title
expect_summary 'Herdr session titles'
event Stop claude verified "$test_dir/claude.jsonl"
expect_summary 'Herdr session titles'
