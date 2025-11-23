#!/bin/bash
# Restore RAG AI Knowledge Assistant data from backup

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
BACKUP_DIR="$PROJECT_ROOT/data/backups"

echo -e "${BLUE}======================================${NC}"
echo -e "${BLUE}RAG AI 知識助手 - 資料還原${NC}"
echo -e "${BLUE}======================================${NC}"
echo ""

# List available backups
echo -e "${YELLOW}可用的備份:${NC}"
if [ -d "$BACKUP_DIR" ]; then
    ls -lh "$BACKUP_DIR"/*.tar.gz 2>/dev/null || echo "無可用備份"
else
    echo -e "${RED}錯誤: 備份目錄不存在${NC}"
    exit 1
fi

echo ""

# Get backup name from argument or prompt
if [ -z "$1" ]; then
    read -p "請輸入要還原的備份名稱 (不含 .tar.gz): " BACKUP_NAME
else
    BACKUP_NAME="$1"
fi

BACKUP_FILE="$BACKUP_DIR/${BACKUP_NAME}.tar.gz"

if [ ! -f "$BACKUP_FILE" ]; then
    echo -e "${RED}錯誤: 備份檔案不存在: $BACKUP_FILE${NC}"
    exit 1
fi

echo ""
echo -e "${YELLOW}警告: 此操作將覆蓋現有數據！${NC}"
echo "備份檔案: $BACKUP_FILE"
read -p "確定要繼續嗎? [y/N] " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "操作已取消"
    exit 0
fi

# Stop services
echo ""
echo "停止服務..."
cd "$PROJECT_ROOT/docker"
docker-compose down

# Extract backup
echo "解壓備份檔案..."
cd "$BACKUP_DIR"
tar -xzf "${BACKUP_NAME}.tar.gz"

# Restore Open WebUI data
echo "還原 Open WebUI 數據..."
if [ -d "$BACKUP_DIR/$BACKUP_NAME/openwebui" ]; then
    rm -rf "$PROJECT_ROOT/data/openwebui"
    cp -r "$BACKUP_DIR/$BACKUP_NAME/openwebui" "$PROJECT_ROOT/data/"
    echo -e "${GREEN}✓ Open WebUI 數據還原完成${NC}"
fi

# Restore Ollama data
echo "還原 Ollama 模型..."
if [ -d "$BACKUP_DIR/$BACKUP_NAME/ollama" ]; then
    rm -rf "$PROJECT_ROOT/data/ollama"
    cp -r "$BACKUP_DIR/$BACKUP_NAME/ollama" "$PROJECT_ROOT/data/"
    echo -e "${GREEN}✓ Ollama 模型還原完成${NC}"
fi

# Restore configuration files
echo "還原配置檔案..."
if [ -f "$BACKUP_DIR/$BACKUP_NAME/.env" ]; then
    cp "$BACKUP_DIR/$BACKUP_NAME/.env" "$PROJECT_ROOT/"
    echo -e "${GREEN}✓ 環境配置還原完成${NC}"
fi

if [ -d "$BACKUP_DIR/$BACKUP_NAME/config" ]; then
    rm -rf "$PROJECT_ROOT/config"
    cp -r "$BACKUP_DIR/$BACKUP_NAME/config" "$PROJECT_ROOT/"
    echo -e "${GREEN}✓ 配置檔案還原完成${NC}"
fi

# Cleanup extracted backup
rm -rf "$BACKUP_DIR/$BACKUP_NAME"

# Restart services
echo ""
echo "重新啟動服務..."
cd "$PROJECT_ROOT/docker"
docker-compose up -d

echo ""
echo -e "${GREEN}還原完成！${NC}"
echo ""
echo "服務狀態："
sleep 5
docker-compose ps

echo ""
echo "訪問 URL: http://localhost:3000"
echo ""
echo -e "${BLUE}======================================${NC}"
