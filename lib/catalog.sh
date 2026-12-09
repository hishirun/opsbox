#!/usr/bin/env bash
# Single source of truth for OpsBox groups, menus, commands, and search index.
# No user input is evaluated as shell code.

# key|label|summary
opsbox_groups() {
    cat <<'GROUPS'
maintenance|系统与维护|概览 · 端口 · 进程 · Swap · 清理 · 更新
connections|代理与转发|Snell · Reality · Hysteria2 · SS2022 · SOCKS5 · Realm
network-tools|网络与调优|体检 · TCP/BBR · DNS · MTU · IPv6/NAT66
protection|SSH 与安全|SSH 管理 · 防火墙 · Fail2Ban
web|建站与反代|静态导航站 · HTTPS 反向代理
diagnostics|诊断与云主机|性能测速 · 回程解锁 · cloud-init · QGA
recovery|备份与高危|配置快照 · 还原迁移 · DD 重装 [高风险]
GROUPS
}

# id|label|fixed command|search terms|kind (menu, view, action, danger)|group|desc
# group may be empty for alias/hidden commands that are searchable but not listed in a group menu.
opsbox_catalog() {
    cat <<'CATALOG'
overview|系统概览|overview|系统 资源 CPU 内存 磁盘 负载 主机 状态|view|maintenance|CPU / 内存 / 磁盘 / 网络
ports|监听端口|ports|端口 监听 TCP UDP 进程 PID|view|maintenance|查看 TCP / UDP 监听与进程
port-check|按端口诊断|port-check|占用 连接 查看|view||查询指定端口占用与连接
cpu|CPU 进程排行|cpu|进程 性能 排序|view|maintenance|按 CPU 占用排序
memory|内存进程排行|memory|进程 占用 排序|view|maintenance|按内存占用排序
services|服务健康|services|systemd 失败 时间 同步 重启|view||查看异常 systemd 服务
system|系统、进程与端口|system|进程 端口 服务 管理|menu|maintenance|综合资源与服务健康菜单
swap|Swap 管理|swap|内存 交换 swappiness|menu|maintenance|创建、调整、删除与 swappiness
cleanup|磁盘与日志清理|cleanup|磁盘 journal 缓存|menu|maintenance|先预览再清理
updates|更新与时间同步|updates|软件 包 NTP chrony 健康|menu|maintenance|软件更新、服务健康与 NTP
timezone|设置中国时区|timezone|时间 Asia Shanghai|action|maintenance|将系统时区设为 Asia/Shanghai
snell|Snell|proxy snell|代理 Surge v5 v6|menu|connections|Surge · v5 / v6
reality|VLESS Reality|proxy reality|代理 Xray Vision|menu|connections|Xray · Vision
hysteria2|Hysteria2|proxy hysteria2|代理 UDP QUIC|menu|connections|QUIC / UDP
ss-2022|Shadowsocks 2022|proxy ss-2022|代理 SS shadowsocks|menu|connections|SS-rust
anytls|AnyTLS|proxy anytls|代理 sing-box TLS|menu|connections|sing-box · 通用 TLS
anytls-reality|AnyTLS + Reality|proxy anytls-reality|代理 sing-box|menu|connections|sing-box 专属
tuic|TUIC v5|proxy tuic|代理 UDP QUIC|menu|connections|Itsusinn/tuic · UDP
trojan|Trojan|proxy trojan|代理 TLS|menu|connections|trojan-go · TLS
shadow-tls|Shadow-TLS v3|proxy shadow-tls|代理 Snell SS 加壳|menu|connections|为已装 SS / Snell 加壳
socks-http|SOCKS5 / HTTP 代理|proxy socks-http|代理 mixed HTTPS|menu|connections|Mixed 内网 · HTTPS 公网
ipv6|随机 IPv6 SOCKS5|ipv6|Docker 代理 出口 地址池|menu|connections|独立 Docker 代理，带账号密码
realm|Realm 转发|realm|端口转发 TCP UDP 中转|menu|connections|TCP / UDP 端口转发
proxy|代理协议合集|proxy|节点 Snell Reality Hysteria2 AnyTLS SS2022|menu||独立代理协议脚本入口
ipv6-status|IPv6 SOCKS5 状态|ipv6 status|Docker 容器 健康|view||查看随机 IPv6 容器状态
ipv6-logs|IPv6 SOCKS5 日志|ipv6 logs|Docker 日志|view||实时跟踪随机 IPv6 容器日志
ipv6-setup|配置 IPv6 SOCKS5|ipv6 setup|Docker 账号 密码 端口|action||编辑随机 IPv6 容器配置
check|网络体检|check|网络 连通 IPv4 IPv6 DNS 检查|view|network-tools|一键检查连通性与 DNS
network|网络诊断与修复|network|优先级 IPv4 IPv6 连通 路由|menu|network-tools|连通性、路由与 IPv4/IPv6 优先级
tcp|TCP / BBR 调优|tcp|网络 优化 tcpfit 缓冲 窗口 固定 BDP ICMP Ping|menu|network-tools|固定预设、BDP 窗口、动态调优与 ICMP
dns|DNS 设置|dns|解析 Cloudflare Google Quad9|menu|network-tools|切换解析服务器与恢复
mtu|MTU 管理|mtu|网络 探测 包大小|menu|network-tools|探测、临时设置与持久化
ipv6-system|宿主机 IPv6|ipv6-system|开关 路由 SLAAC 修复 系统网络|menu|network-tools|系统级 IPv6 开关、修复与状态
nat66|IPv6 地址池与 NAT66|nat66|系统 随机出口 /64 /128|menu|network-tools|系统级随机出口（影响本机连接）
ssh-center|SSH 管理|ssh-center|密码 端口 root 密钥 公钥 加固 审计 登录|menu|protection|密码、端口、密钥、用户与安全审计
ssh|SSH 快捷管理|ssh|密码 端口 root 登录|menu||修改密码、端口及全局登录设置
ssh-advanced|SSH 密钥与安全审计|ssh-advanced|用户 公钥 加固 登录 记录|menu||用户、公钥、登录记录及加固
firewall|防火墙|firewall|UFW firewalld 端口 放行 封禁|menu|protection|UFW / firewalld 端口与来源规则
fail2ban|Fail2Ban|fail2ban|SSH 防爆破 白名单 解封|menu|protection|SSH 防爆破、白名单与解封
site|静态导航站|site|网站 Nginx HTTPS 证书 续期|menu|web|Nginx、TLS 证书与本机回源锁定
reverse-proxy|HTTPS 反向代理|reverse-proxy|网站 Nginx 证书 WebSocket|menu|web|本机服务或远程站点，支持 WebSocket
test|性能与网络测试|test|测速 跑分 Geekbench 回程 解锁|menu|diagnostics|CPU、回程、TCP 质量与流媒体解锁
cloud|换 IP 与云初始化|cloud|cloud-init QGA DMIT PVE|menu|diagnostics|cloud-init、QGA 与网络回滚保护
snapshot|保存配置快照|snapshot|备份 网络 SSH 防火墙|action|recovery|保存当前网络、SSH 与防火墙快照
recovery-tools|备份还原与旧站迁移|recovery-tools|快照 回滚 迁移 恢复|menu|recovery|还原备份、回滚 TCP 与旧站迁移
dd|DD 重装系统 [高风险]|dd|高风险 清空 磁盘 重装|danger|recovery|清空系统盘 · 需输入 DD 确认
update|更新 OpsBox|update|升级 版本 拉取 自更新|action||更新本地 OpsBox 工具箱代码
CATALOG
}
