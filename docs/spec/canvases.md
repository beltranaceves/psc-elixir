# Canvases of a workspace

A workspace (or a template) can hold up to 12 canvases, each a board in any layout mode
(table, bento, image). Notes, the agent and its configuration, sharing and versions stay
with the workspace. Until ADR-045's rename these were called "sheets".

## Shape

The `cells` map (or a template's `layout_map`) **is the first canvas**, unchanged. Further
canvases live under one reserved key, which `Psc.Canvas.Structure` treats as metadata:

```json
{
  "rows": [], "columns": [], "layout": [], "...": "first board as before",
  "$canvases": {
    "order": ["main", "s1a2b"],
    "names": {"main": "Canvas 1", "s1a2b": "Research"},
    "data": {"s1a2b": {"layout_mode": "bento", "bento_columns": 12, "card1": {}}}
  }
}
```

- `"main"` is the first canvas's id. It can be renamed and moved, never removed.
- With one canvas and the default name, `$canvases` is absent.
- Each board in `data` has the same shape as a top-level board, so `Structure` works on it
  unchanged. Fulcrums are per board.
- Keys that belong to the whole workspace are kept at the top level and carried into each
  canvas's *view*: `$name`/`$description` on a workspace, `notes`/`notes_mode` on a
  template.

`Psc.Canvas.Canvases` is the only module that knows the shape: `list/1`, `view/3`,
`put_view/4`, `update/4`, `map_boards/3`, `add/4`, `rename/3`, `move/3`, `remove/2`,
`validate/2`, `scoped_key/2`, `operation_canvas/1`.

## Operations

- A board operation for another canvas carries `"canvas" => id`; the reducer
  (`WorkspaceCRDT`) applies it to that canvas's view. Untagged operations apply to the
  first canvas.
- Workspace-wide operations ignore the tag: `update_name`, `update_description`,
  `replace_cells` and the canvas operations `add_canvas` (`id`, `name`, `board`),
  `rename_canvas`, `remove_canvas`, `move_canvas` (`step` ±1).
- Versions snapshot the whole map, so loading a version restores its canvases.
- The touch map and edit statistics key another canvas's cells as `"<canvas>/<key>"`.

## Data from before the rename

Maps may still hold `$sheets` and events may say `"sheet"` and `add_sheet` /
`rename_sheet` / `remove_sheet` / `move_sheet`. `Canvases` reads `$sheets` and rewrites it
as `$canvases` on the next write; the reducer replays the old operation names as the new
ones; `operation_canvas/1` reads either tag. Stored default names ("Sheet 2") stay as
the user's data. Nothing migrates rows; this layer can go once no `$sheets` is left.

## Editor and designer

- Workspace editor: `@doc` is the whole map (saved, compared, versioned); `@cells` is the
  active canvas's view, which every board feature reads. `@canvas` is the active canvas
  id, per editor and not shared; the record is `@workspace`. Switching pushes a full field
  resync (`push_cells_resync/1`), because two canvases can share a cell key.
  `Editor.Operations.assign_doc/2` and `scope_to_canvas/2` do the wiring; events live in
  `Editor.Canvases` (`select_canvas`, `add_canvas`, `start_rename_canvas`,
  `rename_canvas`, `cancel_rename_canvas`, `move_canvas`, `remove_canvas`).
- Designer: `@layout_doc` is saved, `@layout_map` is the active canvas's view;
  `update_layout/2` writes the view back.
- Both render `PscWeb.Components.CanvasBar`. In the designer it sits above the board and
  also adds, renames, moves and removes canvases. In the workspace editor it is part of
  the board's toolbar, left of Edit structure / Edit layout (`canvases` / `canvas` attrs
  on the board), and only switches (`editable={false}`, hidden with one canvas); the Info tab's Canvases section manages them with the same events,
  and its Edit button (`edit_canvas`) opens a canvas in the editor with structure
  editing on. New boards: `Canvas.empty_canvas_board/1` (workspace) and the designer's
  `empty_layout_map/1` without notes.
- `Canvas.instantiate_template/3` copies every canvas with its name and order.

Test hooks: `#canvas-bar`, `#canvas-bar-tab-<id>`, `#canvas-bar-add`,
`#canvas-bar-add-<mode>`, `#canvas-bar-menu-<id>`, `#canvas-bar-rename`,
`#canvas-bar-rename-form`, `#canvas-bar-rename-input`, `#canvas-bar-move-left`,
`#canvas-bar-move-right`, `#canvas-bar-remove` (designer); Info tab:
`#canvas-info-canvases`, `#canvas-info-canvas-<id>`, `#canvas-info-add-<mode>`,
`#canvas-info-edit-<id>`, `#canvas-info-rename-<id>`, `#canvas-info-rename-form`, `#canvas-info-rename-input`,
`#canvas-info-move-up-<id>`, `#canvas-info-move-down-<id>`, `#canvas-info-remove-<id>`.

## Two canvases side by side

Split view can show the Editor tab in both panes (`Tabs.dual?/1`); each pane picks its
own canvas in its bar, and opening the second one shows the next canvas. The header
strip's L and R thumbs then share the Editor tab, half each.

- `Editor.Panes` holds the state: `@canvas` / `@cells` stay the *active* canvas that
  every board feature reads and writes, `@editor_pane` is the pane it is in, and
  `@beside_canvas` / `@beside_edit_structure?` belong to the other pane. An event from
  the other pane swaps them first, and closes the open pickers.
- Events say their pane with `board_pane`: the LiveSocket's `metadata` adds it to
  clicks, keys and focus changes inside `[data-board-pane]`, board forms carry
  `phx-value-board_pane`, and the board hooks add it to their pushes. `focus_pane`
  activates a pane too.
- The left panel (`#canvas-panel-editor`) keeps the plain ids; the right one
  (`#canvas-panel-editor-beside`) renders the same components with the `beside-`
  prefix (`attr :ids`, `BoardIds.bid/2`), e.g. `#beside-canvas-grid`,
  `#beside-canvas-bar-tab-<id>`. Hooks read cell keys from `data-cell-key`, not ids.
- `cell_updated` carries its `canvas`, and `field_rendered` the `pane` that asked, so
  two boards with the same cell keys never take each other's values. Typing in one pane
  echoes to the other when both show the same canvas.

## Not canvas-aware yet

Analysis, Markdown export/import, the History preview and template thumbnails read the
first canvas only. The image/PNG export exports the active canvas. The agent's
`get_canvas` lists every canvas (`canvases`) and returns the raw map.
