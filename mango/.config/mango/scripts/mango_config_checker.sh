#!/bin/bash

# mango
output=$(mango -p 2>&1 | sed -r '
    s/\x1b\[[0-9;]*[a-zA-Z]//g   # 移除ANSI颜色代码
    s/   ╰─/ ╰─/g                # 压缩多余空格
    s/^[[:space:]]*//            # 删除行首空格
    s/[[:space:]]*$//            # 删除行尾空格
')

# mango icon
icon="$HOME/.config/mango/assets/mango-logo.png"

if [[ -z "$output" ]]; then
    # notify-send --icon="$icon" -t 1000 "Mango Status" "config OK"
    exit 0
fi

notify-send --urgency=critical --icon="$icon" "Mango Status" "$output"

