#!/bin/bash
# Comprehensive health check script for RAG AI Knowledge Assistant

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Exit codes
EXIT_OK=0
EXIT_WARNING=1
EXIT_CRITICAL=2

OVERALL_STATUS=$EXIT_OK

echo -e "${BLUE}================================================${NC}"
echo -e "${BLUE}RAG AI 知識助手 - 系統健康檢查${NC}"
echo -e "${BLUE}================================================${NC}"
echo -e "檢查時間: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""

# 1. Docker 檢查
echo -e "${YELLOW}[1/8] Docker 環境檢查...${NC}"
if command -v docker &> /dev/null; then
    DOCKER_VERSION=$(docker --version)
    echo -e "${GREEN}✓ Docker 已安裝: $DOCKER_VERSION${NC}"
else
    echo -e "${RED}✗ Docker 未安裝${NC}"
    OVERALL_STATUS=$EXIT_CRITICAL
fi

if command -v docker-compose &> /dev/null || docker compose version &> /dev/null 2>&1; then
    COMPOSE_VERSION=$(docker-compose --version 2>/dev/null || docker compose version)
    echo -e "${GREEN}✓ Docker Compose 已安裝: $COMPOSE_VERSION${NC}"
else
    echo -e "${RED}✗ Docker Compose 未安裝${NC}"
    OVERALL_STATUS=$EXIT_CRITICAL
fi
echo ""

# 2. 容器狀態檢查
echo -e "${YELLOW}[2/8] 容器狀態檢查...${NC}"
cd "$PROJECT_ROOT/docker"

OLLAMA_RUNNING=$(docker ps --filter "name=rag_ollama" --format "{{.Status}}" 2>/dev/null)
WEBUI_RUNNING=$(docker ps --filter "name=rag_open_webui" --format "{{.Status}}" 2>/dev/null)

if [ -n "$OLLAMA_RUNNING" ]; then
    echo -e "${GREEN}✓ Ollama 容器運行中: $OLLAMA_RUNNING${NC}"
else
    echo -e "${RED}✗ Ollama 容器未運行${NC}"
    OVERALL_STATUS=$EXIT_CRITICAL
fi

if [ -n "$WEBUI_RUNNING" ]; then
    echo -e "${GREEN}✓ Open WebUI 容器運行中: $WEBUI_RUNNING${NC}"
else
    echo -e "${RED}✗ Open WebUI 容器未運行${NC}"
    OVERALL_STATUS=$EXIT_CRITICAL
fi
echo ""

# 3. 服務健康狀態
echo -e "${YELLOW}[3/8] 服務健康狀態檢查...${NC}"

# Ollama health
if docker exec rag_ollama curl -sf http://localhost:11434/api/tags > /dev/null 2>&1; then
    echo -e "${GREEN}✓ Ollama API 回應正常${NC}"
else
    echo -e "${RED}✗ Ollama API 無回應${NC}"
    OVERALL_STATUS=$EXIT_CRITICAL
fi

# Open WebUI health
if docker exec rag_open_webui curl -sf http://localhost:8080/health > /dev/null 2>&1; then
    echo -e "${GREEN}✓ Open WebUI 回應正常${NC}"
else
    echo -e "${RED}✗ Open WebUI 無回應${NC}"
    OVERALL_STATUS=$EXIT_CRITICAL
fi
echo ""

# 4. 模型檢查
echo -e "${YELLOW}[4/8] AI 模型檢查...${NC}"

if docker exec rag_ollama ollama list 2>/dev/null | grep -q "qwen2.5"; then
    echo -e "${GREEN}✓ Qwen 2.5 模型已安裝${NC}"
else
    echo -e "${YELLOW}⚠ Qwen 2.5 模型未安裝${NC}"
    OVERALL_STATUS=$EXIT_WARNING
fi

if docker exec rag_ollama ollama list 2>/dev/null | grep -q "nomic-embed-text"; then
    echo -e "${GREEN}✓ Embedding 模型 (nomic-embed-text) 已安裝${NC}"
elif docker exec rag_ollama ollama list 2>/dev/null | grep -q "mxbai-embed-large"; then
    echo -e "${GREEN}✓ Embedding 模型 (mxbai-embed-large) 已安裝${NC}"
else
    echo -e "${YELLOW}⚠ Embedding 模型未安裝${NC}"
    OVERALL_STATUS=$EXIT_WARNING
fi

echo ""
echo "已安裝的模型列表:"
docker exec rag_ollama ollama list 2>/dev/null || echo "無法獲取模型列表"
echo ""

# 5. 資源使用檢查
echo -e "${YELLOW}[5/8] 系統資源檢查...${NC}"

# Memory
TOTAL_MEM=$(free -h | awk '/^Mem:/ {print $2}')
USED_MEM=$(free -h | awk '/^Mem:/ {print $3}')
MEM_PERCENT=$(free | awk '/^Mem:/ {printf "%.1f", $3/$2 * 100}')

echo "記憶體使用: $USED_MEM / $TOTAL_MEM (${MEM_PERCENT}%)"

if (( $(echo "$MEM_PERCENT > 90" | bc -l) )); then
    echo -e "${RED}✗ 記憶體使用率過高${NC}"
    OVERALL_STATUS=$EXIT_WARNING
elif (( $(echo "$MEM_PERCENT > 75" | bc -l) )); then
    echo -e "${YELLOW}⚠ 記憶體使用率偏高${NC}"
    OVERALL_STATUS=$EXIT_WARNING
else
    echo -e "${GREEN}✓ 記憶體使用正常${NC}"
fi

# Disk
DISK_USAGE=$(df -h "$PROJECT_ROOT" | awk 'NR==2 {print $5}' | sed 's/%//')
DISK_AVAIL=$(df -h "$PROJECT_ROOT" | awk 'NR==2 {print $4}')

echo "磁碟使用: ${DISK_USAGE}% (可用: ${DISK_AVAIL})"

if [ "$DISK_USAGE" -gt 90 ]; then
    echo -e "${RED}✗ 磁碟空間不足${NC}"
    OVERALL_STATUS=$EXIT_CRITICAL
elif [ "$DISK_USAGE" -gt 80 ]; then
    echo -e "${YELLOW}⚠ 磁碟空間偏低${NC}"
    OVERALL_STATUS=$EXIT_WARNING
else
    echo -e "${GREEN}✓ 磁碟空間充足${NC}"
fi

# Docker container resources
echo ""
echo "容器資源使用:"
docker stats --no-stream --format "table {{.Name}}\t{{.CPUPerc}}\t{{.MemUsage}}" | grep rag_
echo ""

# 6. 資料目錄檢查
echo -e "${YELLOW}[6/8] 資料目錄檢查...${NC}"

DATA_DIRS=("$PROJECT_ROOT/data/ollama" "$PROJECT_ROOT/data/openwebui" "$PROJECT_ROOT/data/backups")
for dir in "${DATA_DIRS[@]}"; do
    if [ -d "$dir" ]; then
        SIZE=$(du -sh "$dir" 2>/dev/null | cut -f1)
        echo -e "${GREEN}✓ $dir 存在 (大小: $SIZE)${NC}"
    else
        echo -e "${RED}✗ $dir 不存在${NC}"
        OVERALL_STATUS=$EXIT_WARNING
    fi
done
echo ""

# 7. 網路連線檢查
echo -e "${YELLOW}[7/8] 網路連線檢查...${NC}"

# Check port accessibility
if nc -z localhost 3000 2>/dev/null; then
    echo -e "${GREEN}✓ Open WebUI 埠號 (3000) 可訪問${NC}"
else
    echo -e "${RED}✗ Open WebUI 埠號 (3000) 無法訪問${NC}"
    OVERALL_STATUS=$EXIT_CRITICAL
fi

if nc -z localhost 11434 2>/dev/null; then
    echo -e "${GREEN}✓ Ollama 埠號 (11434) 可訪問${NC}"
else
    echo -e "${YELLOW}⚠ Ollama 埠號 (11434) 無法從本機訪問 (這可能是正常的)${NC}"
fi

# Docker network
NETWORK_EXISTS=$(docker network ls | grep rag_network)
if [ -n "$NETWORK_EXISTS" ]; then
    echo -e "${GREEN}✓ Docker 網路 (rag_network) 存在${NC}"
else
    echo -e "${RED}✗ Docker 網路 (rag_network) 不存在${NC}"
    OVERALL_STATUS=$EXIT_CRITICAL
fi
echo ""

# 8. 日誌錯誤檢查
echo -e "${YELLOW}[8/8] 檢查最近的錯誤日誌...${NC}"

OLLAMA_ERRORS=$(docker logs rag_ollama --tail 50 2>&1 | grep -i "error" | wc -l)
WEBUI_ERRORS=$(docker logs rag_open_webui --tail 50 2>&1 | grep -i "error" | wc -l)

if [ "$OLLAMA_ERRORS" -gt 0 ]; then
    echo -e "${YELLOW}⚠ Ollama 日誌中發現 $OLLAMA_ERRORS 個錯誤${NC}"
    OVERALL_STATUS=$EXIT_WARNING
else
    echo -e "${GREEN}✓ Ollama 日誌正常${NC}"
fi

if [ "$WEBUI_ERRORS" -gt 0 ]; then
    echo -e "${YELLOW}⚠ Open WebUI 日誌中發現 $WEBUI_ERRORS 個錯誤${NC}"
    OVERALL_STATUS=$EXIT_WARNING
else
    echo -e "${GREEN}✓ Open WebUI 日誌正常${NC}"
fi
echo ""

# 總結
echo -e "${BLUE}================================================${NC}"
echo -e "${BLUE}檢查總結${NC}"
echo -e "${BLUE}================================================${NC}"

if [ $OVERALL_STATUS -eq $EXIT_OK ]; then
    echo -e "${GREEN}系統狀態: 良好 ✓${NC}"
    echo "所有檢查項目通過，系統運行正常。"
elif [ $OVERALL_STATUS -eq $EXIT_WARNING ]; then
    echo -e "${YELLOW}系統狀態: 警告 ⚠${NC}"
    echo "系統可以運行，但存在一些需要注意的問題。"
else
    echo -e "${RED}系統狀態: 嚴重 ✗${NC}"
    echo "系統存在重大問題，請立即檢查。"
fi

echo ""
echo "建議操作:"
if [ $OVERALL_STATUS -ne $EXIT_OK ]; then
    echo "1. 查看詳細日誌: bash scripts/logs.sh"
    echo "2. 重啟服務嘗試修復: bash scripts/stop.sh && bash scripts/start.sh"
    echo "3. 查看疑難排解文件: docs/TROUBLESHOOTING.md"
fi

echo ""
echo "快速指令:"
echo "  - 查看狀態: bash scripts/status.sh"
echo "  - 查看日誌: bash scripts/logs.sh"
echo "  - 重啟服務: bash scripts/stop.sh && bash scripts/start.sh"
echo ""

exit $OVERALL_STATUS
