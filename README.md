# OpsBox

常用服务器工具箱：代理与转发、网络调优、系统维护、SSH 与防护、建站反代、云主机诊断及备份恢复。

[![CI](https://github.com/hishirun/opsbox/actions/workflows/ci.yml/badge.svg)](https://github.com/hishirun/opsbox/actions/workflows/ci.yml)

## 安装

在 Linux 服务器上运行，安装过程只下载工具箱，不安装或修改任何服务：

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/hishirun/opsbox/main/install.sh)
```

root 安装后运行 `opsbox`（或短命令 `ob`）；在交互终端中运行安装脚本后会自动进入主菜单（传 `--no-run` 可仅安装不启动）。普通用户安装后运行 `~/.local/bin/opsbox`，在交互终端下需要 root 权限时会自动通过 `sudo` 提权。默认源码位于 `~/.local/share/opsbox`，可用 `OPSBOX_DIR=/opt/opsbox` 指定绝对路径。`OPSBOX_BIN_DIR` 可指定命令安装目录。

也可以直接运行 Git 工作副本：

```bash
git clone https://github.com/hishirun/opsbox.git
cd opsbox
sudo bash opsbox.sh
```

运行 `opsbox update`（或在主菜单按 `u`）即可一键更新工具箱，保留模块下的 `.env` 和 `data/`；更新源码不会重启服务。Git 工作副本会自动使用 `git pull --ff-only` 更新。

## 菜单与快速操作

首页采用 7 个清晰的纯数字主分类，单屏完整显示，无重复入口：

```text
  OpsBox v1.5.0  ·  主菜单
  Debian GNU/Linux 12 · 内存 24% · 磁盘 18%
  ────────────────────────────────────────────────────────────────────────────
  [ 1]  系统与维护  概览 · 端口 · 进程 · Swap · 清理 · 更新
  [ 2]  代理与转发  Snell · Reality · Hysteria2 · SS2022 · SOCKS5 · Realm
  [ 3]  网络与调优  体检 · TCP/BBR · DNS · MTU · IPv6/NAT66
  [ 4]  SSH 与安全  SSH 管理 · 防火墙 · Fail2Ban
  [ 5]  建站与反代  静态导航站 · HTTPS 反向代理
  [ 6]  诊断与云主机  性能测速 · 回程解锁 · cloud-init · QGA
  [ 7]  备份与高危  配置快照 · 还原迁移 · DD 重装 [高风险]
  ────────────────────────────────────────────────────────────────────────────
  /关键词 搜索  ·  . 最近使用  ·  u 更新  ·  ? 帮助  ·  0/q 退出
  提示：也可直接输入 snell / tcp / ports / dd 等命令直达
```

- **统一确认模型**：常规变更（TCP 调优、防火墙、SSH 设置、建站反代、服务卸载等）统一使用 `[y/N]` 确认（支持 `y`/`Y`/`yes`，默认取消；设置 `OPSBOX_YES=1` 可跳过常规确认），不再要求输入各种大写英文单词。仅 **DD 重装系统** 这类不可逆清盘操作保留 `DD` 口令确认。
- 输入 `snell`、`tcp`、`dns`、`overview`、`dd` 等工具名，可在菜单中直接打开；CLI 也支持 `opsbox snell`、`opsbox update`。
- 输入 `/端口`、`/证书` 等关键词搜索，精确名称优先显示，再选结果打开。搜索不会自动执行唯一结果。
- 输入 `.` 查看本次会话最近使用的工具。记录仅保存在内存，不写文件，不记录密码等自定义参数。
- `0` / `b` 返回上一层，`h` 回首页，`q` 退出，`u` 更新工具箱。
- 默认使用简洁清爽主题，支持彩色终端、`NO_COLOR=1` 和 `TERM=dumb`；也支持 `OPSBOX_THEME=anime`（星光动漫风）和 `OPSBOX_THEME=plain`（无装饰）。首页只读取本机系统、内存和磁盘信息，不为了显示状态联网或启动服务。

其余功能仍按用途归类，进入菜单不会自动安装服务、调整网络或迁移网站。`opsbox help` 可查看全部快捷命令，`opsbox version` 查看版本。

```bash
opsbox snell                # 直接进入 Snell（原命令 opsbox proxy snell 仍可用）
opsbox overview             # 系统概览
opsbox ports                # 监听端口
opsbox find 证书            # 搜索工具
opsbox ipv6 status         # 独立 Docker SOCKS5 状态
opsbox network             # 网络诊断与修复菜单
opsbox tcp                 # 统一 TCP / BBR 调优
opsbox ssh                 # 原有 SSH 快捷管理
opsbox ssh-advanced        # 密钥、用户及安全审计
opsbox firewall            # UFW/firewalld
opsbox reverse-proxy       # HTTPS 反代
opsbox recovery            # 快照、恢复、迁移
```

`opsbox tcp` 的第 2 项为“固定调优”，可选 64 MiB 通用预设或按手填带宽、RTT 计算 TCP 窗口；第 5 项“屏蔽 ICMP”、第 6 项“开放 ICMP”切换本机 Ping 应答并持久保存，第 7 项恢复原 TCP 参数。详细范围和回滚行为见[系统模块说明](modules/system/README.md#tcp--bbr-与-icmp)。

模块文档：[代理协议](modules/vps-proxy/README.md)、[随机 IPv6 SOCKS5](modules/random-ipv6-socks/README.md)、[Realm](modules/realm/README.md)、[SSH 快捷管理](modules/ssh/README.md)、[系统与网络模块](modules/system/README.md)。

系统与网络模块需要 Linux、Bash 4+ 和 root。随机 IPv6 SOCKS5 需要 Docker Engine、Compose v2 和全局 IPv6 前缀。Realm 使用独立的官方稳定版安装器，支持多种 Linux 架构和 systemd。各模块的发行版和架构支持并不完全相同。

## 现有服务迁移

- 代理协议脚本和 Realm 沿用原来的系统服务名、配置路径，进入工具箱不会重新安装。
- 已部署的随机 IPv6 容器应继续从原工作目录管理。迁移时先备份，将旧目录中的 `.env`、`data/` 复制到 `modules/random-ipv6-socks/`，停用旧 Compose 项目后再启动新目录，避免同名容器及端口冲突。
- 随机 IPv6 默认使用新用户名下的公开镜像 `ghcr.io/hishirun/random-ipv6-socks`，保证已有部署可拉取。`LOCAL_BUILD=true` 可从合并后的源码构建。
- 本仓库保留独立的多架构镜像发布工作流。发布并确认新的 `ghcr.io/hishirun/opsbox` 包可公开拉取后，可在 `.env` 设置 `SOCKS_IMAGE=ghcr.io/hishirun/opsbox` 和对应 `IMAGE_TAG`。
- `opsbox ssh` 中修改密码通过系统 `passwd` 交互输入，不回显密码。修改 SSH 配置会保留备份、执行 `sshd -t` 校验，重载失败时回滚；不自动开启 root 密码登录、不修改防火墙或云安全组。

- DMITBox 配置路径和受管标记保留；不会在启动时清理防火墙或自动迁移网站。旧网站迁移位于 `opsbox recovery`，需要显式确认。
- 宿主机 NAT66 与独立随机 IPv6 SOCKS5 分开管理，并检查相互冲突；旧 VPS-Proxy TCP 参数也须恢复后再启用统一调优。

当前维护入口为 `hishirun/opsbox`。用户名变更前的仓库名及导入提交保留在 [SOURCES.md](SOURCES.md) 中，安装与更新请使用本文的新地址。

## 开发检查

```bash
find . -name '*.sh' -not -path './.git/*' -print0 | xargs -0 -n1 bash -n
python3 -m unittest discover -s tests -v
python3 -m unittest discover -s modules/random-ipv6-socks/tests -v
```

完整 CI 还执行 ShellCheck、Compose 配置校验和 Docker 镜像构建。测试在临时目录中使用模拟服务命令，不修改宿主机 SSH、密码或代理服务。
