#!/bin/bash
# View logs of RAG AI Knowledge Assistant services

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"

# Colors
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}RAG AI 知識助手 - 服務日誌${NC}"
echo ""
echo "選擇要查看的日誌:"
echo "1) Open WebUI"
echo "2) Ollama"
echo "3) 所有服務"
echo ""
read -p "請選擇 [1-3]: " choice

cd "$PROJECT_ROOT/docker"

case $choice in
    1)
        docker-compose logs -f open-webui
        ;;
    2)
        docker-compose logs -f ollama
        ;;
    3)
        docker-compose logs -f
        ;;
    *)
        echo "無效選擇"
        exit 1
        ;;
esac
