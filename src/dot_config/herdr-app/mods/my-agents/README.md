# my-agents

A clone of the `agents` mod shipped with Herdr 0.1.20, with the changes below. When Herdr ships a newer `agents` mod, copy its `main.js` again and reapply them.

## Changes from the shipped mod

- Each row shows the agent's session on a second line, wrapping onto two lines at most. `session.js` reads the session from the title the agent gives its terminal.
- A row with a session names only its tab on the first line. The shipped row would otherwise show the agent's title there, which for Claude Code repeats the session.
- The status marks, pin button and elapsed time stay on the first line, so the session gets the row's full width.
- The sort menu opens this mod instead of the shipped `agents`.

The same `session.js` is in `my-pane`; keep the copies identical.
