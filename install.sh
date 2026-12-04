#!/usr/bin/env bash
set -euo pipefail

INSTALL_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/terminal-editor-helpers"
FUNCTIONS_FILE="$INSTALL_DIR/functions.sh"
BASHRC_FILE="$HOME/.bashrc"
SOURCE_LINE="[ -f \"$FUNCTIONS_FILE\" ] && source \"$FUNCTIONS_FILE\""

mkdir -p "$INSTALL_DIR"

cat << 'EOF' > "$FUNCTIONS_FILE"
ggrep() {
  if [ "$#" -eq 0 ]; then
    echo "Usage: search <text> [grep/git-grep options...]" >&2
    return 1
  fi

  local pattern="$1"
  shift

  if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    git grep -n -F --color=auto "$@" -- "$pattern"
  else
    grep -r -n -F --color=auto "$@" -- "$pattern" .
  fi
}

fzf-grep() {
    local selected tmp
    tmp=$(mktemp)
    trap 'rm -f "$tmp"' RETURN

    if git rev-parse --is-inside-work-tree &>/dev/null; then
        git ls-files --cached --others --exclude-standard > "$tmp"
    else
        find . -type f > "$tmp"
    fi

    selected=$(fzf --multi --no-sort --cycle \
        --disabled \
        --prompt='grep> ' \
        --bind "change:reload:xargs -d '\n' grep -InH -- {q} < $tmp 2>/dev/null || true" \
        --delimiter=: \
        --preview='f={1}; l={2}; sed -n "$((l-5>0?l-5:1)),$((l+5))p" "$f" | nl -ba -v$((l-5>0?l-5:1)) | grep --color=always -e "^" -e "{q}"' \
        --preview-window down:10 \
        --layout=reverse-list \
        --color bg:#222222,preview-bg:#333333 \
    ) || return

    local -a lines
    mapfile -t lines <<< "$selected"
    local entry file line
    for entry in "${lines[@]}"; do
        IFS=: read -r file line _ <<< "$entry"
        "${EDITOR:-nano}" "+$line" "$file" < /dev/tty
    done
}

fzf-find() {
    local -a files
    if git rev-parse --is-inside-work-tree &>/dev/null; then
        mapfile -t files < <(git ls-files --cached --others --exclude-standard)
    else
        mapfile -t files < <(find . -type f)
    fi

    local -a selected
    mapfile -t selected < <(printf '%s\n' "${files[@]}" | fzf --multi --no-sort --cycle \
        --preview='echo {}' \
        --preview-window down:10% \
        --layout='reverse-list' \
        --color bg:#222222,preview-bg:#333333)

    (( ${#selected[@]} )) && $EDITOR "${selected[@]}"
}

fzf-global() {
    local initial_query="${1:-}"

    if [ ! -f GTAGS ]; then
        gtags -s 2>/dev/null || global -u
    else
        global -u 2>/dev/null || true
    fi

    local preview_b64
    preview_b64=$(printf '%s' '
f="$1"
l="$2"
[ -f "$f" ] || exit 0
case "$l" in ""|*[!0-9]*) exit 0 ;; esac
s=$(( l - 5 > 0 ? l - 5 : 1 ))
e=$(( l + 5 ))
sed -n "${s},${e}p" -- "$f" | nl -ba -v"$s"
' | base64 -w0)

    # Load all definitions into fzf so fzf performs native fuzzy matching
    local selected
    selected=$(global -x . 2>/dev/null \
        | awk '{ sym=$1; line=$2; file=$3; $1=$2=$3=""; sub(/^[[:space:]]+/, "", $0); printf "%s\t%s\t%s: %s\n", file, line, sym, $0 }' \
        | fzf --multi --cycle \
            --query="$initial_query" \
            --prompt='defs> ' \
            --delimiter=$'\t' \
            --with-nth=1,3.. \
            --preview="sh -c \"\$(printf '%s' '$preview_b64' | base64 -d)\" _ {1} {2}" \
            --preview-window down:10 \
            --layout=reverse-list \
            --color bg:#222222,preview-bg:#333333) || return

    [[ -z $selected ]] && return

    local -a lines editor_cmd
    mapfile -t lines <<< "$selected"
    read -r -a editor_cmd <<< "${EDITOR:-nano}"

    local entry file line
    for entry in "${lines[@]}"; do
        IFS=$'\t' read -r file line _ <<< "$entry"
        if [[ -n "$line" && "$line" =~ ^[0-9]+$ ]]; then
            "${editor_cmd[@]}" "+$line" "$file" < /dev/tty
        else
            "${editor_cmd[@]}" "$file" < /dev/tty
        fi
    done
}
EOF

touch "$BASHRC_FILE"
if ! grep -Fqx "$SOURCE_LINE" "$BASHRC_FILE"; then
  printf '\n# Load helper functions\n%s\n' "$SOURCE_LINE" >> "$BASHRC_FILE"
  echo "Added source line to $BASHRC_FILE"
else
  echo "Source line already present in $BASHRC_FILE"
fi

if ! command -v fzf >/dev/null 2>&1; then
  echo "Warning: 'fzf' was not found in PATH." >&2
fi

echo "Installed functions to $FUNCTIONS_FILE"
echo "Run: source \"$BASHRC_FILE\""
