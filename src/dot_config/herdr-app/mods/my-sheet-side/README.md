# my-sheet-side

A clone of the `sheet-side` mod shipped with Herdr 0.1.21, with the changes below. The `main-titles` layout uses it for the sidebar in place of `sheet-side`. When Herdr ships a newer `sheet-side` mod, copy its files again and reapply them.

## Changes from the shipped mod

### Agents (`agents.js`)

- Each row shows the user's current goal or session title on a second line, wrapping onto two lines at most. The Stop hook sends recent user prompts, the previous title, and the latest response in the same model request that summarizes the situation. A step such as applying changes or running tests keeps the overall task title. Until there is a topic, `session.js` reads the title from the terminal.
- While the agent is stopped (idle, done or blocked), the row adds the situation and, as a tinted chip, what the agent waits for from you: the kind (Approve, Choose, Review or Action) and what it is about. The situation takes one line and the chip two at most, with the whole text in a tooltip. They come from the `agent.situation`, `agent.need` and `agent.ask` labels. When a turn ends in Claude Code or Codex, `~/.agents/hooks/herdr-labels.sh` summarizes the agent's last message with `codex exec` (gpt-6-luna), which sends the message to the Codex model provider, and sets them a few seconds later. A blocked agent's chip is the question (Choose) or permission (Approve) in its status report instead.
- In the priority view, an agent that waits for you joins the blocked ones under Needs you, rather than staying under Done or Idle with agents that wait for nothing. Grouped by space, the heading's count of agents that need you includes them too.
- A row with a session names only its tab on the first line. The shipped row would otherwise show the agent's title there, which for Claude Code repeats the session.
- The status marks, pin button and elapsed time stay on the first line, so the session gets the row's full width.

### Spaces (`spaces.js`)

- The repo and branch go on a second line below the space's name, wrapping onto two lines at most, instead of after the name on the same line where a long branch squeezed the name. Rows with nothing to show there keep their single-line height.

### Both

- The menus open from this mod instead of the shipped `sheet-side`. The sort menu still comes from the shipped `agents` mod, as in `sheet-side`.

The same `session.js` is in `my-sheet-pane` and `my-picker`; keep the copies identical.
