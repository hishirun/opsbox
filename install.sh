#!/usr/bin/env bash
set -euo pipefail

# Installs source files only. Service installation is a separate menu action.
auto_run=1
if [[ ${OPSBOX_NO_RUN:-0} == 1 ]]; then
    auto_run=0
fi
for arg in "$@"; do
    case "$arg" in
        --no-run) auto_run=0 ;;
        --run) auto_run=1 ;;
        -h|--help)
            printf '用法: install.sh [--no-run]\n'
            printf '  --no-run   仅安装/更新，不自动进入交互菜单\n'
            exit 0 ;;
    esac
done

ref=${OPSBOX_REF:-main}
destination=${OPSBOX_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/opsbox}
case "$destination" in
    /*) ;; *) echo 'OPSBOX_DIR 必须是绝对路径。' >&2; exit 1 ;;
esac
if [[ -e "$destination" && ! -f "$destination/opsbox.sh" ]]; then
    echo '目标目录已存在且不是 OpsBox，请设置另一个 OPSBOX_DIR。' >&2
    exit 1
fi
if [[ -d "$destination/.git" ]]; then
    echo '这是 Git 工作副本，请使用 git pull 更新，以保留本地改动。' >&2
    exit 1
fi

work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
url="https://codeload.github.com/hishirun/opsbox/tar.gz/$ref"
if command -v curl >/dev/null 2>&1; then
    curl -fSL --retry 2 --connect-timeout 15 --max-time 180 "$url" -o "$work/source.tar.gz"
elif command -v wget >/dev/null 2>&1; then
    wget --timeout=30 -O "$work/source.tar.gz" "$url"
else
    echo '请先安装 curl 或 wget。' >&2
    exit 1
fi
mkdir "$work/source"
tar -xzf "$work/source.tar.gz" --strip-components=1 -C "$work/source"
test -f "$work/source/opsbox.sh"
test -f "$work/source/lib/ui.sh"
test -f "$work/source/lib/catalog.sh"
test -f "$work/source/modules/random-ipv6-socks/manage.sh"
mkdir -p "$destination"
# .env and data/ are not distributed, so upgrades preserve runtime state.
cp -R "$work/source/." "$destination/"
chmod +x "$destination/opsbox.sh"
if [[ -n "${OPSBOX_BIN_DIR:-}" ]]; then
    bin_dir=$OPSBOX_BIN_DIR
elif (( EUID == 0 )); then
    bin_dir=/usr/local/bin
else
    bin_dir="$HOME/.local/bin"
fi
mkdir -p "$bin_dir"

install_launcher() {
    local name="$1"
    if [[ -L "$bin_dir/$name" ]] || { [[ -e "$bin_dir/$name" ]] && ! grep -q '^# OpsBox launcher$' "$bin_dir/$name"; }; then
        return 1
    fi
    # A wrapper keeps source-relative module paths valid.
    printf '#!/usr/bin/env bash\n# OpsBox launcher\nexec bash %q "$@"\n' "$destination/opsbox.sh" > "$work/launcher-$name"
    chmod 0755 "$work/launcher-$name"
    mv "$work/launcher-$name" "$bin_dir/$name"
    return 0
}

if install_launcher opsbox; then
    alias_note=''
    if install_launcher ob; then
        alias_note="（快捷别名：ob）"
    fi
    printf '已安装 OpsBox：%s\n运行：%s/opsbox%s\n' "$destination" "$bin_dir" "$alias_note"
else
    echo "已安装到 $destination；$bin_dir/opsbox 已存在，未覆盖。"
fi

if [[ "$auto_run" == 1 && -t 0 && -t 1 ]]; then
    exec bash "$destination/opsbox.sh"
fi
