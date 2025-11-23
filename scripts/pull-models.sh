#!/bin/bash
# Download Ollama models for RAG system

set -e

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}======================================${NC}"
echo -e "${BLUE}下載 Ollama 模型${NC}"
echo -e "${BLUE}======================================${NC}"
echo ""

# Check if container is running
if ! docker ps | grep -q rag_ollama; then
    echo -e "${RED}錯誤: Ollama 容器未運行${NC}"
    echo "請先執行: ./scripts/init.sh"
    exit 1
fi

# Pull LLM Model (Qwen 2.5)
echo -e "${YELLOW}[1/2]${NC} 下載 Qwen 2.5 模型 (大語言模型)..."
echo "這可能需要 10-30 分鐘，取決於您的網路速度..."
echo "模型大小: 約 4-7 GB"
echo ""

docker exec -it rag_ollama ollama pull qwen2.5:latest

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Qwen 2.5 模型下載完成${NC}"
else
    echo -e "${RED}✗ Qwen 2.5 模型下載失敗${NC}"
    exit 1
fi

echo ""
echo -e "${YELLOW}[2/2]${NC} 下載 Embedding 模型 (向量化模型)..."
echo "這可能需要 3-5 分鐘..."
echo "模型大小: 約 274 MB"
echo ""

docker exec -it rag_ollama ollama pull nomic-embed-text

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Embedding 模型下載完成${NC}"
else
    echo -e "${RED}✗ Embedding 模型下載失敗${NC}"
    exit 1
fi

# Optional: Pull alternative embedding model
read -p "是否要下載備用的 Embedding 模型 (mxbai-embed-large)? [y/N] " -n 1 -r
echo
if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "下載 mxbai-embed-large..."
    docker exec -it rag_ollama ollama pull mxbai-embed-large
    echo -e "${GREEN}✓ 備用 Embedding 模型下載完成${NC}"
fi

echo ""
echo -e "${BLUE}======================================${NC}"
echo -e "${GREEN}所有模型下載完成！${NC}"
echo -e "${BLUE}======================================${NC}"
echo ""

# List all models
echo "已安裝的模型列表："
docker exec rag_ollama ollama list

echo ""
echo "下一步操作："
echo "1. 訪問 Open WebUI: http://localhost:3000"
echo "2. 建立管理員帳號"
echo "3. 在設定中配置系統提示詞 (System Prompt)"
echo "4. 上傳公司文件建立知識庫"
echo ""
echo "詳細說明請參考: docs/USER_GUIDE.md"
