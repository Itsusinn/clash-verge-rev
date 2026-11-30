# Verge 中 ClashRS 与 Mihomo 的行为差异

## 修改日志级别和统一延迟

在设置页保存 `log-level` 或 `unified-delay` 时，Verge 会生成、校验并重载完整配置。此前，Verge 直接启动 ClashRS（Sidecar）时，会把仅涉及这两个字段的改动改发为 `PATCH /configs`，以保留原有监听器和连接统计。这条专用路径已撤回。Service 模式原本就走完整配置流程。

| 完整重载后的表现 | ClashRS | Mihomo |
| --- | --- | --- |
| 日志级别、统一延迟 | 新设置在当前核心进程生效 | 新设置在当前核心进程生效 |
| 已建立的代理连接 | 重建监听器和连接统计。旧 TCP 连接可以继续传输，但会从「连接」页消失 | 测试中的 TCP 连接继续传输，并在「连接」页保留原 ID |

在 Windows 上用 ClashRS 0.10.12 和 Mihomo v1.19.34 验证了上述表现。每次重载前先通过 HTTP CONNECT 建立 TCP 回显连接，重载后分别检查旧连接、新连接和 `GET /connections`。测试期间关闭了 TUN。

## 保存外部控制器的 CORS 设置

在 Verge 的外部控制器设置中保存 `external-controller-cors` 时，两个核心都走上游流程。Verge 先应用配置，成功后重启当前核心，再刷新设置。此前对 ClashRS 省略重启的处理已撤回，保存时已有代理连接会随核心重启而断开。

直接通过控制器热重载完整配置时，两个核心的原生行为仍有区别。ClashRS 0.10.12 会在原进程中重建控制器并采用新的允许来源。Mihomo v1.19.34 在热重载后仍使用原来的允许来源，重启核心后新设置才生效。

## 隧道的指定代理

此前 Verge 为 ClashRS 生成运行配置时会跳过隧道出口清理。这项例外已撤回。现在两个核心采用同一套规则。对于对象写法的 `tunnels[].proxy`，Verge 保留顶层 `proxies` 中的节点名、`proxy-groups` 中的组名，以及 `DIRECT`、`REJECT`。其他名称会从运行配置中移除，保存的原始配置仍保留该字段。

例如，`Node-A` 只存在于代理提供者中时，对象条目的 `proxy: Node-A` 会被移除，即使该节点在线。此时流量由当前路由模式决定。在规则模式下，如果命中 `MATCH,DIRECT`，该隧道会直连目标。若指定的是顶层已定义的代理组，组名会保留，包括使用代理提供者的组。

逗号分隔的字符串隧道条目会原样传给核心。显式指定仅存在于代理提供者中的节点时，ClashRS 可以按名称找到它。如果找不到，该隧道转发失败。Mihomo v1.19.34 在加载配置时会拒绝这个名称。

## TUN 与缓存

- 托盘 TUN 开关和启动时的可用性检查已恢复使用 Verge 上游的公共逻辑。Windows 普通用户通过可用的 Service 开启 TUN。ClashRS 接受 Verge 的 `mips`、`system`、`gvisor`、`mixed` 四种栈名，实际均使用原生 Rust 栈 smoltcp，并在启动 TUN 时记录所用的栈。
- Mihomo 使用 `cache.db`。Verge 以兼容模式启动 ClashRS 时，ClashRS 使用独立的 `clash-rs-cache.db`，两个核心各自保存缓存。
