# AI Center

企业级 AI 服务平台，采用微服务架构，为图像处理、视频生成、语音合成、3D 建模等多模态 AI 场景提供统一的管理、调度与执行能力。

**维护者**: Max

---

## 目录

- [功能特性](#功能特性)
- [具体功能与 API](#具体功能与-api)（简历可参考）
- [技术架构](#技术架构)
- [项目结构](#项目结构)
- [环境要求](#环境要求)
- [快速开始](#快速开始)
- [服务与端口](#服务与端口)
- [配置说明](#配置说明)
- [开发指南](#开发指南)
- [文档与参考](#文档与参考)

---

## 功能特性

- **多模态 AI 服务**：图像、视频、语音、3D 等任务的统一接入与调度
- **GPU 资源管理**：基于 Rust 的 Docker 桥接，实现 GPU/VRAM 的智能分配与回收
- **任务编排**：通过 RabbitMQ 进行任务队列与消息分发，支持延迟与优先级
- **容器化部署**：AI 服务以 Docker 容器运行，支持 GPU 隔离与资源限制
- **实时状态**：Web 端通过 SSE 获取任务状态与进度
- **工作流配置**：基于 `sharedata/workflow` 的 JSON 工作流定义与执行

---

## 具体功能与 API

本节列出系统提供的**具体能力与 API 清单**，便于在简历中写清「做了什么」：实现了哪些接口、接入了哪些 AI 能力。

### Web Server API（HTTPS 6200）

| 模块 | 方法 | 路径 | 说明 |
|------|------|------|------|
| **健康** | GET | `/api/healthcheck` | 服务存活探测 |
| **认证** | GET | `/api/user/auth` | HTTP Digest / 获取 JWT |
| **认证** | POST | `/api/user/auth` | 用户名密码登录，返回 JWT |
| **认证** | GET | `/api/user/me` | 当前用户信息（需 Bearer） |
| **实时推送** | GET | `/api/stream` | SSE 任务消息流（进度/日志/完成），需认证 |
| **文件（Filepond）** | POST | `/file` | 上传文件（multipart） |
| **文件** | GET | `/file` | 按 hash 加载或按 tmp 恢复 |
| **文件** | PATCH | `/file` | 文件元信息/处理 |
| **文件** | DELETE | `/file` | 撤销/删除上传（Body: id） |
| **媒体转换** | GET | `/api/converter/frame` | 从视频提取单帧图片（file, frame） |
| **媒体转换** | GET | `/api/converter/mov` | 转成 MOV 并下载（file） |
| **媒体转换** | GET | `/api/converter/probe` | 文件信息探针（file），返回元数据 |
| **ComfyUI 工作流** | GET | `/api/comfyui/list` | 工作流列表 |
| **ComfyUI 工作流** | GET | `/api/comfyui/info` | 工作流详情（id） |
| **ComfyUI 工作流** | POST | `/api/comfyui/simplify` | 工作流简化（wf, outnodes） |
| **FaceFusion** | POST | `/api/facefusion/face_detector_set` | 人脸检测配置 |
| **GPTSoVITS** | POST | `/api/gptsobits/available_avtars` | 可用音色/角色 |
| **GPTSoVITS** | POST | `/api/gptsobits/preview` | 语音预览（snd_id） |
| **任务-通用** | GET | `/api/endpoints/recent` | 当前用户最近任务列表 |

**任务类 API（按能力暴露，统一模式）**：对每个 AI 能力会生成三条接口（见下方「已接入 AI 能力与任务 API」），均挂在 `/api/endpoints/` 下：

- **POST** `/{topic}`：投递任务（Body 为对应 Input 模型），返回 `taskid`
- **GET** `/{topic}?taskid=xxx`：查询任务状态与结果（含子任务、output、measure）
- **DELETE** `/{topic}?taskid=xxx`：撤销任务（可选 `force`）

其中 `topic` 为单能力名（如 `sensevoice`）或分组子路径（如 `facefusion/infer`）。

### Task Server API（HTTP 6199）

面向「调用方客户端」的任务层 API（与 Web Server 的 endpoints 对应，由 Web Server 通过 Task API 客户端转发）：

| 方法 | 路径/说明 |
|------|-----------|
| GET | `/api/healthcheck` |
| GET | `/stream` | SSE 任务消息流（需客户端鉴权 Header），推送进度、日志、完成等 |
| POST | `/{prefix}` | 投递任务（如 ComfyUI、语音、视频等，prefix 由各 model 注册） |
| GET | `/{prefix}` | 查询任务结果（Header 带 taskid） |
| DELETE | `/{prefix}` | 撤销任务（taskid, cleanup） |

此外，Task Server 在开发环境挂载 Swagger/ReDoc：`/api/`、`/api/redoc`。

### 已接入 AI 能力与任务 API

以下能力均在 Web Server 以 **POST/GET/DELETE** 任务接口形式暴露（`/api/endpoints/...`），并在 Task Server 有对应 topic 与队列消费、容器调度。

| 分类 | 能力名称 | 说明 | 任务路径示例 |
|------|----------|------|-----------------------------|
| **图像** | KandiSuperres | 图像超分 | `kandisuperres` |
| **图像** | ClarityUpscaler | 清晰度增强/放大 | `clarityupscaler` |
| **图像** | BodyCapture | 人体捕捉/姿态等 | `bodycapture` |
| **视频** | RealViformer | 视频增强/修复 | `realviformer` |
| **视频** | VividVR | 视频相关 VR/3D | `vividvr` |
| **视频** | STAR | 视频生成/编辑 | `star` |
| **视频** | Trellis | 视频处理 | `trellis` |
| **视频** | StepVideo TI2V | 图生视频 | `stepvideo_ti2v` |
| **视频** | HunYuanVideo | 混元文生视频 | `hunyuanvideo/text_to_video` |
| **视频** | LivePortrait | 人像驱动（图/视频） | `liveportrait/process_image`、`process_video`、`process` |
| **视频** | FaceFusion | 换脸预览与推理 | `facefusion/preview`、`facefusion/infer` |
| **视频** | FilmLab | 风格/LUT 迁移（图/视频） | `filmlab/image_transfer`、`video_transfer`、`vervideo_transfer` 等 |
| **语音** | SenseVoice | 语音识别（ASR） | `sensevoice` |
| **语音** | OpenVoice | 语音克隆/转换 | `openvoice` |
| **语音** | FishSpeech | 语音合成 | `fishspeech` |
| **语音** | AudioX | 通用音频推理 | `audiox` |
| **语音** | ChatTTS | 多子能力（TTS、SSML、长文本切分等） | `chattts/refine_text`、`tts`、`ssml`、`split_long_text` 等 |
| **语音** | GPTSoVITS | 语音克隆/合成 | 由 Web 层 `available_avtars`/`preview` 等辅助，任务走对应 topic |
| **工作流** | ComfyUI | 通用 ComfyUI 工作流执行 | `comfyui`（及 list/info/simplify 在 Web） |

上述任务类接口均支持：**投递 → 轮询或 SSE 收进度 → 拉取结果/撤销**，并与 RabbitMQ、MongoDB、Docker Bridge 协同完成调度与 GPU 分配。

### 简历可写的「具体做了什么」要点

- 设计与实现 **Web Server 与 Task Server 双端 REST + SSE API**：认证（Digest/JWT）、文件上传（Filepond 兼容）、任务投递/查询/撤销、实时进度推送。
- 实现 **统一任务模型**：多能力共用的 POST/GET/DELETE 任务接口、子任务与 SDK 任务映射、状态机与错误码（并行限制、积分不足、任务未找到等）。
- **接入 20+ AI 能力**：覆盖图像超分/增强、人体捕捉、多类视频生成与编辑、换脸、语音识别/合成/克隆、ComfyUI 工作流等，并统一通过 Task Server 队列与 Docker Bridge 做 GPU 调度。
- 实现 **媒体与工作流辅助 API**：视频抽帧、转 MOV、文件探针；ComfyUI 工作流列表/详情/简化。
- **Rust Docker Bridge**：GPU 状态管理、容器生命周期、与 Task Server 协同的调度逻辑（见「技术架构」与完整文档）。

---

## 技术架构

### 整体架构

```
Client (Web UI) → Web Server (API Gateway) → Task Server
                        ↓                           ↓
                   RabbitMQ ←────────────────── Task Server (Node)
                        ↓
                   MongoDB
                       
Task Server (Node) → Docker Bridge → Docker Engine → AI 服务容器 (GPU)
```

### 技术栈

| 层级 | 技术 |
|------|------|
| **后端** | Python 3.13.2、FastAPI、Rust（Docker 桥接）、uv |
| **前端** | SvelteKit、TypeScript、Tailwind CSS、Vite、Bun |
| **数据** | MongoDB（Odmantic/Motor）、RabbitMQ（aio-pika） |
| **运行时** | Docker、NVIDIA Container Toolkit、CUDA |
| **AI/媒体** | PyTorch、ONNX Runtime、Gradio Client、MoviePy、Pillow |

### 核心组件

| 组件 | 路径 | 说明 |
|------|------|------|
| **Web Server** | `webserver/` | FastAPI 应用：Web UI 静态资源、API 网关、SSE、认证 |
| **Task Server** | `taskserver/` | 任务 API、节点管理、容器生命周期、RabbitMQ 消费 |
| **Docker Bridge** | `dockerbridge/` | Rust 服务：GPU 状态、容器创建/启停、资源调度 |
| **Web UI** | `webui/` | SvelteKit 前端，开发时独立端口，生产时由 Web Server 托管 |

---

## 项目结构

```
aicenter/
├── webserver/           # Web 服务（FastAPI，端口 6200）
├── taskserver/          # 任务服务（API 6199，Node 消费队列）
├── dockerbridge/        # Docker/GPU 桥接（Rust）
├── webui/               # 前端（SvelteKit，开发端口 3000）
├── sharedata/           # 共享配置与工作流（如 workflow/*.json）
├── builddepends/        # 构建依赖（如 RabbitMQ Dockerfile）
├── sslcert/             # HTTPS 证书
├── uploads/             # 用户上传文件
├── docker-compose.yml           # 生产编排
├── docker-compose.build.yml     # 镜像构建（base/dev/export）
├── docker-compose.dev.yml       # 开发编排（热重载、debugpy）
├── dev.sh               # 开发一键启动脚本
├── rabbitmq.conf        # RabbitMQ 配置
├── mongod.conf          # MongoDB 配置（开发用）
└── .env                 # 环境变量（需自行配置）
```

---

## 环境要求

### 硬件建议

- **GPU**：NVIDIA（推荐 RTX 3090/4090），支持 CUDA
- **内存**：32GB+
- **存储**：1TB+

### 软件要求

- **系统**：Linux（如 Ubuntu 22.04）
- **Docker**：20.10+
- **NVIDIA Driver**：470+
- **CUDA**：12.4+（与 PyTorch/ONNX 版本匹配）
- **Python**：3.13.2（由 uv 管理）
- **Rust**：1.70+（仅构建 dockerbridge）
- **Bun**：用于 webui 开发

---

## 快速开始

### 前置条件

1. 安装 Docker、Docker Compose、NVIDIA Container Toolkit
2. 克隆仓库并进入项目根目录
3. 配置 `.env`（可参考文档中的配置项，无 `.env.example` 时从现有文档复制关键项）

### 开发环境

```bash
# 构建 base + dev 镜像并启动开发栈，最后启动前端 dev server
./dev.sh
```

脚本会依次执行：

1. `docker compose -f docker-compose.build.yml --profile base build`
2. `docker compose -f docker-compose.build.yml --profile dev build`
3. `docker compose -f docker-compose.dev.yml up -d`
4. 在 `webui/` 下执行 `bun run dev --host 0.0.0.0 --port 3000`

开发时：

- **后端**：API 与 Task Server 使用 debugpy，支持热重载
- **前端**：单独在 3000 端口，可代理到 6200 的 API
- **网络**：开发环境需存在外部网络 `ai_node`（`docker network create ai_node`）

### 生产环境

```bash
# 构建生产镜像（使用 export profile）
sudo docker compose -f docker-compose.build.yml --profile export build

# 启动服务
sudo docker compose up -d

# 健康检查
curl -k https://localhost:6200/api/healthcheck
curl http://localhost:6199/api/healthcheck
```

---

## 服务与端口

| 服务 | 端口 | 说明 |
|------|------|------|
| **ai-webserver** | 6200 (HTTPS) | Web + API 网关 |
| **ai-taskserver-api** | 6199 | 任务 API |
| **RabbitMQ** | 5672 (AMQP), 15672 (管理界面) | 消息队列 |
| **MongoDB** | 27017 | 数据库 |
| **Web UI（开发）** | 3000 | SvelteKit dev server |

开发环境下还可能暴露：7200（webserver debugpy）、7199（taskserver-api debugpy）、7198（taskserver-node debugpy）等。

---

## 配置说明

### 环境变量（`.env`）

常用项（具体以仓库内文档或代码为准）：

- `env`：运行环境（如 `development`）
- `AI_NODE_CONFIG__NAME`：节点名称
- `NONCE_MANAGER_SECRET`：安全/签名密钥
- `FILE_SERVER_URL`：文件服务地址（如 `https://<host>:6200/file`）
- `TASK_MANAGER_HOST`：任务服务地址（如 `http://<host>:6199`）
- `RABBITMQ_*`：RabbitMQ 连接与鉴权
- `MONGODB_*` / `DOCKER__*`：数据库与 Docker 相关配置
- `MLFLOW_HOST`：可选，MLflow 地址

### 配置文件

- **RabbitMQ**：`rabbitmq.conf`
- **MongoDB（开发）**：`mongod.conf`
- **Web Server**：`webserver/config/` 下 YAML/TOML（如 Hypercorn）
- **Task Server**：`taskserver/config/` 下 YAML 等

---

## 开发指南

### 后端（Python）

- **Web Server**：`webserver/`，入口 `main.py`，使用 `uv` 与 `pyproject.toml`
- **Task Server**：`taskserver/`，API 入口 `api:app`，节点逻辑在 `node/`，使用 `uv`
- 依赖：见各子项目 `pyproject.toml`（FastAPI、Motor、Odmantic、Gradio Client、MoviePy 等）

### 前端（Web UI）

- 目录：`webui/`
- 命令：`bun run dev`、`bun run build`、`bun run check`、`bun run test`
- 技术：SvelteKit、TypeScript、Tailwind、Vite、部分 3D（Threlte/Three.js）、i18n（Paraglide）等

### Docker Bridge（Rust）

- 目录：`dockerbridge/`
- 二进制：`dk-bridge`（见 `Cargo.toml`）
- 功能：GPU 状态、容器生命周期、与 Task Server 协同调度

### 新增 AI 服务思路

1. 提供 AI 服务的 Docker 镜像（含 GPU 与运行依赖）
2. 在 `sharedata/workflow/` 增加或修改工作流 JSON
3. 在 Task Server 中注册/实现对应服务与容器配置，经 Docker Bridge 调度

更详细的步骤与示例见仓库内 **AI_CENTER_COMPLETE_DOCUMENTATION.md**。

---

## 文档与参考

- **完整技术文档**：[AI_CENTER_COMPLETE_DOCUMENTATION.md](./AI_CENTER_COMPLETE_DOCUMENTATION.md)  
  包含架构图、组件说明、运行流程、部署、扩展开发、性能与安全、故障排除等。

---

*项目处于活跃开发中。*
