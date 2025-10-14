#!/bin/bash
#
# Docker Bridge 服务安装脚本
#
# 此脚本用于在 Ubuntu 系统上安装和配置 dk_bridge 服务
# 需要以 root 权限运行
#

set -e

# 颜色输出
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印函数
print_info() {
  echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
  echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
  echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
  echo -e "${RED}[ERROR]${NC} $1"
}

# 检查是否为root用户
check_root() {
  if [ "$EUID" -ne 0 ]; then
    print_error "请以 root 权限运行此脚本"
    echo "使用: sudo $0"
    exit 1
  fi
}

# 检查系统是否为Ubuntu
check_ubuntu() {
  if ! grep -q "Ubuntu" /etc/os-release 2>/dev/null; then
    print_warning "此脚本专为 Ubuntu 系统设计，在其他系统上可能无法正常工作"
    read -p "是否继续? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
      exit 1
    fi
  else
    print_info "检测到 Ubuntu 系统"
  fi
}

# 检查Docker是否安装
check_docker() {
  if ! command -v docker &>/dev/null; then
    print_error "Docker 未安装，请先安装 Docker"
    echo "参考: https://docs.docker.com/engine/install/ubuntu/"
    exit 1
  fi

  if ! systemctl is-enabled docker &>/dev/null; then
    print_warning "Docker 服务未启用，正在启用..."
    systemctl enable docker
  fi

  if ! systemctl is-active docker &>/dev/null; then
    print_warning "Docker 服务未运行，正在启动..."
    systemctl start docker
  fi

  print_success "Docker 服务检查完成"
}

# 检查systemd
check_systemd() {
  if ! command -v systemctl &>/dev/null; then
    print_error "systemd 不可用，此脚本需要 systemd 支持"
    exit 1
  fi
  print_success "systemd 检查完成"
}

# 获取脚本目录
get_script_dir() {
  SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  print_info "脚本目录: $SCRIPT_DIR"
}

# 检查必要文件
check_files() {
  local binary_path="$SCRIPT_DIR/dk_bridge"
  local service_file="$SCRIPT_DIR/dk_bridge.service"
  local config_example="$SCRIPT_DIR/config.example.yaml"

  if [ ! -f "$binary_path" ]; then
    print_error "dk_bridge 二进制文件未找到: $binary_path"
    print_info "请先编译项目: cargo build --release"
    exit 1
  fi

  if [ ! -f "$service_file" ]; then
    print_error "服务文件未找到: $service_file"
    exit 1
  fi

  if [ ! -f "$config_example" ]; then
    print_error "配置示例文件未找到: $config_example"
    exit 1
  fi

  print_success "所有必要文件检查完成"
}

# 停止现有服务
stop_existing_service() {
  if systemctl is-active dk_bridge &>/dev/null; then
    print_info "停止现有的 dk_bridge 服务..."
    systemctl stop dk_bridge
    print_success "服务已停止"
  fi

  if systemctl is-enabled dk_bridge &>/dev/null; then
    print_info "禁用现有的 dk_bridge 服务..."
    systemctl disable dk_bridge
    print_success "服务已禁用"
  fi
}

# 安装二进制文件
install_binary() {
  local src_binary="$SCRIPT_DIR/dk_bridge"
  local dest_binary="/usr/local/bin/dk_bridge"

  print_info "安装 dk_bridge 二进制文件到 $dest_binary"
  cp "$src_binary" "$dest_binary"
  chmod +x "$dest_binary"
  chown root:root "$dest_binary"
  print_success "二进制文件安装完成"
}

# 创建配置目录和文件
install_config() {
  local config_dir="/etc/dk_bridge"
  local log_dir="/var/log/dk_bridge"
  local config_file="$config_dir/config.yaml"

  print_info "创建配置目录: $config_dir"
  mkdir -p "$config_dir"
  chown root:root "$config_dir"
  chmod 755 "$config_dir"

  print_info "创建日志目录: $log_dir"
  mkdir -p "$log_dir"
  chown root:root "$log_dir"
  chmod 755 "$log_dir"

  # 如果配置文件不存在，复制示例配置
  if [ ! -f "$config_file" ]; then
    print_info "复制配置示例到 $config_file"
    cp "$SCRIPT_DIR/config.example.yaml" "$config_file"
    chown root:root "$config_file"
    chmod 644 "$config_file"
    print_warning "请根据需要编辑配置文件: $config_file"
  else
    print_info "配置文件已存在，跳过复制"
  fi

  print_success "配置文件安装完成"
}

# 安装systemd服务文件
install_service() {
  local src_service="$SCRIPT_DIR/dk_bridge.service"
  local dest_service="/etc/systemd/system/dk_bridge.service"

  print_info "安装 systemd 服务文件到 $dest_service"
  cp "$src_service" "$dest_service"
  chown root:root "$dest_service"
  chmod 644 "$dest_service"

  print_info "重新加载 systemd daemon"
  systemctl daemon-reload

  print_success "服务文件安装完成"
}

# 启用并启动服务
start_service() {
  print_info "启用 dk_bridge 服务"
  systemctl enable dk_bridge

  print_info "启动 dk_bridge 服务"
  systemctl start dk_bridge

  # 等待服务启动
  sleep 3

  if systemctl is-active dk_bridge &>/dev/null; then
    print_success "dk_bridge 服务启动成功"
  else
    print_error "dk_bridge 服务启动失败"
    print_info "查看服务状态: systemctl status dk_bridge"
    print_info "查看日志: journalctl -u dk_bridge -f"
    exit 1
  fi
}

# 显示服务状态
show_status() {
  print_info "服务状态:"
  systemctl status dk_bridge --no-pager -l

  print_info ""
  print_success "安装完成！"
  print_info "有用的命令:"
  print_info "  查看服务状态: systemctl status dk_bridge"
  print_info "  查看实时日志: journalctl -u dk_bridge -f"
  print_info "  重启服务: systemctl restart dk_bridge"
  print_info "  停止服务: systemctl stop dk_bridge"
  print_info "  编辑配置: vim /etc/dk_bridge/config.yaml"
  print_info "  重新加载配置: systemctl reload dk_bridge"
}

# 卸载函数
uninstall() {
  print_warning "开始卸载 dk_bridge 服务..."

  # 停止并禁用服务
  if systemctl is-active dk_bridge &>/dev/null; then
    systemctl stop dk_bridge
    print_info "服务已停止"
  fi

  if systemctl is-enabled dk_bridge &>/dev/null; then
    systemctl disable dk_bridge
    print_info "服务已禁用"
  fi

  # 删除服务文件
  if [ -f "/etc/systemd/system/dk_bridge.service" ]; then
    rm -f "/etc/systemd/system/dk_bridge.service"
    print_info "服务文件已删除"
  fi

  # 重新加载systemd
  systemctl daemon-reload

  # 删除二进制文件
  if [ -f "/usr/local/bin/dk_bridge" ]; then
    rm -f "/usr/local/bin/dk_bridge"
    print_info "二进制文件已删除"
  fi

  # 询问是否删除配置和日志
  read -p "是否删除配置文件和日志? (y/N): " -n 1 -r
  echo
  if [[ $REPLY =~ ^[Yy]$ ]]; then
    rm -rf "/etc/dk_bridge"
    rm -rf "/var/log/dk_bridge"
    print_info "配置文件和日志已删除"
  else
    print_info "保留配置文件和日志"
  fi

  print_success "卸载完成"
}

# 主函数
main() {
  print_info "Docker Bridge 服务安装脚本"
  print_info "==============================="

  # 解析命令行参数
  case "${1:-}" in
  "uninstall")
    check_root
    uninstall
    exit 0
    ;;
  "status")
    systemctl status dk_bridge --no-pager -l || print_warning "服务未安装或未运行"
    exit 0
    ;;
  "help" | "-h" | "--help")
    echo "用法: $0 [command]"
    echo "命令:"
    echo "  install     安装 dk_bridge 服务 (默认)"
    echo "  uninstall   卸载 dk_bridge 服务"
    echo "  status      显示服务状态"
    echo "  help        显示此帮助信息"
    exit 0
    ;;
  "install" | "")
    # 执行安装
    ;;
  *)
    print_error "未知命令: $1"
    print_info "使用 '$0 help' 查看帮助"
    exit 1
    ;;
  esac

  # 执行安装步骤
  check_root
  check_ubuntu
  check_systemd
  check_docker
  get_script_dir
  check_files
  stop_existing_service
  install_binary
  install_config
  install_service
  start_service
  show_status
}

# 运行主函数
main "$@"
