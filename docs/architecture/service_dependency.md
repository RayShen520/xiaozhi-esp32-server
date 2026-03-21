# Service Dependency（服务依赖与排障顺序）

> 目标：把“谁依赖谁、挂了先看哪层”固定下来，减少联调时的无效排查。

---

## 1. 总体依赖关系

```mermaid
flowchart LR
  Device[ESP32 Device]
  Core[xiaozhi-core\nmain/xiaozhi-server]
  Manager[manager-api/web\nmain/manager-api + manager-web]
  DB[(MySQL)]
  Redis[(Redis)]
  TTS[GPT-SoVITS API\n:9880]
  LLM[Ollama API\n:11434]
  MCP[MCP Servers\nweather/iot/custom]

  Device -->|WS 8000| Core
  Device -->|HTTP 8003| Core

  Core -->|config pull / secret| Manager
  Manager --> DB
  Manager --> Redis

  Core --> TTS
  Core --> LLM
  Core --> MCP

  Core -. cache/session .-> Redis
```

---

## 2. 分层职责与“最小可用链路”

### Layer A：基础设施层
- MySQL、Redis、网络端口、容器运行状态。
- 这是所有上层服务的前提。

### Layer B：控制管理层
- manager-api / manager-web 提供配置、音色、模型等数据面。
- Core 依赖它获取 Agent 与模型配置。

### Layer C：核心编排层
- xiaozhi-core 接收设备请求，调度 LLM/TTS/MCP 并回传结果。
- 对外表现最明显，但通常不是最底层根因。

### Layer D：外置能力层
- GPT-SoVITS（TTS）、Ollama（LLM）、MCP（工具能力）。
- 常见问题是端口不通、超时、模型加载失败、工具参数不匹配。

---

## 3. 推荐排障顺序（固定 SOP）

### Step 1：先看基础层
1. 检查端口占用与监听：8000/8002/8003/3306/6379/9880/11434。
2. 检查容器/进程状态：是否 Running、是否重启循环。
3. 看网络连通：同机回环、容器内服务名解析。

### Step 2：再看配置层
1. manager-api 是否可访问。
2. Agent 配置是否下发到 core（模型、provider、voice id）。
3. 密钥/secret 是否一致。

### Step 3：再看核心层
1. core 是否收到设备请求（listen/message/tool call）。
2. core 是否发起了下游调用（TTS/LLM/MCP）。
3. 是否有超时或重试耗尽日志。

### Step 4：最后看外置层
1. GPT-SoVITS：接口健康、ref_audio 路径有效、推理耗时。
2. Ollama：模型是否已拉取、响应是否超时。
3. MCP：工具是否注册、参数 schema 是否匹配。

---

## 4. 常见故障到根因映射

| 现象 | 高概率根因 | 第一检查点 |
|---|---|---|
| 设备连不上 | Core端口/协议配置错误 | core 8000监听 + WS地址 |
| 管理台能开但对话失败 | core->llm/tts 下游不可用 | core 到 11434/9880 |
| 声音克隆成功但音色不生效 | 配置下发引用旧音频/旧voice_id | manager配置下发日志 |
| 说“调音量”没反应 | 工具未注册或设备未上报能力 | tool list / mcp tools |
| API可访问但响应很慢 | 下游推理阻塞/重试过多 | core调用链trace耗时 |

---

## 5. 启动顺序建议（开发环境）

1. MySQL + Redis
2. manager-api/web
3. xiaozhi-core
4. Ollama + GPT-SoVITS
5. MCP servers
6. 设备接入与联调

> 原则：先“数据面”，再“编排层”，最后“能力层”。

---

## 6. 变更约束（避免回归）

- 任何端口变更，必须先更新 [docs/architecture/port_registry.md](docs/architecture/port_registry.md)。
- 任何服务新增依赖，必须更新本文档依赖图。
- 任何 provider 切换，必须保留回退开关（配置项，不改代码）。

---

## 7. 与现有文件关联

- 重构总方案： [docs/architecture_reorg_plan.md](docs/architecture_reorg_plan.md)
- 端口登记表： [docs/architecture/port_registry.md](docs/architecture/port_registry.md)
- 开发编排： [infra/compose/compose.dev.yml](infra/compose/compose.dev.yml)
- 开发环境变量模板： [infra/env/.env.dev.example](infra/env/.env.dev.example)
