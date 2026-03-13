# AI Center 完整技术文档

## 项目概述

AI Center 是一个企业级AI服务平台，采用微服务架构设计，为多种AI应用场景提供统一的管理、调度和执行平台。项目由Max维护，支持图像处理、视频生成、语音合成、3D建模等多模态AI服务。

## 技术架构详解

### 核心技术栈

**后端技术栈:**
- **Python 3.13.2** - 主要开发语言，利用最新特性和性能优化
- **FastAPI** - 高性能Web框架，支持异步处理
- **Rust** - 系统级编程，用于Docker桥接和资源管理
- **MongoDB** - 文档数据库，存储任务数据和配置
- **RabbitMQ** - 消息队列，实现服务间异步通信
- **Docker** - 容器化部署，GPU资源隔离

**前端技术栈:**
- **React/Vue** - 现代前端框架
- **Bun** - 快速构建工具和包管理器
- **TypeScript** - 类型安全的JavaScript超集

**AI相关技术:**
- **PyTorch 2.4+** - 深度学习框架
- **ONNX Runtime** - 模型推理优化
- **Gradio** - AI模型快速部署
- **MoviePy** - 视频处理库
- **Pillow** - 图像处理库

## 系统架构设计

### 整体架构图
```mermaid
graph TD
    A[Client Applications] --> B[Web Server/API Gateway]
    B --> C[Task Server]
    C --> D[Docker Bridge]
    C --> E[RabbitMQ]
    D --> F[Docker Engine]
    F --> G[AI Service Containers]
    
    E --> H[MongoDB]
    D --> I[GPU Resources]
    
    J[Monitoring] --> B
    J --> C
    J --> D
```

### 核心组件详解

#### 1. Web Server (webserver/)
**位置**: `/home/ver/Projects/aicenter/webserver/`
**作用**: 提供Web用户界面和API网关功能
**端口**: 6200 (HTTPS)

**核心文件**:
- `main.py`: FastAPI应用入口，负责路由注册、中间件配置、生命周期管理
- `config.py`: 配置管理，支持多环境配置加载
- `pyproject.toml`: 项目依赖和元数据定义

**运行机制**:
1. 启动时通过lifespan管理器初始化数据库连接和任务API客户端
2. 挂载WebUI静态文件提供前端界面
3. 通过SSE提供实时任务状态推送
4. 处理用户认证和权限验证

#### 2. Task Server (taskserver/)
**位置**: `/home/ver/Projects/aicenter/taskserver/`
**作用**: 任务调度和管理核心
**端口**: 6199 (HTTP)

**核心文件**:
- `api/`: API接口定义和实现
- `models/`: 数据模型定义（使用Odmantic ORM）
- `node/`: 计算节点管理
- `containers/`: Docker容器生命周期管理
- `config.py`: 核心配置管理

**运行机制**:
1. 接收来自Web Server的任务请求
2. 通过RabbitMQ分发任务到计算节点
3. 管理AI服务容器的创建、启动、停止
4. 监控任务执行状态并更新数据库
5. 处理任务结果和错误情况

#### 3. Docker Bridge (dockerbridge/)
**位置**: `/home/ver/Projects/aicenter/dockerbridge/`
**作用**: Docker容器和GPU资源管理
**语言**: Rust

**核心文件**:
- `src/bridge.rs`: 核心实现（2667行），包含GPU状态管理算法
- `src/bridge_api.rs`: RESTful API接口
- `src/config.rs`: 配置解析和管理
- `Cargo.toml`: Rust项目依赖配置

**运行机制**:
1. **GPU资源管理**: 实时监控GPU使用情况，智能分配VRAM
2. **容器管理**: 创建、启动、停止Docker容器
3. **资源调度**: 根据任务需求动态分配GPU资源
4. **状态同步**: 保持容器状态和服务状态一致性

#### 4. 基础设施服务

**MongoDB**:
- 存储用户数据、任务配置、执行记录
- 使用Motor驱动实现异步操作
- 通过Odmantic进行对象文档映射

**RabbitMQ**:
- 任务队列和消息分发
- 支持延迟消息和优先级队列
- 提供管理界面监控队列状态

## 项目文件结构详解

### 根目录重要文件

#### `.env` - 环境配置文件
```
关键配置项:
AI_NODE_CONFIG__NAME=maohui          # 节点名称
env=development                      # 运行环境
NONCE_MANAGER_SECRET=***             # 安全密钥
MLFLOW_HOST=172.17.0.1              # MLflow地址
FILE_SERVER_URL=https://172.17.0.1:6200/file  # 文件服务
TASK_MANAGER_HOST=http://172.17.0.1:6199      # 任务管理器
RABBITMQ相关配置                     # 消息队列连接
DOCKER相关配置                       # 容器网络和存储
MONGODB相关配置                      # 数据库连接
```

#### `docker-compose.yml` - 服务编排文件
```yaml
核心服务:
- ai-taskserver-api (6199端口): 任务API服务
- ai-webserver (6200端口): Web前端服务  
- rabbitmq (5672/15672端口): 消息队列
- mongodb (27017端口): 数据库服务

配置特点:
- 健康检查机制确保服务稳定性
- 服务依赖关系明确
- 卷挂载实现数据持久化
- 重启策略保证服务高可用
```

#### `dev.sh` - 开发启动脚本
```bash
执行流程:
1. 构建基础镜像 (docker-compose.build.yml --profile base)
2. 构建开发镜像 (docker-compose.build.yml --profile dev)  
3. 启动开发服务 (docker-compose.dev.yml)
4. 启动前端开发服务器 (bun run dev --host 0.0.0.0 --port 3000)
```

### Web Server 详细结构

#### `webserver/main.py` - 核心入口文件
```python
关键功能:
- FastAPI应用实例创建和配置
- 生命周期管理器(lifespan)实现
- 中间件配置(CORS, HTTPS重定向, 限流)
- SSE实时消息流处理
- WebUI静态文件服务挂载

技术要点:
- 使用AsyncExitStack管理资源生命周期
- 通过lifespan确保服务启动顺序
- 集成logfire进行性能监控
- 支持开发环境和生产环境差异化配置
```

#### `webserver/config.py` - 配置管理系统
```python
配置类层次:
- Config: 主配置类，继承BaseSettings
- LogConfig: 日志配置
- RabbitMQBackend: RabbitMQ连接配置
- _ENV_Config: 环境变量配置

配置加载顺序:
1. 初始化设置
2. 环境变量文件 (../.env)
3. YAML配置文件
4. 默认值
```

### Task Server 核心模块

#### `taskserver/config.py` - 任务配置管理
```python
核心配置组件:
- RabbitMQBackend: 消息队列超时和重连配置
- NodeConfig: 节点工作批次、缓存路径、GPU索引配置
- ModelSetting: AI模型服务端口和启用状态配置
- LogConfig: 日志输出和监控配置

特殊配置参数:
- sse_delayed: [60000, 120000, 180000] 毫秒
- sse_buffer_size: 10 条消息缓冲
- task_bytes_limit: 4MB 任务数据限制
- est_percent: 0.5 节点评估比例
```

#### `taskserver/models/` - 数据模型目录
```
模型类型:
- 用户和权限相关模型
- 任务和工作流模型  
- 执行记录和状态模型
- 资源配额和计费模型

技术特点:
- 使用Odmantic进行MongoDB建模
- 支持异步数据库操作
- 自动数据验证和序列化
- 索引优化查询性能
```

### Docker Bridge 核心实现

#### `dockerbridge/src/bridge.rs` - GPU管理核心
```rust
核心数据结构:
- GPUState: GPU状态跟踪，包含VRAM使用情况
- ServiceState: 服务状态管理，跟踪容器资源占用
- DockerClient: Docker API客户端封装

关键算法:
1. GPU资源分配算法:
   - free_vram(): 计算可用显存
   - require_free_vram(): 确定需要释放的容器
   - update_from_hardware(): 从硬件获取实时状态

2. 容器管理流程:
   - 容器存在性检查
   - 镜像可用性验证
   - GPU设备绑定配置
   - 网络和卷挂载设置
   - 健康检查和状态同步

3. 资源优化策略:
   - VRAM智能回收机制
   - 容器复用避免重复启动
   - 服务状态一致性保证
```

## 运行机制详解

### 启动流程

#### 1. 环境准备
```bash
# 设置环境变量
export env=development
# 配置GPU驱动和Docker环境
# 确保NVIDIA Container Toolkit安装
```

#### 2. 服务启动顺序
```
1. MongoDB启动 (数据存储基础)
   - 初始化数据库
   - 创建索引
   - 启动健康检查

2. RabbitMQ启动 (消息队列基础)  
   - 加载延迟消息插件
   - 创建交换机和队列
   - 启动管理界面

3. Task Server启动
   - 连接MongoDB和RabbitMQ
   - 注册API路由
   - 初始化节点管理器
   - 启动任务监听器

4. Web Server启动
   - 连接Task Server API
   - 挂载前端静态文件
   - 启动HTTPS服务
   - 初始化SSE推送服务

5. Docker Bridge启动
   - 检测可用GPU资源
   - 初始化GPU状态管理
   - 启动容器监控服务
   - 注册RPC服务接口
```

### 任务执行流程

#### 1. 用户请求处理
```
Web UI → Web Server → Task Server → RabbitMQ → 计算节点
    ↓         ↓            ↓           ↓          ↓
提交任务   验证权限     任务入队     分发任务    执行任务
```

#### 2. GPU资源调度
```rust
// GPU分配算法流程
fn allocate_gpu_resource(task_requirements) -> Result<Allocation> {
    // 1. 评估所有GPU的可用资源
    let available_gpus = get_available_gpus();
    
    // 2. 根据任务需求筛选合适GPU
    let suitable_gpus = filter_by_requirements(available_gpus, task_requirements);
    
    // 3. 选择最优GPU(考虑负载均衡)
    let selected_gpu = select_optimal_gpu(suitable_gpus);
    
    // 4. 检查VRAM是否充足
    if selected_gpu.free_vram() < required_vram {
        // 5. 释放低优先级容器释放资源
        let containers_to_stop = calculate_containers_to_free(
            selected_gpu, 
            required_vram
        );
        stop_containers(containers_to_stop);
    }
    
    // 6. 分配资源并启动容器
    start_container_with_gpu(task_config, selected_gpu.index)
}
```

#### 3. 容器生命周期管理
```
容器创建 → 容器启动 → 任务执行 → 结果收集 → 容器清理
    ↓         ↓         ↓         ↓         ↓
配置环境   分配资源   监控状态   保存结果   释放资源
```

### 数据流处理

#### 1. 文件处理流程
```
用户上传 → 文件验证 → 存储到uploads/ → 任务引用 → 处理完成 → 结果返回
    ↓         ↓          ↓           ↓         ↓          ↓
安全检查   格式验证   路径生成    路径传递    文件移动    下载链接
```

#### 2. 状态同步机制
```
数据库状态 ←→ 服务内存状态 ←→ 容器实际状态
     ↑              ↑              ↑
   定期同步      实时更新      硬件监控
```

## 部署和维护

### 环境要求
```
硬件要求:
- NVIDIA GPU (推荐RTX 3090/4090系列)
- 32GB+ 内存
- 1TB+ 存储空间
- 支持CUDA的CPU

软件要求:
- Ubuntu 22.04 LTS
- Docker 20.10+
- NVIDIA Driver 470+
- CUDA 12.4+
- Python 3.13.2
- Rust 1.70+
```

### 部署方式

#### 开发环境部署
```bash
# 1. 克隆项目
git clone <repository>

# 2. 配置环境变量
cp .env.example .env
# 编辑.env文件配置各项参数

# 3. 启动开发环境
./dev.sh
# 或手动执行:
sudo docker compose -f docker-compose.build.yml --profile base build
sudo docker compose -f docker-compose.build.yml --profile dev build
sudo docker compose -f docker-compose.dev.yml up -d
```

#### 生产环境部署
```bash
# 1. 构建生产镜像
sudo docker compose -f docker-compose.build.yml build

# 2. 启动生产服务
sudo docker compose up -d

# 3. 验证服务状态
sudo docker compose ps
curl https://localhost:6200/api/healthcheck
```

### 监控和维护

#### 健康检查端点
```
Web Server:  https://localhost:6200/api/healthcheck
Task Server: http://localhost:6199/api/healthcheck
RabbitMQ:    http://localhost:15672 (管理界面)
MongoDB:     mongosh连接测试
```

#### 日志监控
```bash
# 查看服务日志
sudo docker compose logs -f ai-webserver
sudo docker compose logs -f ai-taskserver-api
sudo docker compose logs -f docker-bridge

# 性能监控
logfire监控面板查看API响应时间和错误率
```

#### 常见维护操作
```
1. 容器更新:
   sudo docker compose pull
   sudo docker compose up -d

2. 数据备份:
   mongodump --host localhost:27017 --out /backup/mongodb
   备份/uploads和/sharedata目录

3. 资源清理:
   docker system prune -a
   清理过期的任务数据
   回收GPU资源

4. 故障排查:
   检查容器状态和日志
   验证GPU驱动和CUDA状态
   检查磁盘空间和内存使用
```

## 扩展开发指南

### 新增AI服务流程

#### 1. 准备Docker镜像
```dockerfile
# Dockerfile.example
FROM nvidia/cuda:12.4-runtime-ubuntu22.04
COPY model_files /app/models/
COPY service.py /app/
EXPOSE 8080
CMD ["python", "/app/service.py"]
```

#### 2. 配置工作流
```json
// sharedata/workflow/new_service.json
{
  "name": "新AI服务",
  "description": "服务描述",
  "inputs": ["input_image"],
  "outputs": ["output_result"],
  "steps": [
    {
      "name": "预处理",
      "service": "image_preprocess",
      "config": {}
    },
    {
      "name": "AI推理", 
      "service": "new_ai_model",
      "config": {
        "model_path": "/app/models/model.pth",
        "gpu_index": 0
      }
    }
  ]
}
```

#### 3. 注册服务
```python
# 在taskserver中注册新服务
class NewAIService(BaseService):
    def __init__(self, config):
        self.config = config
        self.client = GradioClient(config.service_url)
    
    async def process(self, input_data):
        result = await self.client.predict(input_data)
        return result
```

### API扩展开发

#### 1. 添加新的API端点
```python
# webserver/apps/new_feature.py
from fastapi import APIRouter, Depends
from pydantic import BaseModel

router = APIRouter(prefix="/api/new-feature")

class NewRequest(BaseModel):
    param1: str
    param2: int

@router.post("/process")
async def process_new_feature(request: NewRequest, user: UserDepend):
    # 业务逻辑实现
    result = await task_api.call_new_service(request)
    return {"result": result}
```

#### 2. 前端集成
```javascript
// webui/src/components/NewFeature.jsx
import { useState } from 'react';
import { apiClient } from '../utils/api';

export function NewFeature() {
  const [result, setResult] = useState(null);
  
  const handleSubmit = async (data) => {
    const response = await apiClient.post('/api/new-feature/process', data);
    setResult(response.data.result);
  };
  
  return (
    <div>
      {/* 组件UI */}
      {result && <div>结果: {result}</div>}
    </div>
  );
}
```

## 性能优化策略

### GPU资源优化
```
1. VRAM管理:
   - 智能分配算法避免资源浪费
   - 容器复用减少启动开销
   - 动态资源回收机制

2. 批处理优化:
   - 相同类型任务批量处理
   - GPU上下文切换最小化
   - 内存访问模式优化

3. 缓存策略:
   - 中间结果缓存
   - 模型权重预加载
   - 文件系统缓存利用
```

### 系统性能优化
```
1. 异步处理:
   - 所有I/O操作异步化
   - 连接池复用数据库连接
   - 并发任务处理

2. 负载均衡:
   - 多节点任务分发
   - GPU负载监控
   - 动态资源调度

3. 监控告警:
   - 实时性能指标收集
   - 异常自动告警
   - 性能瓶颈分析
```

## 安全考虑

### 访问控制
```
1. 身份认证:
   - JWT Token验证
   - API密钥管理
   - OAuth2集成支持

2. 权限管理:
   - 基于角色的访问控制(RBAC)
   - 资源级权限验证
   - 操作审计日志

3. 数据安全:
   - 敏感信息加密存储
   - 传输层加密(TLS)
   - 文件上传安全检查
```

### 网络安全
```
1. 网络隔离:
   - 容器网络策略
   - 服务间通信加密
   - 外部访问控制

2. 防护措施:
   - DDoS防护
   - SQL注入防护
   - XSS攻击防护
   - 速率限制控制
```

## 故障排除指南

### 常见问题及解决方案

#### 1. 容器启动失败
```
问题: 容器无法正常启动
检查项:
- Docker镜像是否存在
- GPU驱动是否正常
- 端口是否被占用
- 配置文件是否正确

解决方案:
sudo docker logs <container_name>
nvidia-smi 检查GPU状态
sudo docker compose restart <service>
```

#### 2. GPU资源不足
```
问题: 任务因GPU内存不足失败
检查项:
- 当前GPU使用情况
- VRAM分配策略
- 容器资源限制

解决方案:
docker stats 查看资源使用
调整任务优先级
增加GPU节点
```

#### 3. 任务执行超时
```
问题: 任务长时间无响应
检查项:
- RabbitMQ队列状态
- 任务执行日志
- 网络连接状态

解决方案:
sudo docker compose logs taskserver
检查RabbitMQ管理界面
重启相关服务
```

## 未来发展规划

### 功能增强
```
1. 模型版本管理
   - 支持多版本模型部署
   - A/B测试功能
   - 自动模型更新

2. 自动化运维
   - 智能扩缩容
   - 故障自愈能力
   - 性能自动优化

3. 多租户支持
   - 企业级多用户管理
   - 资源配额控制
   - 计费系统集成
```

### 技术升级
```
1. 云原生支持
   - Kubernetes集成
   - Helm Chart部署
   - 服务网格支持

2. 边缘计算
   - 边缘节点部署
   - 联邦学习支持
   - 离线模式优化

3. AI编排优化
   - 更智能的任务调度
   - 动态资源预测
   - 成本优化算法
```

---

*文档版本: 1.0*
*最后更新: 2026-02-10*
*维护者: Max*
*项目状态: 活跃开发中*