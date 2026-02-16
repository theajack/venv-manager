#!/usr/bin/env bash

# 交互式 conda 环境选择器
# 用法: source start.sh

# ── 检测 shell 类型 ──
__conda_shell=""
if [ -n "$ZSH_VERSION" ]; then
    __conda_shell="zsh"
elif [ -n "$BASH_VERSION" ]; then
    __conda_shell="bash"
else
    echo "不支持的 shell，请使用 bash 或 zsh"
    return 1 2>/dev/null || exit 1
fi

# ── 检测是否通过 source 执行 ──
if [ "$__conda_shell" = "zsh" ]; then
    if [[ "$ZSH_EVAL_CONTEXT" != *:file ]]; then
        echo ""
        printf "  \033[31m请使用 source 执行此脚本:\033[0m\n"
        printf "    \033[33msource %s\033[0m\n" "$0"
        echo ""
        exit 1
    fi
else
    if [ "${BASH_SOURCE[0]}" = "$0" ]; then
        echo ""
        printf "  \033[31m请使用 source 执行此脚本:\033[0m\n"
        printf "    \033[33msource %s\033[0m\n" "$0"
        echo ""
        exit 1
    fi
fi

# ── 工具函数 ──
__ag() {
    if [ "$__conda_shell" = "zsh" ]; then
        eval "echo \"\${$1[$2]}\""
    else
        eval "echo \"\${$1[$(($2 - 1))]}\""
    fi
}

__al() {
    eval "echo \"\${#$1[@]}\""
}

__read_key() {
    if [ "$__conda_shell" = "zsh" ]; then
        read -rsk1 "$1"
    else
        read -rsn1 "$1"
    fi
}

__is_enter() {
    [ "$1" = "" ] || [ "$1" = $'\n' ]
}

# ── 选择 Python 版本并创建环境 ──
__conda_select_py() {
    local env_name="$1"
    local __pyvers=("3.13" "3.12" "3.11" "3.10" "3.9" "2.7")
    local vcount vsel i item key pyver
    vcount=$(__al __pyvers)
    vsel=1

    echo ""
    printf "  \033[1m选择 Python 版本\033[0m  (↑↓ 选择, Enter 确认, q 取消)\n"
    echo ""

    for i in $(seq 1 "$vcount"); do
        item=$(__ag __pyvers "$i")
        if [ "$i" -eq "$vsel" ]; then
            printf "  \033[32m❯ Python %s\033[0m\n" "$item"
        else
            printf "    Python %s\n" "$item"
        fi
    done

    printf "\033[?25l"
    trap 'printf "\033[?25h"' INT TERM

    while true; do
        key=""
        __read_key key

        if [ "$key" = $'\e' ]; then
            __read_key key
            __read_key key
            case "$key" in
                A)
                    vsel=$((vsel - 1))
                    [ "$vsel" -lt 1 ] && vsel=$vcount
                    ;;
                B)
                    vsel=$((vsel + 1))
                    [ "$vsel" -gt "$vcount" ] && vsel=1
                    ;;
                *) continue ;;
            esac
        elif __is_enter "$key"; then
            printf "\033[?25h"
            pyver=$(__ag __pyvers "$vsel")
            echo ""
            printf "  正在创建环境 \033[33m%s\033[0m (Python %s) ...\n" "$env_name" "$pyver"
            echo ""
            conda create -n "$env_name" python="$pyver" -y
            if [ $? -eq 0 ]; then
                printf "  \033[32m环境 %s 创建成功!\033[0m\n" "$env_name"
                __created_env="$env_name"
            else
                printf "  \033[31m环境创建失败\033[0m\n"
                __created_env=""
            fi
            return 0
        elif [ "$key" = "q" ] || [ "$key" = "Q" ]; then
            printf "\033[?25h"
            echo ""
            echo "  已取消创建"
            return 1
        else
            continue
        fi

        # 重绘
        printf "\033[%dA" "$vcount"
        for i in $(seq 1 "$vcount"); do
            item=$(__ag __pyvers "$i")
            printf "\033[2K"
            if [ "$i" -eq "$vsel" ]; then
                printf "  \033[32m❯ Python %s\033[0m\n" "$item"
            else
                printf "    Python %s\n" "$item"
            fi
        done
    done
}

# ── 主选择器 ──
__conda_select_env() {
    local __envs=()
    local line count selected i item key _selected_env new_name env_name confirm
    while IFS= read -r line; do
        [ -n "$line" ] && __envs+=("$line")
    done < <(conda env list 2>/dev/null | grep -v "^#" | grep -v "^$" | awk '{print $1}')

    count=$(__al __envs)

    if [ "$count" -eq 0 ]; then
        echo "未找到 conda 环境"
        return 1
    fi

    selected=1

    echo ""
    printf "  \033[1mConda 环境选择器\033[0m  (↑↓ 选择, Enter 确认, n 新建, d 删除, q 退出)\n"
    echo ""

    for i in $(seq 1 "$count"); do
        item=$(__ag __envs "$i")
        if [ "$i" -eq "$selected" ]; then
            printf "  \033[32m❯ %s\033[0m\n" "$item"
        else
            printf "    %s\n" "$item"
        fi
    done

    printf "\033[?25l"
    trap 'printf "\033[?25h"' INT TERM

    _selected_env=""

    while true; do
        key=""
        __read_key key

        if [ "$key" = $'\e' ]; then
            __read_key key
            __read_key key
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
        elif __is_enter "$key"; then
            printf "\033[?25h"
            _selected_env=$(__ag __envs "$selected")
            echo ""
            printf "  激活环境: \033[32m%s\033[0m\n" "$_selected_env"
            echo ""
            break
        elif [ "$key" = "n" ] || [ "$key" = "N" ]; then
            printf "\033[?25h"
            echo ""
            printf "  \033[33m输入新环境名称:\033[0m "
            new_name=""
            read -r new_name
            if [ -z "$new_name" ]; then
                echo "  名称不能为空，已取消"
                __conda_select_env
                return $?
            else
                __created_env=""
                __conda_select_py "$new_name"
                if [ -n "$__created_env" ]; then
                    _selected_env="$__created_env"
                    echo ""
                    printf "  激活环境: \033[32m%s\033[0m\n" "$_selected_env"
                    echo ""
                    break
                fi
                __conda_select_env
                return $?
            fi
        elif [ "$key" = "d" ] || [ "$key" = "D" ]; then
            env_name=$(__ag __envs "$selected")
            if [ "$env_name" = "base" ]; then
                continue
            fi
            printf "\033[?25h"
            echo ""
            printf "  \033[31m确认删除环境 \"%s\"? 输入 yes 确认:\033[0m " "$env_name"
            confirm=""
            read -r confirm
            if [ "$confirm" = "yes" ]; then
                printf "  正在删除 %s ...\n" "$env_name"
                conda deactivate 2>/dev/null
                conda env remove -n "$env_name" -y
                printf "  \033[32m已删除 %s\033[0m\n" "$env_name"
            else
                echo "  已取消删除"
            fi
            __conda_select_env
            return $?
        elif [ "$key" = "q" ] || [ "$key" = "Q" ]; then
            printf "\033[?25h"
            echo ""
            echo "  已取消"
            return 0
        else
            continue
        fi

        # 重绘菜单
        printf "\033[%dA" "$count"
        for i in $(seq 1 "$count"); do
            item=$(__ag __envs "$i")
            printf "\033[2K"
            if [ "$i" -eq "$selected" ]; then
                printf "  \033[32m❯ %s\033[0m\n" "$item"
            else
                printf "    %s\n" "$item"
            fi
        done
    done

    if [ -n "$_selected_env" ]; then
        local __hook_shell="bash"
        [ "$__conda_shell" = "zsh" ] && __hook_shell="zsh"
        eval "$(conda "shell.$__hook_shell" hook)"
        conda activate "$_selected_env"
    fi
}

__conda_select_env
