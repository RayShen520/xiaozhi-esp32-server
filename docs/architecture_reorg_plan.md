# xiaozhi 项目整理与分层规划（面向当前仓库）

本文档用于把当前工程整理为“核心编排 + 外置引擎 + 能力插件”的清晰结构，降低后续维护成本。

---

## 1. 当前定位（你的判断是正确的）

- `main/xiaozhi-server`：**核心主体**（会话、协议、意图、工具路由、设备控制、MCP接入点）
- `main/manager-api`：**管理与配置中台**（用户、Agent、音色、模型配置、管理接口）
- `GPT-SoVITS-v2pro-20250604-nvidia50`：**外置语音合成引擎**（独立进程/容器，API方式接入）
- `Ollama`：**外置大模型引擎**（独立进程/容器，OpenAI兼容API接入）
- `MCP`：**能力插件层**（天气、IoT、第三方服务，按工具协议挂载）

---

## 2. 目标架构（建议）

采用“四层结构”：

1) Core Layer（核心编排层）
- 负责协议接入（WS/MQTT/UDP）、会话状态、意图识别、工具调度、响应编排。
- 只依赖“抽象能力接口”，不强耦合某个具体引擎。

2) Control Layer（控制管理层）
- 负责管理台、配置、权限、音色资产、运营数据。
- 通过配置驱动 Core 使用哪个 LLM/TTS/ASR Provider。

3) Engine Layer（引擎层）
- GPT-SoVITS、Ollama、ASR 等独立运行。
- 统一通过 HTTP API 暴露能力，便于替换与扩缩容。

4) Extension Layer（扩展能力层）
- MCP servers / 工具插件。
- 与 Core 通过标准协议通信，能力可插拔。

---

## 3. 推荐目录重构（从“逻辑整理”开始，不必一次性大搬家）

> 先做“逻辑分层 + 文档索引”，再做物理迁移，风险最低。

推荐目标目录（可逐步演进）：

```text
xiaozhi-platform/
  services/
    core-server/                 # 当前 main/xiaozhi-server
    manager-api/                 # 当前 main/manager-api
    manager-web/                 # 当前 main/manager-web
    manager-mobile/              # 当前 main/manager-mobile

  engines/
    gpt-sovits/                  # 当前外部 GPT-SoVITS 目录（可作为子模块或外部依赖）
    ollama/                      # 运行说明与模型管理脚本（非必须存源码）

  extensions/
    mcp-servers/
      weather/
      iot/
      custom/

  infra/
    compose/
      compose.core.yml
      compose.full.yml
      compose.dev.yml
    nginx/
    env/
      .env.example
      .env.dev.example

  ops/
    scripts/
    backup/
    healthcheck/

  docs/
    architecture/
    runbook/
    troubleshooting/
```

---

## 4. 服务边界与端口建议（基于当前实际）

已存在端口（来自当前 compose/运行习惯）：

- `8000`：core websocket（设备主通道）
- `8003`：core http（视觉/OTA相关）
- `8002`：manager-api/管理台入口
- `3306`：MySQL
- `6379`：Redis
- `9880`：GPT-SoVITS API（你当前使用）
- `11434`：Ollama API（默认）

建议新增“固定端口登记表”文件：
- `docs/architecture/port_registry.md`
- 要求每次新增服务先登记，再落地。

---

## 5. 配置治理（避免“改一处炸全局”）

统一原则：

- Core 只认 Provider 名称和 URL，不认具体实现细节。
- 所有外置引擎地址都走环境变量，不写死到代码。
- 按环境分文件：`dev / staging / prod`。

关键环境变量建议：

- `LLM_PROVIDER=ollama`
- `LLM_BASE_URL=http://ollama:11434`
- `TTS_PROVIDER=gpt_sovits_v2`
- `TTS_BASE_URL=http://gpt-sovits:9880`
- `MCP_ENABLED=true`
- `MCP_ENDPOINTS=...`
- `DB_URL=...`
- `REDIS_HOST=...`

---

## 6. 编排建议（Compose 分层）

建议拆成 3 套 compose：

1) `compose.core.yml`
- core-server + mysql + redis
- 适合最小化验证

2) `compose.full.yml`
- core-server + manager-api + manager-web + mysql + redis
- 对应当前“全模块”体验

3) `compose.dev.yml`
- 在 full 基础上增加 gpt-sovits / ollama / mcp-dev
- 适合联调与开发

这样你可以按场景启动：
- 只测核心：`core`
- 产品演示：`full`
- 算法联调：`dev`

---

## 7. 迁移顺序（务实可落地）

### Phase A（当天可完成）
- 补齐架构文档：服务清单、端口表、依赖图。
- 固化 `.env.example` 和配置变量命名。
- 把“引擎依赖”从文档层先独立出来（不改代码路径）。

### Phase B（1~2天）
- 拆分 compose（core/full/dev）。
- 增加 healthcheck 与启动顺序约束。
- 统一日志目录与命名（按服务分目录）。

### Phase C（2~5天）
- 把外置引擎接入改成完全配置驱动（含超时、重试、熔断）。
- MCP 能力清单化（每个工具有 owner、配置、测试样例）。

### Phase D（按需）
- 再考虑物理目录迁移到 `services/engines/extensions/infra`。
- 最后做 CI/CD 分流水线构建。

---

## 8. 你现在最值得先做的 5 件事

1. 先建立 `port_registry.md` 和 `service_dependency.md`。
2. 固化外置模块地址到 `.env`，从代码里移除硬编码地址。
3. 拆出 `compose.dev.yml`（含 GPT-SoVITS + Ollama + MCP）。
4. 给 core 增加“调用链 trace id”（core -> tts/llm/mcp）。
5. 建一个“联调回归脚本”验证四条链路：
   - 设备对话
   - TTS合成
   - MCP工具调用
   - Ollama回答

---

## 9. 判断整理是否成功的标准

- 新人在 30 分钟内能启动 `core`。
- 新人 60 分钟内能跑通 `full + gpt-sovits + ollama`。
- 任意服务异常时，日志能在 5 分钟内定位到“哪一层出问题”。
- 更换 TTS/LLM 提供方只改配置，不改核心代码。

---

## 10. 与你当前仓库的对应关系（落地映射）

- 核心：`main/xiaozhi-server`
- 管理：`main/manager-api`、`main/manager-web`、`main/manager-mobile`
- 当前编排参考：
  - `main/xiaozhi-server/docker-compose.yml`
  - `main/xiaozhi-server/docker-compose_all.yml`
- 外置引擎：`GPT-SoVITS-v2pro-20250604-nvidia50`（建议保持独立，按 API 集成）

---

如果你愿意，下一步可以直接落地两份文件：
1) `docs/architecture/port_registry.md`
2) `infra/compose/compose.dev.yml`（含 core + manager + mysql + redis + gpt-sovits + ollama 预留）
