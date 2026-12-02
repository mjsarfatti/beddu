#!/usr/bin/env bash
# pen.sh - Print pretty text

[[ ${BEDDU_PEN_LOADED-} ]] && return
readonly BEDDU_PEN_LOADED=true

# Print text with ANSI color codes and text formatting
#
# Usage:
#   pen [options] text
# Options:
#   -n: No newline after text
#   bold: Bold text
#   italic: Italic text
#   underline: Underline text
#   black|red|green|yellow|blue|purple|cyan|white|grey|gray: Color text
#   [0-255]: ANSI 256 color number
# Examples:
#   pen "Hello, world!"
#   pen -n "Hello, world!"
#   pen bold "Hello, world!"
#   pen italic blue "Hello, world!"
#   pen -n 219 underline "Hello, world!"
pen() {
    local new_line="\n"
    local text="${*: -1}"
    local args=("${@:1:$#-1}")
    local format_code=""
    local reset_code="\033[0m"

    # bash 4.3 with set -u sees an empty "${args[@]}" as unbound.
    for arg in ${args[@]+"${args[@]}"}; do
        arg=${arg,,}
        case "$arg" in
        -n) new_line="" ;;
        bold) format_code+="\033[1m" ;;
        italic) format_code+="\033[3m" ;;
        underline) format_code+="\033[4m" ;;
        black) format_code+="\033[30m" ;;
        red) format_code+="\033[31m" ;;
        green) format_code+="\033[32m" ;;
        yellow) format_code+="\033[33m" ;;
        blue) format_code+="\033[34m" ;;
        purple) format_code+="\033[35m" ;;
        cyan) format_code+="\033[36m" ;;
        white) format_code+="\033[37m" ;;
        grey | gray) format_code+="\033[90m" ;;
        [0-9]*)
            if [[ "$arg" =~ ^[0-9]+$ ]] && [ "$arg" -ge 0 ] && [ "$arg" -le 255 ]; then
                format_code+="\033[38;5;${arg}m"
            fi
            ;;
        *) ;; # Ignore invalid arguments
        esac
    done

    printf "%b%s%b%b" "${format_code}" "${text}" "${reset_code}" "${new_line}"
}
