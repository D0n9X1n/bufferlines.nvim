# Changelog

All notable changes to bufferlines.nvim are recorded here. Release notes on GitHub are
generated from the commits between tags.

## 1.2.1 - 2026-12-20

### Fixed

- A diagnostic count with its own background no longer looks one cell wider than its text
  ([#15](https://github.com/D0n9X1n/bufferlines.nvim/issues/15)). The space after the count
  now uses the tab's `buffer` highlight, the same as the space after the name. Before, it
  took the count's highlight, in both the native tabline and the multiline header. In the
  multiline header, the `…` of a clipped entry no longer takes the count's highlight either.
- Multiline header: a diagnostic count keeps its own `*Diagnostic*` highlight on the active
  entry and on the keyboard candidate. Before, `BufferLinesBufferSelected` and `IncSearch`
  painted over the whole entry, count included.

## 1.2.0 - 2026-12-19

### Added

- Opt-in `options.color_modified_name` (default `false`)
  ([#13](https://github.com/D0n9X1n/bufferlines.nvim/issues/13)). When on, a modified buffer's
  name uses its `modified`, `modified_visible` or `modified_selected` highlight, the same as the
  modified icon. This color wins over diagnostic and group (for example pinned) name colors; the
  diagnostic count still shows. Saving the buffer restores the usual name color. In the
  multiline header the selected entry is still painted with `BufferLinesBufferSelected`.

### Changed

- Highlight extensions are applied in segment order, so the last extension of a name wins.

### Fixed

- Multiline header: diagnostics that change during Insert or Replace mode now show once that
  mode ends, whether you leave with `<Esc>` or `<C-c>`. Diagnostics are cached while inserting
  unless `update_in_insert` is on, so the header now also refreshes on `ModeChanged` out of
  those modes.

## 1.1.3 - 2026-12-10

### Fixed

- Multiline setup on Neovim 0.13 no longer fails with `Invalid 'event': 'BufModifiedSet'`
  ([#11](https://github.com/D0n9X1n/bufferlines.nvim/issues/11)). The renderer uses
  `OptionSet` for `modified` when the legacy event is unavailable. Neovim 0.12 keeps
  `BufModifiedSet`. Modified indicators refresh after edits, writes, undo, redo and
  explicit changes to the buffer's `modified` option.

## 1.1.2 - 2026-11-24

### Fixed

- Multiline header: with `laststatus=3` the divider below the header is Neovim's own centred
  window separator again, drawn from your global `fillchars` and `WinSeparator` (default `─`,
  joining a left sidebar with `├`). The top-anchored `▔` from 1.1.0 left an almost empty row
  above the first editor line
  ([#9](https://github.com/D0n9X1n/bufferlines.nvim/issues/9)). The plugin no longer sets a
  window-local `fillchars`, so `:set ambiwidth=double` no longer fails with `E835` while the
  header is shown, and `:set fillchars+=` run from the header no longer copies a divider into
  your global value.

## 1.1.1 - 2026-11-24

### Fixed

- Multiline header: `<Left>` / `<Right>` move between candidates exactly like `h` / `l`, so
  all four arrow keys match `h` / `j` / `k` / `l`. Before, a global `<Left>` / `<Right>`
  map (for example buffer cycling) ran inside the header instead.

## 1.1.0 - 2026-11-24

### Added

- Multiline header: `<Down>` / `<Up>` move between rows exactly like `j` / `k`
  ([#4](https://github.com/D0n9X1n/bufferlines.nvim/issues/4)).

### Fixed

- Multiline header: with `laststatus=3` the divider below the header is drawn at the top
  of its cell (`▔`), so the space below the last row matches the space above the first. A
  left sidebar's separator joins it with your global `vert` character; other `fillchars`
  items are kept. With `ambiwidth=double` the global divider is kept
  ([#5](https://github.com/D0n9X1n/bufferlines.nvim/issues/5)).

## 1.0.0 - 2026-11-11

First release of bufferlines.nvim, a renamed and refactored fork of
[akinsho/bufferline.nvim](https://github.com/akinsho/bufferline.nvim). The default
rendering — colours, separators, indicators and layout — is byte-identical to the
original.

### Breaking

- Every public name gains an `s`, keeping its casing: module `require("bufferlines")`,
  18 commands `:BufferLines*`, highlight groups `BufferLines*`, filetype `bufferlines`,
  globals `nvim_bufferlines` / `___bufferlines_private`, augroups and `User` events,
  help tags `*bufferlines*`. There is no `require("bufferline")` shim.
- Removed long-deprecated surface: the `show_buffer_default_icon` option, the
  `pick_buffer`, `go_to_buffer`, `sort_buffers_by` and `close_buffer_with_pick`
  aliases, the deprecated group-matcher proxy and the unused window click handler.

### Added

- Opt-in multiline buffer tabs for Neovim 0.12+ (`options.multiline`), carried over
  from the MOSconfig fork.
- `require("bufferlines.version")`.
- Session order and pins saved under `vim.g.BufferlinePositions` /
  `vim.g.BufferlinePinnedBuffers` are read once into the new `Bufferlines*` keys; the
  old keys are never modified.

### Fixed

- A scrolled multiline header no longer snaps back to the current row when an unrelated
  window resizes (for example when quitting another tab).
- No `vim.tbl_flatten` deprecation notice on Neovim 0.10.
- Every module can be required on its own.
- Truncated names keep combining marks with their base character.

### Changed

- Internal refactors with rendering locked by golden tests: version checks live in one
  compat module, default highlights come from a declarative palette, buffer filtering
  and cell clipping each have one implementation, and all messages go through one
  notifier.
- CI tests the native renderer on Neovim 0.8.3, 0.9.5, 0.10.4 and 0.11.7 and the full
  suite on 0.12.6; releases are gated on green CI for the tagged commit.

History before 1.0.0: see the
[akinsho/bufferline.nvim changelog](https://github.com/akinsho/bufferline.nvim/blob/main/CHANGELOG.md)
(up to v4.9.1) and the MOSconfig fork releases (v4.10.0–v4.10.3).
