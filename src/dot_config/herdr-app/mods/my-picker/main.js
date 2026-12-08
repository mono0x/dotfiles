// Go to a tab, a space or a repository, in place of the shipped "picker" on
// Cmd+P. Open spaces come first, each with its tabs named by what their agents
// work on (see session.js); then the repo-list repositories no local space is
// in, which open as a new space. Type to filter, ↑/↓ and Enter to go.

import { View, div, image, svg } from "gpui-kit";
import { Input, InputState, ScrollHandle, h_flex, v_flex } from "gpui-base";
import { agents, checking, closeOverlay, exec, home, panes, props, run, spaces, terminals, theme } from "herdr";
import { session } from "./session.js";

const HEIGHT = { space: 30, tab: 32, section: 30, repo: 32 };

function repositoryAt(folder, repositories) {
  if (!folder) return null;

  let match = null;
  for (const repository of repositories) {
    const path = repository.path;
    if (folder === path) return repository;
    if (folder.startsWith(`${path}/`) && (!match || path.length > match.path.length)) {
      match = repository;
    }
  }
  return match;
}

const matches = (text, terms) => {
  const lower = text.toLowerCase();
  return terms.every((term) => lower.includes(term));
};

// The agent's icon from the app's program table: a one-color glyph or a picture.
function icon(program, color) {
  if (!program?.icon) return div().w(14).flex_none();
  return program.tint
    ? svg(program.icon).size(14).flex_none().text_color(color)
    : image(program.icon).w(14).h(14).flex_none();
}

function glyph(t, status) {
  if (status === "working") return svg("mods/workspace-chrome/spinner.svg").size(12).flex_none().text_color(t.working).spin(900);
  return div().w(12).flex_none().text_size(11).text_color(t[status] ?? t.dim).child(status === "idle" ? "○" : status ? "●" : "·");
}

export default class MyPicker extends View {
  init(_props, cx) {
    this.repositories = [];
    this.terms = [];
    this.selected = null;
    this.loading = true;
    this.error = "";
    this.scroll = ScrollHandle.new();
    this.focus = cx.focus_handle();
    this.input = InputState.new({ placeholder: "Go to a tab, space or repository…" });
    this.input.on("change", (_event, cx) => {
      this.terms = this.input.value().toLowerCase().trim().split(/\s+/).filter(Boolean);
      this.selected = null;
      cx.notify();
    });
    this.input.on("submit", () => {
      const rows = this.rows();
      this.open(rows[this.pick(rows)]);
    });
    this.input.focus();
    if (checking()) return;
    cx.timer.after(600, () => this.input.focus());

    cx.spawn(async (cx) => {
      try {
        const result = await exec("repo-list", []);
        if (result.code !== 0) {
          throw new Error(result.stderr.trim() || `repo-list exited with code ${result.code}`);
        }
        const homePrefix = `${home()}/`;
        const paths = new Set(result.stdout.split("\n").filter(Boolean));
        this.repositories = Array.from(paths, (path) => ({
          path,
          label: path.startsWith(homePrefix) ? path.slice(homePrefix.length) : path,
          name: path.split("/").pop(),
        }));
      } catch (error) {
        this.error = `Could not run repo-list. ${error.message ?? error}`;
      }
      this.loading = false;
      cx.notify();
    });
  }

  // The repository a local space is in: where its first terminal is, as
  // Herdr's own mods take a space's repo, else its folder.
  spaceRepository(space, currentPanes, starts) {
    if (space.machine !== null) return null;
    const tabs = new Set(space.tabs.map((tab) => tab.id));
    const folders = currentPanes.filter((pane) => tabs.has(pane.tab))
      .flatMap((pane) => [pane.cwd, starts.get(pane.terminal)]);
    for (const folder of [...folders, space.folder]) {
      const repository = repositoryAt(folder, this.repositories);
      if (repository) return repository;
    }
    return null;
  }

  // What a tab is doing: its agents' sessions, else its pane's title (the pure
  // prompt titles a shell with the command it runs), else the program its pane
  // runs. Who is doing it goes at the end of the row: its agents, or the
  // program when the title took its place.
  tabDetail(tab, tabAgents, tabPanes) {
    if (tabAgents.length) {
      return {
        program: tabAgents[0].program,
        text: tabAgents.map((agent) => session(agent) || agent.program?.name || "agent").join(" · "),
        who: [...new Set(tabAgents.map((agent) => agent.program?.name).filter(Boolean))].join(" · "),
      };
    }
    const lead = tabPanes.find((pane) => pane.focused) ?? tabPanes[0];
    const title = lead ? session(lead) : "";
    const name = lead?.program?.name ?? "";
    return { program: lead?.program, text: title || name, who: title ? name : "" };
  }

  rows() {
    const allAgents = agents();
    const allPanes = panes();
    const starts = new Map(terminals().map((terminal) => [terminal.address, terminal.cwd]));
    const opened = new Set();
    const rows = [];

    for (const space of spaces()) {
      const repository = this.spaceRepository(space, allPanes, starts);
      if (repository) opened.add(repository);
      const where = [repository?.label, space.branch, space.machine].filter(Boolean).join(" ");
      const tabRows = space.tabs.map((tab) => ({
        kind: "tab",
        space,
        tab,
        ...this.tabDetail(
          tab,
          allAgents.filter((agent) => agent.tab === tab.id),
          allPanes.filter((pane) => pane.tab === tab.id),
        ),
      })).filter((row) => matches(`${space.name} ${where} ${row.tab.name} ${row.text} ${row.who}`, this.terms));
      if (!tabRows.length) continue;
      rows.push({ kind: "space", space, where }, ...tabRows);
    }

    const closed = this.repositories.filter((repository) => !opened.has(repository) && matches(repository.path, this.terms));
    if (closed.length) {
      rows.push({ kind: "section" }, ...closed.map((repository) => ({ kind: "repo", repository })));
    }
    return rows;
  }

  // The selected row: where you are until you move or type, then the first tab
  // (or anything) that matches.
  pick(rows) {
    const selectable = (index) => index >= 0 && rows[index]?.kind !== "section";
    if (this.selected === null) {
      const here = this.terms.length ? -1 : rows.findIndex((row) => row.kind === "tab" && row.space.active && row.tab.active);
      const firstTab = rows.findIndex((row) => row.kind === "tab");
      this.selected = here >= 0 ? here : firstTab >= 0 ? firstTab : rows.findIndex((_row, index) => selectable(index));
      if (this.selected >= 0) this.scroll.scroll_to_item(this.selected);
    }
    this.selected = Math.min(this.selected, rows.length - 1);
    return this.selected;
  }

  move(rows, step) {
    if (!rows.some((row) => row.kind !== "section")) return;
    let index = this.pick(rows);
    do index = (index + step + rows.length) % rows.length;
    while (rows[index].kind === "section");
    this.selected = index;
    this.scroll.scroll_to_item(index);
  }

  open(row) {
    if (!row || row.kind === "section") return;
    closeOverlay(props().overlay);
    if (row.kind === "tab") run("tab.select", { id: row.tab.id });
    else if (row.kind === "space") run("space.select", { id: row.space.id });
    else run("space.new", { name: row.repository.name, folder: row.repository.path, machine: "" });
  }

  row(t, row, index, selected) {
    const base = h_flex().id(`picker-row-${index}`).flex_none().min_w(0).h(HEIGHT[row.kind]).px(10).gap(8).items_center();
    if (row.kind === "section") {
      return base.pt(8).text_size(11).font_semibold().text_color(t.dim).child("Repositories");
    }
    const item = base.rounded(6).cursor_pointer()
      .when(index === selected, (el) => el.bg(t.selected))
      .hover((el) => el.bg(t.hover))
      .on_click(() => this.open(row));

    if (row.kind === "space") {
      return item.pt(4).text_size(12)
        .child(div().flex_none().font_semibold().text_color(t.foreground).child(row.space.name))
        .child(div().min_w(0).flex_1().truncate().text_size(11).text_color(t.dim).child(row.where));
    }
    if (row.kind === "tab") {
      const here = row.space.active && row.tab.active;
      return item.pl(20).text_size(13)
        .child(glyph(t, row.tab.status))
        .child(icon(row.program, t.muted))
        .child(div().min_w(0).flex_1().truncate().text_color(t.foreground).child(row.text))
        .when(row.tab.status === "blocked", (el) => el.child(div().flex_none().text_size(11).text_color(t.blocked).child("needs you")))
        .when(row.tab.status === "done", (el) => el.child(div().flex_none().text_size(11).text_color(t.done).child("finished")))
        .child(div().flex_none().text_size(11).text_color(t.dim).child(row.who))
        .child(div().flex_none().text_size(11).text_color(t.muted).when(here, (el) => el.font_semibold()).child(row.tab.name));
    }
    return item.text_size(13).text_color(t.foreground)
      .child(div().w(12).flex_none().text_color(t.dim).child("+"))
      .child(div().min_w(0).truncate().child(row.repository.label));
  }

  render() {
    const t = theme();
    const rows = this.rows();
    const selected = this.pick(rows);
    const message = this.error || (this.loading ? "Loading repositories…" : "Nothing matches.");
    const height = rows.reduce((sum, row) => sum + HEIGHT[row.kind], 0);

    return v_flex().id("my-picker").track_focus(this.focus).w_full().min_h(0).p(12).gap(8).bg(t.popover)
      .on_key_down((event, cx) => {
        if (event.key !== "up" && event.key !== "down") return;
        this.move(rows, event.key === "down" ? 1 : -1);
        cx.stop_propagation();
        cx.notify();
      })
      .child(div().h(36).px(10).rounded(8).border_1().border_color(t.input).bg(t.background)
        .child(Input.new(this.input).w_full().h_full().text_size(13).text_color(t.foreground)))
      .when(rows.length > 0 && (Boolean(this.error) || this.loading), (el) => el.child(div().px(10).text_size(11).text_color(t.muted).child(message)))
      .child(rows.length
        ? v_flex().id("picker-results").h(Math.min(height, 420)).min_h(0)
          .overflow_y_scrollbar().mode("hover").track_scroll(this.scroll)
          .children(rows.map((row, index) => this.row(t, row, index, selected)))
        : div().px(10).py(6).text_size(13).text_color(t.muted).child(message));
  }
}
