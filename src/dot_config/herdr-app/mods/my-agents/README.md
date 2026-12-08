# my-agents

A clone of the `agents` mod shipped with Herdr 0.1.20, with the changes below. When Herdr ships a newer `agents` mod, copy its `main.js` again and reapply them.

## Changes from the shipped mod

- Each row shows the agent's session on a second line, wrapping onto two lines at most. `session.js` reads the session from the title the agent gives its terminal.
- While the agent is stopped (idle, done or blocked), the row adds the situation and, as a tinted chip, what the agent waits for from you: the kind (Approve, Choose, Review or Action) and what it is about. The situation takes one line and the chip two at most, with the whole text in a tooltip. They come from the `agent.situation`, `agent.need` and `agent.ask` labels. When a turn ends in Claude Code or Codex, `~/.agents/hooks/herdr-labels.sh` summarizes the agent's last message with `codex exec` (gpt-6-luna), which sends the message to the Codex model provider, and sets them a few seconds later. A blocked agent's chip is the question (Choose) or permission (Approve) in its status report instead.
- In the priority view, an agent that waits for you joins the blocked ones under Needs you, rather than staying under Done or Idle with agents that wait for nothing.
- A row with a session names only its tab on the first line. The shipped row would otherwise show the agent's title there, which for Claude Code repeats the session.
- The status marks, pin button and elapsed time stay on the first line, so the session gets the row's full width.
- The sort menu opens this mod instead of the shipped `agents`.

The same `session.js` is in `my-pane` and `my-picker`; keep the copies identical.
