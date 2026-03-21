# Port Registry（端口登记表）

> 目的：避免端口冲突、便于排障、便于新成员快速启动。

## 使用规则

- 新增服务前，必须先登记端口。
- 每条记录要有 Owner 与环境范围（dev/staging/prod）。
- 变更端口时，不覆盖旧记录，新增一条并标记旧记录 `deprecated`。

## 当前登记

| 服务 | 端口 | 协议 | 环境 | 来源 | Owner | 备注 |
|---|---:|---|---|---|---|---|
| xiaozhi-core-ws | 8000 | TCP/WS | dev/full | docker-compose(.yml/.all.yml) | core | 设备主通道 |
| xiaozhi-core-http | 8003 | TCP/HTTP | dev/full | docker-compose(.yml/.all.yml) | core | 视觉/OTA相关接口 |
| manager-api/web | 8002 | TCP/HTTP | full | docker-compose_all.yml | platform | 管理台与管理接口 |
| mysql | 3306 | TCP | full | docker-compose_all.yml | platform | 数据库 |
| redis | 6379 | TCP | full | docker-compose_all.yml | platform | 缓存 |
| gpt-sovits-api | 9880 | TCP/HTTP | dev | local runtime | tts | 外置TTS推理服务 |
| ollama-api | 11434 | TCP/HTTP | dev | local runtime | llm | 本地LLM OpenAI兼容接口 |

## 保留区间（建议）

- 8000-8099：xiaozhi 平台核心服务
- 8100-8199：管理面与配套服务
- 9800-9899：语音引擎（TTS/ASR）
- 11434：Ollama 保留
- 30000+：临时调试端口

## 变更记录模板

| 日期 | 服务 | 旧端口 | 新端口 | 变更人 | 原因 |
|---|---|---:|---:|---|---|
| YYYY-MM-DD | service-name | 0000 | 0000 | name | reason |
