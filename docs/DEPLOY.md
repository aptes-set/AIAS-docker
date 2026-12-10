# DEPLOY.md — 生产部署的补充说明

本文件只覆盖**部署时必须额外配好的网络前置条件**，其余（环境、证书、备份、账号流程）
见同目录的 [`DEPLOYMENT.md`](DEPLOYMENT.md)。

当前只有一节：**OOB DNS 回连**（N-15）。

---

## 1. OOB DNS 回连（N-15）

### 1.1 为什么需要前置配置

AI 中台的 OOB（out-of-band，带外回连）能力用来验证**盲打类漏洞**：SSRF、盲注、
命令注入、Log4j、XXE 等。它的证据链是"目标侧真的发起了回调"，而不是请求响应里
有没有回显。回调有两条路：

| 协议 | 入口 | 默认端口 | 说明 |
|---|---|---|---|
| HTTP | `http(s)://<OOB_PUBLIC_URL>/oob/http/<token>` | 443 / 80（经 frontend 反代） | 由现有 nginx 反代转发到 `ai-platform:8100`，无需额外配置 |
| DNS | `<token>.<OOB_DOMAIN>` | **UDP 5353**（`OOB_DNS_PORT`） | **需要本节的前置配置**，否则外网解析不到 |

关键约束：`ai-platform` 容器以**非 root** 用户运行，绑不了特权端口 53，所以监听器
固定在 **UDP 5353**。容器也不能自己把端口"暴露"到公网，因此生产环境必须二选一：

- **方案 A（推荐）**：前置 DNAT，把公网/内网到达宿主机的 **53/UDP** 转发到
  `ai-platform` 的 **5353/UDP**；
- **方案 B**：把 `<token>.oob.<domain>` 这段子域**直接解析到 5353**（用支持非标准端口
  的权威 DNS，或让内网 resolver 指向宿主 5353）。

> 端口、域名都以容器环境变量为准：`OOB_DNS_PORT`（默认 `5353`）、`OOB_DOMAIN`
> （默认 `oob.local`）。生产请把 `OOB_DOMAIN` 设成 `oob.<你的域名>`，并把
> `OOB_PUBLIC_URL` / `OOB_BASE_URL` 设成外网可达的 HTTPS 地址。
> 这三项都在 `docker-compose.yml` 的 `ai-platform.environment` 里由 `.env` 注入。

### 1.2 先把 5353 发布出来（compose）

`docker-compose.yml` 里的 `ai-platform` 默认**不发布**任何端口（只在内网
`sentinel-net` 里被引擎/工具访问）。要让宿主机上的前置 DNAT 有目标，先加一条映射
（UDP，绑回环或指定网卡都可以）：

```yaml
  ai-platform:
    # ...
    ports:
      # N-15：OOB DNS 回连（容器内非 root，监听 5353；宿主 53 由前置 DNAT 转进来）
      - "127.0.0.1:5353:5353/udp"
```

然后 `docker compose up -d ai-platform` 让端口映射生效。

### 1.3 方案 A：前置 DNAT 53/UDP → 5353/UDP

**Linux（iptables，宿主即入口）**

```bash
# 把到达宿主 53/UDP 的报文转到本机 5353/UDP
sudo iptables -t nat -A PREROUTING -p udp --dport 53 \
     -j REDIRECT --to-ports 5353
# 持久化（按发行版选一个）
sudo iptables-save | sudo tee /etc/iptables/rules.v4      # Debian/Ubuntu (iptables-persistent)
# sudo service iptables save                              # RHEL/CentOS
```

**Linux（nftables）**

```bash
sudo nft add rule ip nat prerouting udp dport 53 redirect to :5353
```

**云主机 / 有独立网关时**：在安全组或负载均衡上做 UDP 53 → 宿主 5353 的端口转发
（NAT 规则），宿主只需要放开 `5353/udp` 入站。

> 若 53/UDP 已被宿主上的 dnsmasq/systemd-resolved 占用，先停掉它或改成只监听
> 回环（`DNSStubListener=no`），再让 DNAT 独占 53。

### 1.4 方案 B：把 `<token>.oob.<domain>` 解析到 5353

在权威 DNS 里给 OOB 子域建一条记录，指向跑着 `ai-platform` 的那台机器：

```dns
; 例：OOB_DOMAIN=oob.example.com
oob.example.com.        300 IN NS   ns1.example.com.
; 让 ns1.example.com 上运行的 resolver 把查询转到宿主 5353/UDP
```

要点：**权威服务器必须把 UDP 查询送到 5353**（不是 53）。用 dnsdist / CoreDNS 的
`forward . 10.0.0.5:5353` 之类的转发规则即可：

```coredns
# CoreDNS Corefile 片段：OOB 子域转发到 AIAS 宿主的 5353/UDP
oob.example.com:53 {
    forward . 10.0.0.5:5353
    cache 0
}
```

没有条件改权威 DNS 时，用方案 A 的 DNAT 最省事。

### 1.5 自检（可复制）

在**能到达入口**的机器上执行（Linux/macOS 用 `dig`；Windows 见下一节等价写法）：

```bash
dig @<host> -p 5353 test.oob.example
```

`<host>` 填 `ai-platform` 的入口地址（方案 A 下就是宿主机 IP；方案 B 下是 DNS 转发器
地址）。期望输出里同时出现：

- `SERVER: <host>#5353` —— 说明 5353/UDP 通了、应答来自 OOB 监听器；
- `status: NXDOMAIN` —— `test` 不是 32 位十六进制 token，监听器按约定回 NXDOMAIN
  （**这恰恰是"端口通了"的证据**；超时/`connection refused` 才说明前置没配好）。

想看"真命中"的样子，先用平台接口拿到一个 token（内部接口
`POST /api/internal/v1/oob/tokens`，带 `X-Internal-Token`；任务运行时也会生成
OOB 模板），再查 `<token>.oob.example`：

```bash
dig @<host> -p 5353 <token>.oob.example +short
# 命中 -> 127.0.0.1（默认 answer IP），同时平台侧 /oob 事件里出现 protocol=dns 的回调
```

**Windows（无 dig 时）**：`Resolve-DnsName` 的等价写法（保留上面的 `dig` 作为标准命令）：

```powershell
Resolve-DnsName -Name test.oob.example -Type A -Server <host> -Port 5353 -DnsOnly -QuickTimeout -ErrorAction SilentlyContinue
```

- 有响应但名字不存在 → 报 `DNS name does not exist`（对应 NXDOMAIN，端口是通的）；
- 完全无输出/`The DNS server is not responding` → 5353/UDP 没通，回查 1.2/1.3。

命中 token 时：

```powershell
Resolve-DnsName -Name <token>.oob.example -Type A -Server <host> -Port 5353 -DnsOnly -QuickTimeout
# 期望 IPAddress : 127.0.0.1
```

> 容器内也可以直接验证监听器本身（不经过前置）：
> `docker exec aias-ai python -c "import socket;print(socket.gethostbyname('localhost'))"`
> 只能证明容器活着；**端口连通性必须从容器外测**，即上面的 `dig` / `Resolve-DnsName`。

### 1.6 常见故障

| 现象 | 原因 | 处理 |
|---|---|---|
| `dig` 超时、无任何应答 | 53/UDP 没 DNAT，或宿主防火墙挡了 5353/UDP | 按 1.3 加规则；`sudo ss -lunp \| grep 5353` 确认监听 |
| `connection refused` | 5353 没有进程监听 | `docker compose ps ai-platform`；`docker logs aias-ai \| grep -i dns` 看监听器是否启动 |
| 应答 `SERVFAIL` | 上游 DNS 抢答/转发环 | 转发器要指向宿主 5353，不要指回自己 |
| 命中 token 却没有回调记录 | `OOB_DOMAIN` 与实际查询域名不一致（默认 `oob.local`） | `.env` 设 `OOB_DOMAIN=oob.<domain>` 后重建 ai-platform |
| 平台里 token 一直"未回连" | 目标侧出网 53/UDP 被拦 | 这是目标环境限制，换 HTTP 回连通道或改用可出网的目标 |
