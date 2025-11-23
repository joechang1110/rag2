#!/bin/bash
# RAG AI Knowledge Assistant - Initialization Script
# This script prepares the environment and downloads necessary models

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Script directory
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo -e "${BLUE}======================================${NC}"
echo -e "${BLUE}RAG AI Knowledge Assistant - 初始化${NC}"
echo -e "${BLUE}======================================${NC}"
echo ""

# Check if Docker is installed
echo -e "${YELLOW}[1/7]${NC} 檢查 Docker 安裝..."
if ! command -v docker &> /dev/null; then
    echo -e "${RED}錯誤: Docker 未安裝${NC}"
    echo "請先安裝 Docker: https://docs.docker.com/get-docker/"
    exit 1
fi
echo -e "${GREEN}✓ Docker 已安裝${NC}"

# Check if Docker Compose is installed
echo -e "${YELLOW}[2/7]${NC} 檢查 Docker Compose 安裝..."
if ! command -v docker-compose &> /dev/null && ! docker compose version &> /dev/null; then
    echo -e "${RED}錯誤: Docker Compose 未安裝${NC}"
    echo "請先安裝 Docker Compose: https://docs.docker.com/compose/install/"
    exit 1
fi
echo -e "${GREEN}✓ Docker Compose 已安裝${NC}"

# Check .env file
echo -e "${YELLOW}[3/7]${NC} 檢查環境配置檔案..."
if [ ! -f "$PROJECT_ROOT/.env" ]; then
    echo -e "${YELLOW}警告: .env 檔案不存在，從 .env.example 複製...${NC}"
    cp "$PROJECT_ROOT/.env.example" "$PROJECT_ROOT/.env"
    echo -e "${YELLOW}請編輯 .env 檔案並設定以下項目:${NC}"
    echo "  - WEBUI_SECRET_KEY (使用: openssl rand -hex 32 生成)"
    echo "  - INTERNAL_IP (您的內網 IP 位址)"
    read -p "按 Enter 繼續或 Ctrl+C 取消..."
fi
echo -e "${GREEN}✓ 環境配置檔案存在${NC}"

# Create necessary directories
echo -e "${YELLOW}[4/7]${NC} 建立必要的目錄..."
mkdir -p "$PROJECT_ROOT/data/ollama"
mkdir -p "$PROJECT_ROOT/data/openwebui"
mkdir -p "$PROJECT_ROOT/data/backups"
mkdir -p "$PROJECT_ROOT/logs"
mkdir -p "$PROJECT_ROOT/config/openwebui"
echo -e "${GREEN}✓ 目錄建立完成${NC}"

# Set permissions
echo -e "${YELLOW}[5/7]${NC} 設定目錄權限..."
chmod -R 755 "$PROJECT_ROOT/data"
chmod -R 755 "$PROJECT_ROOT/logs"
chmod -R 755 "$PROJECT_ROOT/scripts"
echo -e "${GREEN}✓ 權限設定完成${NC}"

# Start Docker containers
echo -e "${YELLOW}[6/7]${NC} 啟動 Docker 容器..."
cd "$PROJECT_ROOT/docker"
docker-compose up -d
echo -e "${GREEN}✓ 容器啟動完成${NC}"

# Wait for services to be ready
echo -e "${YELLOW}[7/7]${NC} 等待服務就緒..."
echo "等待 Ollama 服務啟動 (可能需要 1-2 分鐘)..."
sleep 30

# Check Ollama health
MAX_RETRIES=10
RETRY_COUNT=0
while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    if docker exec rag_ollama curl -s http://localhost:11434/api/tags > /dev/null 2>&1; then
        echo -e "${GREEN}✓ Ollama 服務已就緒${NC}"
        break
    fi
    RETRY_COUNT=$((RETRY_COUNT + 1))
    echo "等待中... (${RETRY_COUNT}/${MAX_RETRIES})"
    sleep 10
done

if [ $RETRY_COUNT -eq $MAX_RETRIES ]; then
    echo -e "${RED}警告: Ollama 服務可能未完全啟動${NC}"
fi

echo ""
echo -e "${BLUE}======================================${NC}"
echo -e "${GREEN}初始化完成！${NC}"
echo -e "${BLUE}======================================${NC}"
echo ""
echo "下一步操作："
echo "1. 下載模型: ./scripts/pull-models.sh"
echo "2. 檢查服務狀態: ./scripts/status.sh"
echo "3. 訪問 UI: http://localhost:3000 (或您設定的 INTERNAL_IP)"
echo ""
echo "更多資訊請參考: docs/SETUP.md"
