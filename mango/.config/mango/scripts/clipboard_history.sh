#!/bin/sh
previewSize="45"

self=$(realpath "$0")

tab=$(printf '\t')
nl='
'

# If a list line's entry looks like the absolute path of an image file,
# print the path and return 0. Existence is NOT checked here; callers do
# that. Cheap pre-check on the list preview first so only entries starting
# with "/" are decoded.
entry_image_path() {
    case "$(printf '%s' "$1" | cut -f2-)" in
        /*) ;;
        *) return 1 ;;
    esac
    p=$(printf '%s\n' "$1" | cliphist decode) || return 1
    case "$p" in
        *"$nl"*) return 1 ;;
    esac
    case "$p" in
        *.[Pp][Nn][Gg]|*.[Jj][Pp][Gg]|*.[Jj][Pp][Ee][Gg]|*.[Gg][Ii][Ff]|\
        *.[Ww][Ee][Bb][Pp]|*.[Bb][Mm][Pp]|*.[Tt][Ii][Ff]|*.[Tt][Ii][Ff][Ff]) ;;
        *) return 1 ;;
    esac
    printf '%s' "$p"
}

render_image() {
    # Sixel = true-pixel rendering (foot + fzf >= 0.44).
    # One line less than the pane: a sixel image touching the bottom
    # of the screen makes the terminal scroll (preview window is "down").
    chafa -f sixels --animate off \
        -s "${FZF_PREVIEW_COLUMNS:-80}x$(( ${FZF_PREVIEW_LINES:-24} - 1 ))" "$1"
}

# Preview a cliphist list line: image paths and binary images via chafa,
# everything else via bat. Called by fzf as: "$self" preview {}
preview_entry() {
    if path=$(entry_image_path "$1"); then
        if [ -f "$path" ]; then
            render_image "$path"
        else
            printf 'Image no longer exists on disk:\n%s\n\n(selecting it removes it from history)\n' "$path"
        fi
        return
    fi
    case "$1" in
        *"$tab[[ binary data "*)
            tmp=$(mktemp) || exit 1
            trap 'rm -f "$tmp"' EXIT
            printf '%s\n' "$1" | cliphist decode > "$tmp"
            render_image "$tmp"
            ;;
        *)
            printf '%s\n' "$1" | cliphist decode \
                | bat --style=plain --color=always --wrap=character
            ;;
    esac
}

# Copy a list line's entry to the clipboard. Image paths prompt for
# copying the image itself or the path as text.
copy_entry() {
    if path=$(entry_image_path "$1"); then
        if [ ! -f "$path" ]; then
            printf '%s\n' "$1" | cliphist delete
            notify-send "Clipboard History" "Image no longer exists, removed from history: $path"
            return 0
        fi
        # fuzzel, not fzf: the foot window is already minimized at this point
        what=$(printf 'Image\nPath' | fuzzel --dmenu --lines 2 --prompt "Copy as: ")
        case "$what" in
            Image)
                # --sensitive: cliphist skips it, so the history keeps only the path
                wl-copy --sensitive --type "$(file -b --mime-type "$path")" < "$path"
                notify-send -i "$path" "Clipboard History" "Copied image: $path"
                ;;
            Path)
                printf '%s' "$path" | wl-copy
                notify-send "Clipboard History" "Copied path: $path"
                ;;
            *) return 1 ;;
        esac
        return 0
    fi
    # Pipe decoded bytes straight to wl-copy: preserves whitespace,
    # trailing newlines and binary (image) data
    printf '%s\n' "$1" | cliphist decode | wl-copy
    notify-send "Clipboard History" "$(printf '%s' "$1" | cut -f2-)"
}

select_clipboard() {
    line=$(
        cliphist list |
        fzf \
        --with-nth 2.. \
        --preview "$self preview {}" \
        --preview-window=down:"$previewSize"%:wrap \
        --reverse \
        --bind 'ctrl-d:half-page-down,ctrl-u:half-page-up' \
        --prompt "Clipboard History: "
    )
    # minimize window to hide it instantly
    mmsg dispatch minimized
    [ -z "$line" ] && kill $PPID && exit 0
    copy_entry "$line"
    kill $PPID
}

delete_clipboard() {
    deleted=$(
        cliphist list |
        fzf \
        --with-nth 2.. \
        --preview "$self preview {}" \
        --preview-window=down:"$previewSize"%:wrap \
        --multi \
        --reverse \
        --bind 'ctrl-d:half-page-down,ctrl-u:half-page-up' \
        --prompt "Delete from clipboard history > "
    )
    # minimize window to hide it instantly
    mmsg dispatch minimized
    [ -z "$deleted" ] && kill $PPID && exit 0
    count=$(printf '%s\n' "$deleted" | wc -l)
    printf '%s\n' "$deleted" | cliphist delete
    notify-send "Clipboard History" "Deleted $count item(s) from clipboard history"
    kill $PPID
}

choose_delete_mode() {
    mode=$(printf 'Select items to delete\nWipe all items' | \
        fzf \
        --reverse \
        --no-multi \
        --prompt "Delete clipboard history: ")
    case "$mode" in
        "Wipe all items")
            cliphist wipe
            notify-send "Clipboard History" "Clipboard history wiped"
            ;;
        "Select items to delete")
            delete_clipboard
            ;;
        *)
            kill $PPID && exit 0
            ;;
    esac
}

# Open the picker in its own foot window, at most one per mode.
# The lock is taken here and inherited by foot, so it is held exactly as
# long as the window lives (released when foot exits, however it exits).
launch() {
    mode=$1
    exec 9>"${XDG_RUNTIME_DIR:-/tmp}/clipboard-history-$mode.lock"
    flock -n 9 || exit 0
    case "$mode" in
        select) appid="clipboard-history" ;;
        delete) appid="clipboard-history-delete" ;;
    esac
    exec foot -a "$appid" -T "$appid" --override font=Hack:size=16 \
        "$self" "run-$mode"
}

case "$1" in
    # Entry points for keybinds
    select|delete)
        launch "$1"
        ;;
    # Internal: run inside the foot window started by launch()
    run-select|run-delete)
        # Don't leak the lock fd to children (wl-copy stays running in the
        # background and would otherwise keep the lock held). foot keeps it.
        exec 9>&-
        if [ "$1" = run-select ]; then select_clipboard; else choose_delete_mode; fi
        ;;
    preview)
        preview_entry "$2"
        ;;
    *)
        echo "Usage: $0 {select|delete}"
        exit 1
        ;;
esac
