#!/usr/bin/env bash

# Interactive Python venv selector
# Usage: source python.sh

# ── Detect shell type ──
__venv_shell=""
if [ -n "$ZSH_VERSION" ]; then
    __venv_shell="zsh"
elif [ -n "$BASH_VERSION" ]; then
    __venv_shell="bash"
else
    echo "Unsupported shell, please use bash or zsh"
    return 1 2>/dev/null || exit 1
fi

# ── Check if sourced ──
if [ "$__venv_shell" = "zsh" ]; then
    if [[ "$ZSH_EVAL_CONTEXT" != *:file ]]; then
        echo ""
        printf "  \033[31mPlease source this script:\033[0m\n"
        printf "    \033[33msource %s\033[0m\n" "$0"
        echo ""
        exit 1
    fi
else
    if [ "${BASH_SOURCE[0]}" = "$0" ]; then
        echo ""
        printf "  \033[31mPlease source this script:\033[0m\n"
        printf "    \033[33msource %s\033[0m\n" "$0"
        echo ""
        exit 1
    fi
fi

# ── Venv search directory (default: current directory) ──
__venv_base="${1:-.}"

# ── Utilities ──
__vag() {
    if [ "$__venv_shell" = "zsh" ]; then
        eval "echo \"\${$1[$2]}\""
    else
        eval "echo \"\${$1[$(($2 - 1))]}\""
    fi
}

__val() {
    eval "echo \"\${#$1[@]}\""
}

__vread_key() {
    if [ "$__venv_shell" = "zsh" ]; then
        read -rsk1 "$1"
    else
        read -rsn1 "$1"
    fi
}

__vis_enter() {
    [ "$1" = "" ] || [ "$1" = $'\n' ]
}

# ── Find venvs: directories containing bin/activate or Scripts/activate ──
__venv_find() {
    local __results=()
    local dir activate_path name

    # Search for venvs in base directory (depth 2)
    while IFS= read -r activate_path; do
        # Get the venv directory (parent of bin/ or Scripts/)
        dir=$(dirname "$(dirname "$activate_path")")
        name=$(basename "$dir")
        __results+=("$dir")
    done < <(find "$__venv_base" -maxdepth 3 \( -path "*/bin/activate" -o -path "*/Scripts/activate" \) -type f 2>/dev/null | sort)

    # Also check common venv locations
    local common_dirs=("$HOME/.venvs" "$HOME/venvs" "$HOME/.virtualenvs")
    for dir in "${common_dirs[@]}"; do
        if [ -d "$dir" ]; then
            while IFS= read -r activate_path; do
                local vdir
                vdir=$(dirname "$(dirname "$activate_path")")
                # Avoid duplicates
                local dup=0 existing
                for existing in "${__results[@]}"; do
                    if [ "$existing" = "$vdir" ]; then
                        dup=1
                        break
                    fi
                done
                [ "$dup" -eq 0 ] && __results+=("$vdir")
            done < <(find "$dir" -maxdepth 2 \( -path "*/bin/activate" -o -path "*/Scripts/activate" \) -type f 2>/dev/null | sort)
        fi
    done

    # Output results
    local r
    for r in "${__results[@]}"; do
        echo "$r"
    done
}

# ── Create new venv ──
__venv_create() {
    local venv_name="$1"
    local venv_path="$__venv_base/$venv_name"

    # Check available python commands
    local __pycmds=()
    local cmd
    for cmd in python3 python python3.13 python3.12 python3.11 python3.10 python3.9; do
        if command -v "$cmd" >/dev/null 2>&1; then
            local ver
            ver=$("$cmd" --version 2>&1 | awk '{print $2}')
            __pycmds+=("$cmd ($ver)")
        fi
    done

    local pcount
    pcount=$(__val __pycmds)

    if [ "$pcount" -eq 0 ]; then
        printf "  \033[31mNo Python interpreter found\033[0m\n"
        return 1
    fi

    local psel i item key
    psel=1

    echo ""
    printf "  \033[1mSelect Python Interpreter\033[0m  (Up/Down: select, Enter: confirm, q: cancel)\n"
    echo ""

    for i in $(seq 1 "$pcount"); do
        item=$(__vag __pycmds "$i")
        if [ "$i" -eq "$psel" ]; then
            printf "  \033[32m❯ %s\033[0m\n" "$item"
        else
            printf "    %s\n" "$item"
        fi
    done

    printf "\033[?25l"
    trap 'printf "\033[?25h"' INT TERM

    while true; do
        key=""
        __vread_key key

        if [ "$key" = $'\e' ]; then
            __vread_key key
            __vread_key key
            case "$key" in
                A)
                    psel=$((psel - 1))
                    [ "$psel" -lt 1 ] && psel=$pcount
                    ;;
                B)
                    psel=$((psel + 1))
                    [ "$psel" -gt "$pcount" ] && psel=1
                    ;;
                *) continue ;;
            esac
        elif __vis_enter "$key"; then
            printf "\033[?25h"
            item=$(__vag __pycmds "$psel")
            # Extract command name (before the space)
            cmd=$(echo "$item" | awk '{print $1}')
            echo ""
            printf "  Creating venv \033[33m%s\033[0m with %s ...\n" "$venv_path" "$item"
            echo ""
            "$cmd" -m venv "$venv_path"
            if [ $? -eq 0 ]; then
                printf "  \033[32mVenv %s created successfully!\033[0m\n" "$venv_path"
                __created_venv="$venv_path"
            else
                printf "  \033[31mFailed to create venv\033[0m\n"
                __created_venv=""
            fi
            return 0
        elif [ "$key" = "q" ] || [ "$key" = "Q" ]; then
            printf "\033[?25h"
            echo ""
            echo "  Creation cancelled"
            return 1
        else
            continue
        fi

        # Redraw
        printf "\033[%dA" "$pcount"
        for i in $(seq 1 "$pcount"); do
            item=$(__vag __pycmds "$i")
            printf "\033[2K"
            if [ "$i" -eq "$psel" ]; then
                printf "  \033[32m❯ %s\033[0m\n" "$item"
            else
                printf "    %s\n" "$item"
            fi
        done
    done
}

# ── Get activate script path ──
__venv_activate_path() {
    local venv_dir="$1"
    if [ -f "$venv_dir/bin/activate" ]; then
        echo "$venv_dir/bin/activate"
    elif [ -f "$venv_dir/Scripts/activate" ]; then
        echo "$venv_dir/Scripts/activate"
    fi
}

# ── Main selector ──
__venv_select() {
    local __venvs=()
    local __venv_names=()
    local line name
    while IFS= read -r line; do
        if [ -n "$line" ]; then
            __venvs+=("$line")
            name=$(basename "$line")
            # Show relative path if under current dir, otherwise full path
            if [[ "$line" == "$__venv_base"* ]]; then
                __venv_names+=("$name  \033[90m($line)\033[0m")
            else
                __venv_names+=("$name  \033[90m($line)\033[0m")
            fi
        fi
    done < <(__venv_find)

    local count selected i item key _selected_venv new_name env_path confirm
    count=$(__val __venvs)

    if [ "$count" -eq 0 ]; then
        echo ""
        printf "  No venvs found in \033[33m%s\033[0m\n" "$__venv_base"
        echo ""
        printf "  \033[33mCreate a new venv? (n: create, q: quit)\033[0m "
        local ans
        __vread_key ans
        echo ""
        if [ "$ans" = "n" ] || [ "$ans" = "N" ]; then
            printf "  \033[33mEnter new venv name:\033[0m "
            new_name=""
            read -r new_name
            if [ -n "$new_name" ]; then
                __created_venv=""
                __venv_create "$new_name"
                if [ -n "$__created_venv" ]; then
                    local act_path
                    act_path=$(__venv_activate_path "$__created_venv")
                    if [ -n "$act_path" ]; then
                        echo ""
                        printf "  Activating: \033[32m%s\033[0m\n" "$__created_venv"
                        echo ""
                        source "$act_path"
                    fi
                fi
            fi
        fi
        return 0
    fi

    selected=1

    echo ""
    printf "  \033[1mPython Venv Selector\033[0m  (Up/Down: select, Enter: confirm, n: new, d: delete, q: quit)\n"
    echo ""

    for i in $(seq 1 "$count"); do
        item=$(__vag __venvs "$i")
        name=$(basename "$item")
        if [ "$i" -eq "$selected" ]; then
            printf "  \033[32m❯ %s\033[0m  \033[90m(%s)\033[0m\n" "$name" "$item"
        else
            printf "    %s  \033[90m(%s)\033[0m\n" "$name" "$item"
        fi
    done

    printf "\033[?25l"
    trap 'printf "\033[?25h"' INT TERM

    _selected_venv=""

    while true; do
        key=""
        __vread_key key

        if [ "$key" = $'\e' ]; then
            __vread_key key
            __vread_key key
            case "$key" in
                A)
                    selected=$((selected - 1))
                    [ "$selected" -lt 1 ] && selected=$count
                    ;;
                B)
                    selected=$((selected + 1))
                    [ "$selected" -gt "$count" ] && selected=1
                    ;;
                *) continue ;;
            esac
        elif __vis_enter "$key"; then
            printf "\033[?25h"
            _selected_venv=$(__vag __venvs "$selected")
            echo ""
            printf "  Activating: \033[32m%s\033[0m\n" "$_selected_venv"
            echo ""
            break
        elif [ "$key" = "n" ] || [ "$key" = "N" ]; then
            printf "\033[?25h"
            echo ""
            printf "  \033[33mEnter new venv name:\033[0m "
            new_name=""
            read -r new_name
            if [ -z "$new_name" ]; then
                echo "  Name cannot be empty, cancelled"
                __venv_select
                return $?
            else
                __created_venv=""
                __venv_create "$new_name"
                if [ -n "$__created_venv" ]; then
                    _selected_venv="$__created_venv"
                    echo ""
                    printf "  Activating: \033[32m%s\033[0m\n" "$_selected_venv"
                    echo ""
                    break
                fi
                __venv_select
                return $?
            fi
        elif [ "$key" = "d" ] || [ "$key" = "D" ]; then
            env_path=$(__vag __venvs "$selected")
            printf "\033[?25h"
            echo ""
            printf "  \033[31mDelete venv \"%s\"? Type yes to confirm:\033[0m " "$env_path"
            confirm=""
            read -r confirm
            if [ "$confirm" = "yes" ]; then
                # Deactivate if currently in this venv
                if [ -n "$VIRTUAL_ENV" ] && [ "$VIRTUAL_ENV" = "$(cd "$env_path" 2>/dev/null && pwd)" ]; then
                    deactivate 2>/dev/null
                fi
                rm -rf "$env_path"
                printf "  \033[32m%s deleted\033[0m\n" "$env_path"
            else
                echo "  Deletion cancelled"
            fi
            __venv_select
            return $?
        elif [ "$key" = "q" ] || [ "$key" = "Q" ]; then
            printf "\033[?25h"
            echo ""
            echo "  Cancelled"
            return 0
        else
            continue
        fi

        # Redraw menu
        printf "\033[%dA" "$count"
        for i in $(seq 1 "$count"); do
            item=$(__vag __venvs "$i")
            name=$(basename "$item")
            printf "\033[2K"
            if [ "$i" -eq "$selected" ]; then
                printf "  \033[32m❯ %s\033[0m  \033[90m(%s)\033[0m\n" "$name" "$item"
            else
                printf "    %s  \033[90m(%s)\033[0m\n" "$name" "$item"
            fi
        done
    done

    # Activate selected venv
    if [ -n "$_selected_venv" ]; then
        local act_path
        act_path=$(__venv_activate_path "$_selected_venv")
        if [ -n "$act_path" ]; then
            source "$act_path"
        else
            printf "  \033[31mCannot find activate script in %s\033[0m\n" "$_selected_venv"
        fi
    fi
}

__venv_select
