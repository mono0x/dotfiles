# my-sheet-pane

A clone of the `sheet-pane` mod shipped with Herdr 0.1.21, with the change below. The `main-titles` layout uses it for pane headers in place of `sheet-pane`. When Herdr ships a newer `sheet-pane` mod, copy its `main.js` again and reapply it.

## Changes from the shipped mod

- The header shows the agent's session after its name, as in "Claude Code · fix login". `session.js` reads the session from the title the agent gives its terminal.

The same `session.js` is in `my-sheet-side` and `my-picker`; keep the copies identical.
