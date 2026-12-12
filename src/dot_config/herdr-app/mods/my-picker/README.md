# my-picker

A popup for going to a tab, a space or a repository, meant to replace the shipped `picker` on Cmd+P.

- Open spaces come first, each followed by its tabs. A tab row shows its status and what its agents work on: the session `session.js` reads from each agent's terminal title, or, when it has no agent, its pane's title (the command a shell is running, as the pure prompt titles it), else the program its pane runs. At the end of the row go its agents' names, or the program its pane runs when a title is shown, and the tab's number or name, so everything before them lines up.
- Below them come the repositories `repo-list` prints that no local space is in yet. Choosing one opens it as a new space on this computer.
- Typed words filter the list; every word must appear in the space's name, repo, branch or machine, or in the tab's name, session or agent.

The same `session.js` is in `my-sheet-side` and `my-sheet-pane`; keep the copies identical.
