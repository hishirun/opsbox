#!/usr/bin/env bash
# Shared, dependency-free terminal presentation. Importing this file has no side effects.
OPSBOX_VERSION=${OPSBOX_VERSION:-1.5.0}
OPSBOX_HOME_RC=20
OPSBOX_QUIT_RC=21
UI_RESET='' UI_BOLD='' UI_ACCENT='' UI_DIM='' UI_GOOD='' UI_WARN=''
UI_SECONDARY='' UI_DANGER=''
# Consumed by the imported system-module status messages.
export UI_GOOD

ui_init() {
    UI_RESET='' UI_BOLD='' UI_ACCENT='' UI_DIM='' UI_GOOD='' UI_WARN=''
    UI_SECONDARY='' UI_DANGER=''
    if [[ -z ${NO_COLOR:-} && ${TERM:-dumb} != dumb ]] && { [[ -t 1 ]] || [[ ${OPSBOX_COLOR:-auto} == always ]]; }; then
        UI_RESET=$'\033[0m'; UI_BOLD=$'\033[1m'
        UI_DIM=$'\033[90m'; UI_GOOD=$'\033[32m'; UI_WARN=$'\033[33m'; UI_DANGER=$'\033[91m'
        if ui_anime; then
            UI_ACCENT=$'\033[35m'; UI_SECONDARY=$'\033[96m'
            case "${TERM:-}" in
                *256color*|*direct*)
                    UI_ACCENT=$'\033[38;5;183m'; UI_SECONDARY=$'\033[38;5;117m' ;;
            esac
        else
            UI_ACCENT=$'\033[36m'; UI_SECONDARY=$'\033[94m'
            case "${TERM:-}" in
                *256color*|*direct*)
                    UI_ACCENT=$'\033[38;5;75m'; UI_SECONDARY=$'\033[38;5;110m' ;;
            esac
        fi
    fi
}
ui_anime() { [[ ${OPSBOX_THEME:-clean} == anime ]]; }
ui_plain() { [[ ${OPSBOX_THEME:-clean} == plain ]]; }
ui_columns() {
    local columns=${COLUMNS:-80}
    [[ $columns =~ ^[0-9]{2,3}$ ]] || columns=80
    (( columns >= 36 )) || columns=36
    (( columns <= 100 )) || columns=100
    printf '%s' "$columns"
}
ui_rule() {
    local count line
    count=$(ui_columns)
    printf -v line '%*s' "$((count - 4))" ''
    printf '  %s%s%s\n' "$UI_DIM" "${line// /─}" "$UI_RESET"
}
ui_header() {
    local title=${1:-主菜单} description=${2:-}
    if [[ -t 1 && ${TERM:-dumb} != dumb && ${OPSBOX_CLEAR:-1} != 0 ]]; then
        printf '\033[2J\033[H'
    fi
    if ui_anime; then
        printf '\n  %s%s✦ OpsBox%s  %sv%s%s' "$UI_BOLD" "$UI_ACCENT" "$UI_RESET" "$UI_DIM" "$OPSBOX_VERSION" "$UI_RESET"
        if (( $(ui_columns) >= 60 )); then
            printf '  %s· 星光工具箱%s' "$UI_SECONDARY" "$UI_RESET"
        fi
        printf '\n  %s(ฅ\047ω\047ฅ)%s  %s%s%s\n' "$UI_ACCENT" "$UI_RESET" "$UI_BOLD" "$title" "$UI_RESET"
    else
        printf '\n  %s%sOpsBox%s %sv%s%s  %s·%s  %s%s%s\n' \
            "$UI_BOLD" "$UI_ACCENT" "$UI_RESET" "$UI_DIM" "$OPSBOX_VERSION" "$UI_RESET" \
            "$UI_DIM" "$UI_RESET" "$UI_BOLD" "$title" "$UI_RESET"
    fi
    [[ -z $description ]] || printf '  %s%s%s\n' "$UI_DIM" "$description" "$UI_RESET"
    ui_rule
}
ui_section() {
    local marker=''
    if ui_anime; then marker='✧ '; fi
    printf '\n  %s%s%s%s\n' "$UI_SECONDARY" "$marker" "$1" "$UI_RESET"
}
ui_item() {
    local accent=$UI_ACCENT text_color=''
    if [[ ${4:-} == danger ]]; then accent=$UI_DANGER; text_color=$UI_DANGER; fi
    if ui_plain; then
        printf '  %s%2s%s  ' "$accent" "$1" "$UI_RESET"
    else
        printf '  %s[%2s]%s  ' "$accent" "$1" "$UI_RESET"
    fi
    printf '%s%s%s' "$text_color" "$2" "$UI_RESET"
    if [[ -n ${3:-} ]]; then
        if (( $(ui_columns) >= 64 )); then
            printf '  %s%s%s' "$UI_DIM" "$3" "$UI_RESET"
        fi
    fi
    printf '\n'
}
ui_category_pair() {
    # Fixed-width Chinese labels keep the two columns aligned without padding ANSI bytes.
    printf '  %s[%s]%s %s    %s[%s]%s %s\n' \
        "$UI_ACCENT" "$1" "$UI_RESET" "$2" "$UI_ACCENT" "$3" "$UI_RESET" "$4"
}
ui_controls() {
    ui_rule
    printf '  %s0/b 返回  ·  h 首页  ·  / 搜索  ·  q 退出%s\n' "$UI_DIM" "$UI_RESET"
}
ui_prompt() { printf '\n  %s选择 › %s' "$UI_ACCENT" "$UI_RESET" >&2; }
ui_read() {
    local __ui_name=$1 __ui_value=''
    ui_prompt
    IFS= read -r __ui_value || return "$OPSBOX_QUIT_RC"
    case "$__ui_value" in
        h|H) return "$OPSBOX_HOME_RC" ;;
        q|Q) return "$OPSBOX_QUIT_RC" ;;
        b|B) __ui_value=0 ;;
    esac
    printf -v "$__ui_name" '%s' "$__ui_value"
}
# Three-tier confirmation:
# - ui_confirm "提示文案"              -> Level 1: [y/N] (accepts y/Y/yes/YES; respects OPSBOX_YES=1)
# - ui_confirm "提示文案" "DD"         -> Level 2: exact danger word (never bypassed by OPSBOX_YES)
ui_confirm() {
    local __ui_msg=${1:-确认继续？} __ui_word=${2:-} __ui_ans=''
    if [[ -n $__ui_word ]]; then
        printf '  %s%s（输入 %s 确认，留空取消）：%s' "$UI_DANGER" "$__ui_msg" "$__ui_word" "$UI_RESET" >&2
        IFS= read -r __ui_ans || return 1
        [[ "$__ui_ans" == "$__ui_word" ]]
        return
    fi
    if [[ ${OPSBOX_YES:-0} == 1 ]]; then
        return 0
    fi
    printf '  %s%s [y/N]: %s' "$UI_WARN" "$__ui_msg" "$UI_RESET" >&2
    IFS= read -r __ui_ans || return 1
    case "$__ui_ans" in
        y|Y|yes|YES|Yes) return 0 ;;
        *) return 1 ;;
    esac
}
ui_pause() {
    local __ui_reply=''
    printf '\n  %s回车继续 · h 首页 · q 退出%s ' "$UI_DIM" "$UI_RESET" >&2
    IFS= read -r __ui_reply || return "$OPSBOX_QUIT_RC"
    case "$__ui_reply" in
        h|H) return "$OPSBOX_HOME_RC" ;;
        q|Q) return "$OPSBOX_QUIT_RC" ;;
    esac
}
ui_status() {
    case "$1" in
        0|20|21|130) return 0 ;;
        *) printf '\n  %s操作未完成（退出码 %s）%s\n' "$UI_WARN" "$1" "$UI_RESET" >&2 ;;
    esac
}
ui_machine_summary() {
    local os='' memory='' disk=''
    if [[ -r /etc/os-release ]]; then
        os=$(sed -n 's/^PRETTY_NAME=//p' /etc/os-release | head -n 1)
        os=${os#\"}; os=${os%\"}
    else
        os=$(uname -s)
    fi
    if [[ -r /proc/meminfo ]]; then
        memory=$(awk '/^MemTotal:/ {t=$2} /^MemAvailable:/ {a=$2} END {if(t) printf "内存 %.0f%%", (t-a)*100/t}' /proc/meminfo)
    fi
    disk=$(df -P / 2>/dev/null | awk 'NR==2 {print "磁盘 " $5}')
    printf '%s' "$os"
    [[ -z $memory ]] || printf ' · %s' "$memory"
    [[ -z $disk ]] || printf ' · %s' "$disk"
}
