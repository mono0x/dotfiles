# my-agents

A clone of the `agents` mod shipped with Herdr 0.1.20, with the changes below. When Herdr ships a newer `agents` mod, copy its `main.js` again and reapply them.

## Changes from the shipped mod

- Each row shows the agent's session on a second line, wrapping onto two lines at most. `session.js` reads the session from the title the agent gives its terminal.
- While the agent is stopped (idle, done or blocked), the row adds the situation and, as a tinted chip, what the agent asks of you, one line each with the whole text in a tooltip. They come from the `agent.situation` and `agent.ask` labels. When a turn ends in Claude Code or Codex, `~/.agents/hooks/herdr-labels.sh` summarizes the agent's last message with Apple's on-device model (`fm`, the macOS Foundation Models CLI) and sets them a second or two later. On a machine whose chezmoi data sets `herdr_summarizer = "codex"`, it summarizes with `codex exec` instead, which sends the message to the Codex model provider and takes a few seconds. A blocked agent's ask is the question or permission in its status report instead.
- A row with a session names only its tab on the first line. The shipped row would otherwise show the agent's title there, which for Claude Code repeats the session.
- The status marks, pin button and elapsed time stay on the first line, so the session gets the row's full width.
- The sort menu opens this mod instead of the shipped `agents`.

The same `session.js` is in `my-pane` and `my-picker`; keep the copies identical.
