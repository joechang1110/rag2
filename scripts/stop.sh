#!/bin/bash
# Stop RAG AI Knowledge Assistant services

set -e

# Colors
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo -e "${BLUE}停止 RAG AI 知識助手服務...${NC}"
echo ""

cd "$PROJECT_ROOT/docker"
docker-compose down

echo ""
echo -e "${GREEN}服務已停止${NC}"
echo ""
echo "重新啟動: ./scripts/start.sh"
echo "查看狀態: ./scripts/status.sh"
