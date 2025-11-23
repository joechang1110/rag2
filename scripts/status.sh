#!/bin/bash
# Check status of RAG AI Knowledge Assistant services

set -e

# Colors
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

echo -e "${BLUE}======================================${NC}"
echo -e "${BLUE}RAG AI 知識助手 - 服務狀態${NC}"
echo -e "${BLUE}======================================${NC}"
echo ""

cd "$PROJECT_ROOT/docker"

# Check container status
echo -e "${YELLOW}容器狀態:${NC}"
docker-compose ps
echo ""

# Check Ollama health
echo -e "${YELLOW}Ollama 服務狀態:${NC}"
if docker exec rag_ollama curl -s http://localhost:11434/api/tags > /dev/null 2>&1; then
    echo -e "${GREEN}✓ Ollama 服務運行正常${NC}"

    # List installed models
    echo ""
    echo "已安裝的模型:"
    docker exec rag_ollama ollama list
else
    echo -e "${RED}✗ Ollama 服務無法訪問${NC}"
fi

echo ""

# Check Open WebUI health
echo -e "${YELLOW}Open WebUI 服務狀態:${NC}"
if docker exec rag_open_webui curl -s http://localhost:8080/health > /dev/null 2>&1; then
    echo -e "${GREEN}✓ Open WebUI 服務運行正常${NC}"
else
    echo -e "${RED}✗ Open WebUI 服務無法訪問${NC}"
fi

echo ""

# Disk usage
echo -e "${YELLOW}磁碟使用情況:${NC}"
du -sh "$PROJECT_ROOT/data/"* 2>/dev/null || echo "無數據"

echo ""

# Network info
echo -e "${YELLOW}網路資訊:${NC}"
echo "Open WebUI: http://localhost:3000"
echo "Ollama API: http://localhost:11434"

echo ""
echo -e "${BLUE}======================================${NC}"
