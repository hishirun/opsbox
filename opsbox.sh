#!/usr/bin/env bash
set -uo pipefail

OPSBOX_ROOT=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
VERSION=1.5.0
export OPSBOX_VERSION=$VERSION
# shellcheck source=lib/ui.sh
source "$OPSBOX_ROOT/lib/ui.sh"
# shellcheck source=lib/catalog.sh
source "$OPSBOX_ROOT/lib/catalog.sh"
ui_init
OPSBOX_RECENT=()

usage() {
    cat <<'HELP'
OpsBox — 服务器工具箱

用法: opsbox [命令] [参数]       不带参数进入主菜单
菜单: 1-7 进入分类 · /关键词 搜索 · . 最近使用 · u 更新 · h 首页 · 0/b 返回 · q 退出
直达: overview / check / ports / cpu / memory / services / update
      snell / reality / tcp / dns / ssh / dd 等命令均可直接使用；opsbox find 关键词搜索

主分类:
  [1] maintenance               系统与维护（概览、端口、进程、Swap、清理、更新）
  [2] connections               代理与转发（Snell、Reality、Hysteria2、SS2022、SOCKS5、Realm）
  [3] network-tools             网络与调优（体检、TCP/BBR、DNS、MTU、IPv6/NAT66）
  [4] protection                SSH 与安全（SSH 管理、防火墙、Fail2Ban）
  [5] web                       建站与反代（静态导航站、HTTPS 反向代理）
  [6] diagnostics               诊断与云主机（性能测速、回程解锁、cloud-init、QGA）
  [7] recovery                  备份与高危（配置快照、还原迁移、DD 重装）

快捷命令:
  proxy [工具]                  代理协议安装与管理
  ipv6 [操作]                   随机 IPv6 SOCKS5（Docker）
  realm                         Realm TCP/UDP 转发
  tcp [legacy] / dns / mtu      TCP/BBR 调优 / DNS / MTU
  ssh / ssh-advanced            SSH 快捷管理 / 密钥、用户与安全审计
  firewall / fail2ban           防火墙 / SSH 防爆破
  site / reverse-proxy          静态导航站 / HTTPS 反向代理
  snapshot / recovery-tools     保存快照 / 备份还原与旧站迁移
  dd                            DD 重装（会清空系统盘，需输入 DD 确认）
  update / list / version / help  更新工具箱 / 命令列表 / 版本 / 帮助

代理工具: snell hysteria2 ss-2022 anytls anytls-reality tuic trojan
          reality shadow-tls socks-http
IPv6 SOCKS5 操作: setup install status logs restart stop uninstall
系统操作需要 Linux root（交互终端下自动尝试 sudo）。确认默认 [y/N]，OPSBOX_YES=1 可跳过常规确认。
HELP
}

require_root() {
    if [[ $(uname -s) != Linux ]]; then
        echo '服务管理仅支持 Linux。' >&2
        return 1
    fi
    if (( EUID != 0 )); then
        if [[ -t 0 && -t 1 ]] && command -v sudo >/dev/null 2>&1; then
            return 0
        fi
        echo '请使用 sudo bash opsbox.sh 或 sudo opsbox。' >&2
        return 1
    fi
}

run_module() {
    require_root || return
    local script="$1"
    shift
    if (( EUID != 0 )) && [[ -t 0 && -t 1 ]] && command -v sudo >/dev/null 2>&1; then
        sudo -E bash "$OPSBOX_ROOT/modules/$script" "$@"
    else
        bash "$OPSBOX_ROOT/modules/$script" "$@"
    fi
}

self_update() {
    if [[ -d "$OPSBOX_ROOT/.git" ]]; then
        printf '  正在通过 Git 更新 OpsBox（%s）...\n' "$OPSBOX_ROOT"
        git -C "$OPSBOX_ROOT" pull --ff-only
        return $?
    fi
    local ref=${OPSBOX_REF:-main}
    local url="https://raw.githubusercontent.com/hishirun/opsbox/${ref}/install.sh"
    local installer=''
    printf '  正在从 GitHub 更新 OpsBox（%s）...\n' "$OPSBOX_ROOT"
    if command -v curl >/dev/null 2>&1; then
        installer=$(curl -fsSL "$url") || { echo '下载更新脚本失败，请检查网络。' >&2; return 1; }
    elif command -v wget >/dev/null 2>&1; then
        installer=$(wget -qO- "$url") || { echo '下载更新脚本失败，请检查网络。' >&2; return 1; }
    else
        echo '请先安装 curl 或 wget。' >&2
        return 1
    fi
    OPSBOX_DIR="$OPSBOX_ROOT" OPSBOX_NO_RUN=1 bash -s -- --no-run <<< "$installer"
}

# Menus carry fixed commands, never arbitrary shell expressions.
catalog_lookup() {
    local wanted="$1" row id label command _terms kind _group _desc
    REPLY_LABEL='' REPLY_KIND=menu REPLY_COMMAND=''
    while IFS= read -r row; do
        IFS='|' read -r id label command _terms kind _group _desc <<< "$row"
        if [[ "$wanted" == "$id" || "$wanted" == "$command" ]]; then
            REPLY_LABEL=$label; REPLY_KIND=$kind; REPLY_COMMAND=$command
            return 0
        fi
    done < <(opsbox_catalog)
    return 1
}

record_recent() {
    local command="$1" old
    local -a next=("$command")
    for old in "${OPSBOX_RECENT[@]-}"; do
        [[ -n "$old" ]] || continue
        [[ "$old" == "$command" ]] || next+=("$old")
        (( ${#next[@]} < 5 )) || break
    done
    OPSBOX_RECENT=("${next[@]}")
}

perform_command() {
    local command="$1" kind=menu result
    local -a argv
    if catalog_lookup "$command"; then
        kind=$REPLY_KIND
        [[ "$kind" != action && "$kind" != danger ]] && record_recent "$command"
    fi
    IFS=' ' read -r -a argv <<< "$command"
    dispatch "${argv[@]}"
    result=$?
    case "$result" in 20|21) return "$result" ;; esac
    ui_status "$result"
    (( result != 130 )) || return 0
    if [[ "$kind" != menu || ( "$result" != 0 && "$result" != 130 ) ]]; then
        ui_pause || return $?
    fi
    return 0
}

resolve_shortcut() {
    REPLY_COMMAND=''
    case "$1" in
        p) REPLY_COMMAND=connections ;; n) REPLY_COMMAND=network-tools ;;
        s) REPLY_COMMAND=maintenance ;; a) REPLY_COMMAND=protection ;;
        w) REPLY_COMMAND=web ;; t) REPLY_COMMAND=diagnostics ;;
        r) REPLY_COMMAND=recovery ;; '!') REPLY_COMMAND=danger ;;
        u) REPLY_COMMAND=update ;;
        *) catalog_lookup "$1" || return 1 ;;
    esac
}

recent_menu() {
    local command label
    local -a entries=()
    for command in "${OPSBOX_RECENT[@]-}"; do
        [[ -n "$command" ]] || continue
        catalog_lookup "$command" || continue
        label=$REPLY_LABEL
        entries+=("$label|$command||menu")
    done
    if (( ${#entries[@]} == 0 )); then
        printf '\n  本次会话还没有使用记录。\n'
        ui_pause
    else
        section_menu '最近使用' "${entries[@]}"
    fi
}

search_menu() {
    local query="${1:-}" needle row id label command _terms kind _group _desc searchable choice index start end total page=0
    local -a matches=() exact=() related=()
    if [[ -z "$query" ]]; then
        printf '\n  搜索工具（名称 / 关键词，留空返回）：' >&2
        IFS= read -r query || return "$OPSBOX_QUIT_RC"
        [[ -n "$query" ]] || return 0
    fi
    needle=$(printf '%s' "$query" | tr '[:upper:]' '[:lower:]')
    while IFS= read -r row; do
        searchable=$(printf '%s' "$row" | tr '[:upper:]' '[:lower:]')
        [[ "$searchable" == *"$needle"* ]] || continue
        IFS='|' read -r id label command _terms kind _group _desc <<< "$row"
        if [[ "$needle" == "$(printf '%s' "$id" | tr '[:upper:]' '[:lower:]')" ||
              "$needle" == "$(printf '%s' "$label" | tr '[:upper:]' '[:lower:]')" ||
              "$needle" == "$command" ]]; then
            exact+=("$row")
        else
            related+=("$row")
        fi
    done < <(opsbox_catalog)
    (( ${#exact[@]} == 0 )) || matches+=("${exact[@]}")
    (( ${#related[@]} == 0 )) || matches+=("${related[@]}")
    total=${#matches[@]}
    if (( total == 0 )); then
        printf '\n  没有找到“%s”。试试：端口、证书、SSH、IPv6。\n' "$query"
        ui_pause
        return $?
    fi
    while true; do
        ui_header '搜索工具' "关键词：$query · 共 $total 项"
        start=$((page * 10)); end=$((start + 10))
        (( end <= total )) || end=$total
        for ((index=start; index<end; index++)); do
            IFS='|' read -r id label command _terms kind _group _desc <<< "${matches[index]}"
            ui_item "$((index - start + 1))" "$label" "$command" "$kind"
        done
        (( total <= 10 )) || printf '\n  第 %s / %s 页 · n 下一页 · p 上一页\n' "$((page + 1))" "$(((total + 9) / 10))"
        ui_controls
        ui_read choice || return $?
        case "$choice" in
            0) return 0 ;;
            n) (( end >= total )) || page=$((page + 1)); continue ;;
            p) (( page == 0 )) || page=$((page - 1)); continue ;;
        esac
        if [[ "$choice" =~ ^([1-9]|10)$ ]] && (( choice <= end - start )); then
            IFS='|' read -r id label command _terms kind _group _desc <<< "${matches[start + choice - 1]}"
            perform_command "$command" || return $?
        fi
    done
}

section_menu() {
    local title="$1" entry label target detail kind choice index result
    shift
    local -a entries=("$@")
    while true; do
        ui_header "$title" '输入编号直达 · /关键词 搜索 · . 最近使用'
        index=1
        for entry in "${entries[@]}"; do
            IFS='|' read -r label target detail kind <<< "$entry"
            ui_item "$index" "$label" "$detail" "${kind:-}"
            index=$((index + 1))
        done
        ui_controls
        ui_read choice || return $?
        case "$choice" in
            '') continue ;;
            0) return 0 ;;
            /*) search_menu "${choice#/}"; result=$? ;;
            .) recent_menu; result=$? ;;
            *)
                if [[ "$choice" =~ ^[1-9][0-9]?$ ]] && (( choice <= ${#entries[@]} )); then
                    entry=${entries[choice - 1]}
                    IFS='|' read -r label target detail kind <<< "$entry"
                    perform_command "$target"; result=$?
                elif resolve_shortcut "$choice"; then
                    perform_command "$REPLY_COMMAND"; result=$?
                else
                    search_menu "$choice"; result=$?
                fi ;;
        esac
        case "$result" in 20|21) return "$result" ;; esac
    done
}

group_menu() {
    local wanted_group="$1" title='' row key glabel _gsummary id label command _terms kind group desc
    local -a entries=()
    while IFS= read -r row; do
        IFS='|' read -r key glabel _gsummary <<< "$row"
        if [[ "$key" == "$wanted_group" ]]; then
            title=$glabel
            break
        fi
    done < <(opsbox_groups)
    while IFS= read -r row; do
        IFS='|' read -r id label command _terms kind group desc <<< "$row"
        [[ "$group" == "$wanted_group" ]] || continue
        entries+=("$label|$command|$desc|$kind")
    done < <(opsbox_catalog)
    section_menu "${title:-$wanted_group}" "${entries[@]}"
}

connections_menu() { group_menu connections; }
network_tools_menu() { group_menu network-tools; }
maintenance_menu() { group_menu maintenance; }
protection_menu() { group_menu protection; }
web_menu() { group_menu web; }
diagnostics_menu() { group_menu diagnostics; }
recovery_menu() { group_menu recovery; }

danger_menu() {
    section_menu '高影响操作' \
        'DD 重装系统 [高风险]|dd|清空系统盘 · 需输入 DD 确认|danger'
}

ssh_center_menu() {
    section_menu 'SSH 管理' \
        'SSH 快捷操作|ssh|修改密码、端口及全局登录设置|menu' \
        'SSH 密钥与安全审计|ssh-advanced|用户、公钥、登录记录及加固|menu'
}

dispatch() {
    local command="${1:-help}" tool
    (( $# == 0 )) || shift
    case "$command" in
        help|-h|--help) usage ;;
        list)
            printf 'OpsBox 工具目录\n\n'
            opsbox_catalog | while IFS='|' read -r id label _cmd _terms _kind _group _desc; do
                printf '%-16s %s\n' "$id" "$label"
            done ;;
        find|search) search_menu "${*:-}" ;;
        version|--version) printf 'OpsBox %s\n' "$VERSION" ;;
        update) self_update ;;
        menu) main ;;
        connections) connections_menu ;;
        network-tools) network_tools_menu ;;
        maintenance) maintenance_menu ;;
        protection|security) protection_menu ;;
        web) web_menu ;;
        diagnostics) diagnostics_menu ;;
        recovery) recovery_menu ;;
        recovery-tools) run_module system/manage.sh recovery "$@" ;;
        danger) danger_menu ;;
        ssh-center) ssh_center_menu ;;
        proxy)
            tool="${1:-menu}"
            (( $# == 0 )) || shift
            case "$tool" in
                menu) run_module vps-proxy/vps-proxy.sh "$@" ;;
                tcp-tune) run_module system/manage.sh tcp "$@" ;;
                snell|hysteria2|ss-2022|anytls|anytls-reality|tuic|trojan|reality|shadow-tls|socks-http)
                    run_module "vps-proxy/$tool.sh" "$@" ;;
                *) printf '未知代理工具: %s\n' "$tool" >&2; return 2 ;;
            esac ;;
        ipv6) run_module random-ipv6-socks/manage.sh "$@" ;;
        ipv6-status) dispatch ipv6 status ;;
        ipv6-logs) dispatch ipv6 logs ;;
        ipv6-setup) dispatch ipv6 setup ;;
        realm) run_module realm/realm.sh "$@" ;;
        ssh) run_module ssh/ssh.sh "$@" ;;
        overview|check|ports|port-check|cpu|memory|services|network|ipv6-system|nat66|tcp|dns|mtu|system|swap|cleanup|updates|timezone|ssh-advanced|firewall|fail2ban|site|reverse-proxy|test|cloud|snapshot|dd)
            run_module system/manage.sh "$command" "$@" ;;
        snell|reality|hysteria2|ss-2022|anytls|anytls-reality|tuic|trojan|shadow-tls|socks-http)
            dispatch proxy "$command" "$@" ;;
        *) printf '未知命令: %s（运行 opsbox help 查看帮助）\n' "$command" >&2; return 2 ;;
    esac
}

main() {
    local choice target result summary row key label desc index
    local -a group_keys=() group_labels=() group_descs=()
    if (( $# )); then
        dispatch "$@"; result=$?
        case "$result" in 20) main ;; 21) return 0 ;; *) return "$result" ;; esac
        return
    fi
    while IFS= read -r row; do
        IFS='|' read -r key label desc <<< "$row"
        group_keys+=("$key")
        group_labels+=("$label")
        group_descs+=("$desc")
    done < <(opsbox_groups)
    summary=$(ui_machine_summary)
    while true; do
        ui_header '主菜单' "$summary"
        for ((index=0; index<${#group_keys[@]}; index++)); do
            ui_item "$((index + 1))" "${group_labels[index]}" "${group_descs[index]}"
        done
        ui_rule
        if (( $(ui_columns) >= 60 )); then
            printf '  %s/关键词 搜索  ·  . 最近使用  ·  u 更新  ·  ? 帮助  ·  0/q 退出%s\n' "$UI_DIM" "$UI_RESET"
            printf '  %s提示：也可直接输入 snell / tcp / ports / dd 等命令直达%s\n' "$UI_DIM" "$UI_RESET"
        else
            printf '  %s/搜索 · .最近 · u更新 · 0/q退出%s\n' "$UI_DIM" "$UI_RESET"
        fi
        ui_read choice; result=$?
        case "$result" in 20) continue ;; 21) return 0 ;; esac
        case "$choice" in
            0) return 0 ;;
            '') continue ;;
            '?') usage; ui_pause; result=$? ;;
            /*) search_menu "${choice#/}"; result=$? ;;
            .) recent_menu; result=$? ;;
            *)
                if [[ "$choice" =~ ^[1-9]$ ]] && (( choice <= ${#group_keys[@]} )); then
                    target=${group_keys[choice - 1]}
                    perform_command "$target"; result=$?
                elif resolve_shortcut "$choice"; then
                    perform_command "$REPLY_COMMAND"; result=$?
                else
                    search_menu "$choice"; result=$?
                fi ;;
        esac
        [[ "$result" != "$OPSBOX_QUIT_RC" ]] || return 0
    done
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then main "$@"; fi
