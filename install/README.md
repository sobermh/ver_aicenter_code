# Docker Bridge 服务安装脚本

这个目录包含用于在 Ubuntu 系统上安装和管理 `dk_bridge` 服务的脚本和配置文件。

## 文件说明

- **`dk_bridge.service`** - systemd 服务配置文件
- **`install_dk_bridge.sh`** - 自动化安装脚本
- **`README.md`** - 本说明文件

## 快速开始

### 1. 编译项目

在安装服务之前，确保已经编译了 release 版本的二进制文件：

```bash
# 在项目根目录执行
cargo build --release
```

### 2. 安装服务

使用 root 权限运行安装脚本：

```bash
sudo ./scripts/install_dk_bridge.sh
```

### 3. 验证安装

检查服务状态：

```bash
sudo systemctl status dk_bridge
```

## 详细使用说明

### 安装脚本功能

安装脚本 (`install_dk_bridge.sh`) 提供以下功能：

```bash
# 安装服务 (默认操作)
sudo ./scripts/install_dk_bridge.sh
sudo ./scripts/install_dk_bridge.sh install

# 卸载服务
sudo ./scripts/install_dk_bridge.sh uninstall

# 查看服务状态
./scripts/install_dk_bridge.sh status

# 显示帮助信息
./scripts/install_dk_bridge.sh help
```

### 安装过程

安装脚本会执行以下步骤：

1. **系统检查**
   - 检查是否为 root 权限
   - 验证 Ubuntu 系统
   - 确认 Docker 和 systemd 可用

2. **文件准备**
   - 验证编译的二进制文件存在
   - 检查服务文件和配置示例

3. **服务安装**
   - 复制二进制文件到 `/usr/local/bin/dk_bridge`
   - 创建配置目录 `/etc/dk_bridge/`
   - 复制配置文件（如果不存在）
   - 安装 systemd 服务文件

4. **服务启动**
   - 启用服务自动启动
   - 启动服务
   - 验证服务状态

### 安装后的文件位置

- **二进制文件**: `/usr/local/bin/dk_bridge`
- **配置文件**: `/etc/dk_bridge/config.yaml`
- **服务文件**: `/etc/systemd/system/dk_bridge.service`
- **日志目录**: `/var/log/dk_bridge/`

## 服务管理

### 常用命令

```bash
# 查看服务状态
sudo systemctl status dk_bridge

# 启动服务
sudo systemctl start dk_bridge

# 停止服务
sudo systemctl stop dk_bridge

# 重启服务
sudo systemctl restart dk_bridge

# 重新加载配置 (发送 HUP 信号)
sudo systemctl reload dk_bridge

# 启用自动启动
sudo systemctl enable dk_bridge

# 禁用自动启动
sudo systemctl disable dk_bridge
```

### 查看日志

```bash
# 查看实时日志
sudo journalctl -u dk_bridge -f

# 查看最近的日志
sudo journalctl -u dk_bridge -n 50

# 查看今天的日志
sudo journalctl -u dk_bridge --since today
```

### 配置管理

```bash
# 编辑配置文件
sudo vim /etc/dk_bridge/config.yaml

# 验证配置文件语法 (如果有验证工具)
dk_bridge --config /etc/dk_bridge/config.yaml --help

# 重新加载配置
sudo systemctl reload dk_bridge
```

## 服务配置说明

### systemd 服务配置

服务文件 (`dk_bridge.service`) 包含以下关键配置：

- **服务类型**: `simple` - 前台运行
- **用户**: `root` - 需要 Docker 权限
- **启动命令**: `/usr/local/bin/dk_bridge --config /etc/dk_bridge/config.yaml --addr 0.0.0.0:1888`
- **自动重启**: `always` - 服务异常退出时自动重启
- **依赖关系**: 依赖 Docker 服务和网络

### 环境变量

- `RUST_LOG=info` - 设置日志级别
- `RUST_BACKTRACE=1` - 启用错误回溯

### 安全设置

- `NoNewPrivileges=yes` - 禁止提权
- `PrivateTmp=yes` - 私有临时目录
- `ProtectSystem=strict` - 保护系统目录
- `ProtectHome=yes` - 保护家目录

### 资源限制

- `MemoryLimit=2G` - 内存限制 2GB
- `TasksMax=4096` - 最大任务数

## 故障排除

### 常见问题

1. **服务启动失败**

   ```bash
   # 查看详细错误信息
   sudo journalctl -u dk_bridge -n 50

   # 检查配置文件语法
   sudo dk_bridge --config /etc/dk_bridge/config.yaml --help
   ```

2. **Docker 连接问题**

   ```bash
   # 检查 Docker 服务状态
   sudo systemctl status docker

   # 确保用户在 docker 组中 (如果不使用 root)
   sudo usermod -aG docker $USER
   ```

3. **权限问题**

   ```bash
   # 检查文件权限
   ls -la /usr/local/bin/dk_bridge
   ls -la /etc/dk_bridge/

   # 修复权限
   sudo chown root:root /usr/local/bin/dk_bridge
   sudo chmod +x /usr/local/bin/dk_bridge
   ```

4. **端口冲突**

   ```bash
   # 检查端口占用
   sudo netstat -tlnp | grep :1888

   # 修改配置文件中的端口
   sudo vim /etc/dk_bridge/config.yaml
   ```

### 日志级别调整

如需更详细的日志，可以修改服务文件中的环境变量：

```bash
# 编辑服务文件
sudo systemctl edit dk_bridge

# 添加以下内容以覆盖日志级别
[Service]
Environment=RUST_LOG=debug
# 或者使用 trace 级别获得更多详细信息
Environment=RUST_LOG=trace
```

然后重新加载并重启服务：

```bash
sudo systemctl daemon-reload
sudo systemctl restart dk_bridge
```

## 卸载

要完全卸载服务：

```bash
sudo ./scripts/install_dk_bridge.sh uninstall
```

这将：

- 停止并禁用服务
- 删除服务文件和二进制文件
- 询问是否删除配置文件和日志

## 注意事项

1. **权限要求**: 服务需要 root 权限来管理 Docker 容器
2. **Docker 依赖**: 确保 Docker 服务正常运行
3. **防火墙**: 如果使用防火墙，确保开放相应端口
4. **备份配置**: 升级前建议备份配置文件
5. **监控资源**: 监控服务的内存和CPU使用情况

## 升级

升级服务：

1. 停止服务: `sudo systemctl stop dk_bridge`
2. 编译新版本: `cargo build --release`
3. 重新运行安装脚本: `sudo ./scripts/install_dk_bridge.sh`
4. 服务会自动启动

## 支持

如遇到问题，请：

1. 查看服务日志: `sudo journalctl -u dk_bridge -f`
2. 检查配置文件语法
3. 验证 Docker 服务状态
4. 提交 GitHub Issue 并附上相关日志
