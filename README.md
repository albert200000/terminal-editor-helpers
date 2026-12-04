# terminal-editor-helpers

Extra bash helper functions that make searching and file-finding workflows faster.

## Requirements

- bash
- grep
- [fzf](https://github.com/junegunn/fzf)
- global (needed by `fzf-global`)

## Installation

Run the install script:

```bash
bash ./install.sh
```

This will:

1. Create `$XDG_CONFIG_HOME/terminal-editor-helpers/functions.sh` (or
   `~/.config/terminal-editor-helpers/functions.sh` by default) and
   populate it with the helper functions.
2. Add a line to your `.bashrc` to load that file, so the functions are
   available in your shell after restarting it.
3. Warn if `fzf` is not in your `PATH`.

## Usage

### ggrep

`ggrep` is an enhanced grep. Inside a git repo it uses `git grep`
instead of a recursive `grep`, and always accepts a `-n` line-number
argument. Outside a git repo it falls back to `grep -r`.

```bash
ggrep <pattern> [grep/git-grep options...]
```

The first argument is treated as the search pattern (fixed string,
`-F`). The rest are passed through to the underlying grep command.

### fzf-grep

Launch `fzf` with a prompt to search for a pattern, then select files
to open at the matching line:

```bash
fzf-grep <pattern>
```

Behavior:

- If inside a git repo, the file list is built with
  `git ls-files`; otherwise it uses `find`.
- Typing a pattern re-runs `grep` on the listed files and highlights
  matches in the preview pane.
- Select one or more entries; each opens in your `$EDITOR` at the
  matching line.

### fzf-find

Launch `fzf` with a file picker, then select files to open in your
`$EDITOR`:

```bash
fzf-find
```

Behavior:

- Inside a git repo, the file list is built with
  `git ls-files`; otherwise it uses `find`.
- Select one or more entries; they are opened in `$EDITOR`.

### fzf-global

Launch `fzf` with a prompt to search for a global symbol, then select symbols
to open at the definition (or symbol declaration) in your `$EDITOR`:

```bash
fzf-global [symbol]
```

Behavior:

- Loads all global definitions via `gtags -s` (or `global -u`) into `fzf` so it
  performs native fuzzy matching over every symbol.
- A symbol can be passed as the first argument, which pre-filters the list.
- Typing in the prompt re-filters the list; select one or more entries.
  Each entry opens in your `$EDITOR`: the definition or declaration if the
  definition has a line number, otherwise the containing file.

## License

MIT, see [LICENSE](LICENSE).
