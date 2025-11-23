#!/bin/bash
# Start RAG AI Knowledge Assistant services

set -e

# Colors
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo -e "${BLUE}啟動 RAG AI 知識助手服務...${NC}"
echo ""

cd "$PROJECT_ROOT/docker"
docker-compose up -d

echo ""
echo -e "${GREEN}服務啟動完成！${NC}"
echo ""
echo "服務狀態："
docker-compose ps

echo ""
echo "訪問 URL: http://localhost:3000"
echo "查看日誌: ./scripts/logs.sh"
