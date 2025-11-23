#!/bin/bash

#######################################################
# Bulk Document Upload Script for RAG System
# 批次上傳文件腳本
#
# 功能: 將指定目錄下的所有文件批次上傳到 Open WebUI
# Usage: bash bulk-upload-documents.sh <directory> [knowledge_base_name]
#######################################################

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(dirname "$SCRIPT_DIR")"
ENV_FILE="$PROJECT_ROOT/.env"

# Load environment variables
if [ -f "$ENV_FILE" ]; then
    source "$ENV_FILE"
else
    echo -e "${RED}✗ 找不到 .env 檔案${NC}"
    echo -e "${YELLOW}請先執行: bash scripts/init.sh${NC}"
    exit 1
fi

# Default values
WEBUI_URL="${WEBUI_URL:-http://localhost:3000}"
UPLOAD_DIR=""
KNOWLEDGE_BASE_NAME="${2:-公司內部文件}"

# Supported file extensions
SUPPORTED_EXTENSIONS=("pdf" "docx" "doc" "xlsx" "xls" "txt" "md" "csv")

#######################################################
# Functions
#######################################################

print_header() {
    echo -e "${BLUE}════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}   RAG 文件批次上傳工具${NC}"
    echo -e "${BLUE}   Bulk Document Upload Tool${NC}"
    echo -e "${BLUE}════════════════════════════════════════════════${NC}"
    echo ""
}

print_usage() {
    echo "使用方式 (Usage):"
    echo "  bash $0 <documents_directory> [knowledge_base_name]"
    echo ""
    echo "參數說明:"
    echo "  documents_directory    - 包含要上傳文件的目錄路徑"
    echo "  knowledge_base_name    - 知識庫名稱 (可選，預設: 公司內部文件)"
    echo ""
    echo "範例:"
    echo "  bash $0 /path/to/documents"
    echo "  bash $0 /path/to/documents \"HR人事規章\""
    echo ""
    echo "支援的文件格式:"
    echo "  PDF, Word (.docx, .doc), Excel (.xlsx, .xls), TXT, Markdown, CSV"
    echo ""
}

check_prerequisites() {
    echo -e "${YELLOW}⚙ 檢查系統需求...${NC}"

    # Check if Open WebUI is running
    if ! docker ps | grep -q "rag_webui"; then
        echo -e "${RED}✗ Open WebUI 服務未運行${NC}"
        echo -e "${YELLOW}請先執行: bash scripts/start.sh${NC}"
        exit 1
    fi

    echo -e "${GREEN}✓ Open WebUI 服務正在運行${NC}"
}

find_documents() {
    local dir="$1"
    local found_files=()

    echo -e "${YELLOW}📁 掃描文件目錄: $dir${NC}"

    # Build find command with all supported extensions
    local find_expr=""
    for ext in "${SUPPORTED_EXTENSIONS[@]}"; do
        if [ -z "$find_expr" ]; then
            find_expr="-iname \"*.$ext\""
        else
            find_expr="$find_expr -o -iname \"*.$ext\""
        fi
    done

    # Find all supported files
    while IFS= read -r -d '' file; do
        found_files+=("$file")
    done < <(eval "find \"$dir\" -type f \( $find_expr \) -print0")

    echo "${found_files[@]}"
}

get_api_token() {
    echo -e "${YELLOW}🔑 API Token 設定說明${NC}"
    echo ""
    echo "要使用批次上傳功能，需要 Open WebUI 的 API Token。"
    echo ""
    echo "取得步驟:"
    echo "1. 在瀏覽器開啟: $WEBUI_URL"
    echo "2. 登入您的帳號"
    echo "3. 點擊右上角頭像 → Settings"
    echo "4. 進入 Account → API Keys"
    echo "5. 點擊 'Create new API Key'"
    echo "6. 複製生成的 Token"
    echo ""
    echo -e "${BLUE}請輸入您的 API Token:${NC}"
    read -r api_token

    if [ -z "$api_token" ]; then
        echo -e "${RED}✗ API Token 不能為空${NC}"
        exit 1
    fi

    echo "$api_token"
}

create_knowledge_base() {
    local token="$1"
    local kb_name="$2"

    echo -e "${YELLOW}📚 建立知識庫: $kb_name${NC}"

    # Create knowledge base via API
    local response=$(curl -s -X POST "$WEBUI_URL/api/v1/knowledge/create" \
        -H "Authorization: Bearer $token" \
        -H "Content-Type: application/json" \
        -d "{\"name\": \"$kb_name\", \"description\": \"透過批次上傳建立\"}")

    # Extract knowledge base ID
    local kb_id=$(echo "$response" | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)

    if [ -z "$kb_id" ]; then
        # Knowledge base might already exist, try to get it
        echo -e "${YELLOW}知識庫可能已存在，嘗試取得...${NC}"
        kb_id=$(get_knowledge_base_id "$token" "$kb_name")
    fi

    if [ -z "$kb_id" ]; then
        echo -e "${RED}✗ 無法建立或取得知識庫${NC}"
        return 1
    fi

    echo -e "${GREEN}✓ 知識庫 ID: $kb_id${NC}"
    echo "$kb_id"
}

get_knowledge_base_id() {
    local token="$1"
    local kb_name="$2"

    # List all knowledge bases and find matching name
    local response=$(curl -s -X GET "$WEBUI_URL/api/v1/knowledge/" \
        -H "Authorization: Bearer $token")

    # Simple extraction (this is a simplified version, actual API may differ)
    echo "$response" | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4
}

upload_document() {
    local token="$1"
    local kb_id="$2"
    local file_path="$3"
    local file_name=$(basename "$file_path")

    # Upload document
    local response=$(curl -s -X POST "$WEBUI_URL/api/v1/knowledge/$kb_id/upload" \
        -H "Authorization: Bearer $token" \
        -F "file=@$file_path")

    # Check if upload was successful
    if echo "$response" | grep -q "success\|id"; then
        return 0
    else
        return 1
    fi
}

#######################################################
# Main Script
#######################################################

main() {
    print_header

    # Check arguments
    if [ $# -lt 1 ]; then
        print_usage
        exit 1
    fi

    UPLOAD_DIR="$1"

    # Validate directory
    if [ ! -d "$UPLOAD_DIR" ]; then
        echo -e "${RED}✗ 目錄不存在: $UPLOAD_DIR${NC}"
        exit 1
    fi

    # Check prerequisites
    check_prerequisites

    # Find all documents
    echo ""
    files=($(find_documents "$UPLOAD_DIR"))

    if [ ${#files[@]} -eq 0 ]; then
        echo -e "${YELLOW}⚠ 在目錄中找不到支援的文件${NC}"
        echo "支援的格式: ${SUPPORTED_EXTENSIONS[*]}"
        exit 0
    fi

    echo -e "${GREEN}✓ 找到 ${#files[@]} 個文件${NC}"
    echo ""

    # List found files
    echo "將上傳以下文件:"
    for i in "${!files[@]}"; do
        echo "  $((i+1)). $(basename "${files[$i]}")"
    done
    echo ""

    # Confirm
    echo -e "${BLUE}是否繼續上傳? (y/N):${NC}"
    read -r confirm
    if [[ ! "$confirm" =~ ^[Yy]$ ]]; then
        echo "已取消上傳"
        exit 0
    fi

    # Get API token
    echo ""
    API_TOKEN=$(get_api_token)

    # Create or get knowledge base
    echo ""
    KB_ID=$(create_knowledge_base "$API_TOKEN" "$KNOWLEDGE_BASE_NAME")

    if [ -z "$KB_ID" ]; then
        echo -e "${RED}✗ 無法建立知識庫${NC}"
        echo ""
        echo -e "${YELLOW}替代方案: 透過 Web UI 手動上傳${NC}"
        echo "1. 開啟瀏覽器: $WEBUI_URL"
        echo "2. 進入 Workspace → Knowledge"
        echo "3. 建立知識庫: $KNOWLEDGE_BASE_NAME"
        echo "4. 手動上傳文件"
        exit 1
    fi

    # Upload documents
    echo ""
    echo -e "${YELLOW}📤 開始上傳文件...${NC}"
    echo ""

    local success_count=0
    local fail_count=0
    local total=${#files[@]}

    for i in "${!files[@]}"; do
        local file="${files[$i]}"
        local file_name=$(basename "$file")
        local current=$((i+1))

        echo -ne "${YELLOW}[$current/$total]${NC} 上傳: $file_name ... "

        if upload_document "$API_TOKEN" "$KB_ID" "$file"; then
            echo -e "${GREEN}✓${NC}"
            ((success_count++))
        else
            echo -e "${RED}✗${NC}"
            ((fail_count++))
        fi

        # Small delay to avoid overwhelming the server
        sleep 0.5
    done

    # Summary
    echo ""
    echo -e "${BLUE}════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}   上傳完成${NC}"
    echo -e "${BLUE}════════════════════════════════════════════════${NC}"
    echo ""
    echo "總計: $total 個文件"
    echo -e "${GREEN}成功: $success_count${NC}"
    if [ $fail_count -gt 0 ]; then
        echo -e "${RED}失敗: $fail_count${NC}"
    fi
    echo ""

    # Post-upload instructions
    if [ $success_count -gt 0 ]; then
        echo -e "${GREEN}✓ 文件上傳成功！${NC}"
        echo ""
        echo "後續步驟:"
        echo "1. 開啟瀏覽器: $WEBUI_URL"
        echo "2. 進入知識庫: $KNOWLEDGE_BASE_NAME"
        echo "3. 確認文件處理狀態"
        echo "4. 等待向量化完成（可能需要幾分鐘）"
        echo "5. 測試查詢功能"
        echo ""
        echo -e "${YELLOW}注意: 向量化處理需要時間，大文件可能需要等待 1-3 分鐘${NC}"
    fi

    if [ $fail_count -gt 0 ]; then
        echo ""
        echo -e "${YELLOW}⚠ 部分文件上傳失敗${NC}"
        echo "可能原因:"
        echo "  - 檔案格式不支援"
        echo "  - 檔案損壞"
        echo "  - 檔案過大"
        echo "  - 網路問題"
        echo ""
        echo "建議: 透過 Web UI 手動上傳失敗的文件"
    fi
}

# Handle Ctrl+C
trap 'echo -e "\n${YELLOW}上傳已中斷${NC}"; exit 130' INT

# Run main function
main "$@"
