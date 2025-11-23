#!/bin/bash
# Backup RAG AI Knowledge Assistant data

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
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
BACKUP_NAME="rag_backup_${TIMESTAMP}"

echo -e "${BLUE}======================================${NC}"
echo -e "${BLUE}RAG AI 知識助手 - 資料備份${NC}"
echo -e "${BLUE}======================================${NC}"
echo ""

# Create backup directory if not exists
mkdir -p "$BACKUP_DIR"

echo -e "${YELLOW}建立備份: ${BACKUP_NAME}${NC}"
echo ""

# Stop services (optional, for consistency)
read -p "是否要停止服務以確保備份一致性? [y/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "停止服務..."
    cd "$PROJECT_ROOT/docker"
    docker-compose stop
    SERVICES_STOPPED=true
fi

# Create backup directory
BACKUP_PATH="$BACKUP_DIR/$BACKUP_NAME"
mkdir -p "$BACKUP_PATH"

# Backup Open WebUI data (database and files)
echo "備份 Open WebUI 數據..."
if [ -d "$PROJECT_ROOT/data/openwebui" ]; then
    cp -r "$PROJECT_ROOT/data/openwebui" "$BACKUP_PATH/"
    echo -e "${GREEN}✓ Open WebUI 數據備份完成${NC}"
else
    echo -e "${YELLOW}警告: Open WebUI 數據目錄不存在${NC}"
fi

# Backup Ollama data (models and config)
echo "備份 Ollama 模型..."
if [ -d "$PROJECT_ROOT/data/ollama" ]; then
    cp -r "$PROJECT_ROOT/data/ollama" "$BACKUP_PATH/"
    echo -e "${GREEN}✓ Ollama 模型備份完成${NC}"
else
    echo -e "${YELLOW}警告: Ollama 數據目錄不存在${NC}"
fi

# Backup configuration files
echo "備份配置檔案..."
cp "$PROJECT_ROOT/.env" "$BACKUP_PATH/" 2>/dev/null || true
cp -r "$PROJECT_ROOT/config" "$BACKUP_PATH/" 2>/dev/null || true
cp -r "$PROJECT_ROOT/docker" "$BACKUP_PATH/" 2>/dev/null || true
echo -e "${GREEN}✓ 配置檔案備份完成${NC}"

# Create backup info file
cat > "$BACKUP_PATH/backup_info.txt" <<EOF
備份資訊
========
備份時間: $(date)
備份名稱: $BACKUP_NAME
系統版本: $(cat $PROJECT_ROOT/docker/docker-compose.yml | grep "image:" | head -1)

備份內容:
- Open WebUI 數據庫
- 知識庫文件
- Ollama 模型
- 配置檔案
- Docker Compose 配置

還原指令:
./scripts/restore.sh $BACKUP_NAME
EOF

# Compress backup
echo "壓縮備份檔案..."
cd "$BACKUP_DIR"
tar -czf "${BACKUP_NAME}.tar.gz" "$BACKUP_NAME"
rm -rf "$BACKUP_NAME"
echo -e "${GREEN}✓ 備份壓縮完成${NC}"

# Calculate backup size
BACKUP_SIZE=$(du -h "${BACKUP_NAME}.tar.gz" | cut -f1)
echo ""
echo -e "${GREEN}備份完成！${NC}"
echo "備份位置: $BACKUP_DIR/${BACKUP_NAME}.tar.gz"
echo "備份大小: $BACKUP_SIZE"

# Restart services if they were stopped
if [ "$SERVICES_STOPPED" = true ]; then
    echo ""
    echo "重新啟動服務..."
    cd "$PROJECT_ROOT/docker"
    docker-compose start
    echo -e "${GREEN}✓ 服務已重新啟動${NC}"
fi

# Cleanup old backups (keep last 7 days by default)
echo ""
read -p "是否要清理超過 7 天的舊備份? [y/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "清理舊備份..."
    find "$BACKUP_DIR" -name "rag_backup_*.tar.gz" -mtime +7 -delete
    echo -e "${GREEN}✓ 舊備份清理完成${NC}"
fi

echo ""
echo -e "${BLUE}======================================${NC}"
