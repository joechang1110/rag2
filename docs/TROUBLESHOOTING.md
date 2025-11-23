# 疑難排解指南 (Troubleshooting Guide)

本文件提供常見問題的診斷與解決方案。

## 目錄

1. [安裝與部署問題](#安裝與部署問題)
2. [容器與服務問題](#容器與服務問題)
3. [模型相關問題](#模型相關問題)
4. [RAG 與查詢問題](#rag-與查詢問題)
5. [效能問題](#效能問題)
6. [網路與連線問題](#網路與連線問題)
7. [資料與備份問題](#資料與備份問題)

---

## 安裝與部署問題

### 問題: Docker Compose 啟動失敗

**症狀**:
```
ERROR: The Compose file is invalid
```

**可能原因與解決方案**:

1. **YAML 格式錯誤**
```bash
# 檢查 YAML 格式
cd docker
docker-compose config

# 如果有錯誤，會顯示具體位置
```

2. **Docker 版本過舊**
```bash
# 檢查版本
docker --version
docker-compose --version

# 需要: Docker 20.10+, Docker Compose 2.0+
# 更新 Docker
sudo apt-get update
sudo apt-get install docker-ce docker-ce-cli containerd.io
```

3. **權限問題**
```bash
# 將使用者加入 docker 群組
sudo usermod -aG docker $USER
newgrp docker

# 重新登入後測試
docker ps
```

---

### 問題: 無法建立目錄或寫入檔案

**症狀**:
```
mkdir: cannot create directory: Permission denied
```

**解決方案**:

```bash
# 檢查目前使用者
whoami

# 修改專案目錄擁有者
sudo chown -R $USER:$USER /opt/rag2

# 或使用 sudo 執行初始化
sudo bash scripts/init.sh
```

---

### 問題: .env 檔案未生效

**症狀**: 環境變數設定沒有作用

**解決方案**:

```bash
# 確認 .env 檔案位置 (必須在專案根目錄)
ls -la .env

# 檢查檔案內容
cat .env

# 確保沒有多餘的空格或引號
# 正確: WEBUI_SECRET_KEY=abc123
# 錯誤: WEBUI_SECRET_KEY = "abc123"

# 重新啟動容器使配置生效
cd docker
docker-compose down
docker-compose up -d
```

---

## 容器與服務問題

### 問題: Ollama 容器無法啟動

**診斷步驟**:

```bash
# 1. 查看容器狀態
docker ps -a | grep ollama

# 2. 查看容器日誌
docker logs rag_ollama

# 3. 檢查埠號是否被佔用
sudo netstat -tulpn | grep 11434
# 或
sudo lsof -i :11434
```

**常見原因**:

1. **埠號衝突**
```bash
# 在 docker-compose.yml 中改用其他埠號
ports:
  - "11435:11434"  # 將 11434 改為 11435
```

2. **記憶體不足**
```bash
# 檢查系統記憶體
free -h

# 如果記憶體不足，在 docker-compose.yml 中限制記憶體使用
services:
  ollama:
    mem_limit: 8g
```

3. **GPU 驅動問題** (如使用 GPU)
```bash
# 檢查 NVIDIA 驅動
nvidia-smi

# 如果失敗，註解掉 docker-compose.yml 中的 GPU 配置
# deploy:
#   resources:
#     reservations:
#       devices:
#         - driver: nvidia
```

---

### 問題: Open WebUI 容器重啟循環

**症狀**: 容器不斷重啟，無法穩定運行

**診斷**:

```bash
# 查看容器狀態
docker ps -a

# 查看詳細日誌
docker logs rag_open_webui --tail 100

# 檢查容器重啟次數
docker inspect rag_open_webui | grep -A 5 RestartCount
```

**解決方案**:

1. **無法連接到 Ollama**
```bash
# 確認 Ollama 容器正在運行
docker ps | grep ollama

# 測試 Ollama 連線
docker exec rag_open_webui curl http://ollama:11434/api/tags
```

2. **資料庫損壞**
```bash
# 備份並重置資料庫
mv data/openwebui data/openwebui.backup
mkdir data/openwebui

# 重啟容器
docker-compose restart open-webui
```

3. **配置錯誤**
```bash
# 檢查環境變數
docker exec rag_open_webui env | grep OLLAMA

# 應該顯示: OLLAMA_BASE_URL=http://ollama:11434
```

---

### 問題: 健康檢查失敗

**症狀**:
```
docker ps
STATUS: unhealthy
```

**解決方案**:

```bash
# 手動執行健康檢查命令
docker exec rag_ollama curl -f http://localhost:11434/api/tags
docker exec rag_open_webui curl -f http://localhost:8080/health

# 如果失敗，查看具體錯誤
docker inspect --format='{{json .State.Health}}' rag_ollama | jq

# 臨時解決: 增加健康檢查間隔
# 在 docker-compose.yml 中修改:
healthcheck:
  interval: 60s  # 從 30s 改為 60s
  timeout: 20s   # 從 10s 改為 20s
  retries: 10    # 從 5 改為 10
```

---

## 模型相關問題

### 問題: 模型下載失敗

**症狀**:
```
Error: failed to pull model
```

**解決方案**:

1. **檢查網路連線**
```bash
# 測試連線到 Ollama registry
curl -I https://ollama.ai

# 測試 DNS 解析
nslookup ollama.ai
```

2. **磁碟空間不足**
```bash
# 檢查磁碟空間
df -h

# Qwen 2.5 需要約 7GB 空間
# 清理不需要的 Docker 資源
docker system prune -a
```

3. **手動下載並導入**
```bash
# 在有網路的機器上下載
ollama pull qwen2.5:latest

# 導出模型
ollama list
docker save ollama/ollama:latest > ollama.tar

# 在目標機器上導入
docker load < ollama.tar
```

4. **使用代理伺服器**
```bash
# 在 docker-compose.yml 中添加代理
environment:
  - HTTP_PROXY=http://proxy.company.com:8080
  - HTTPS_PROXY=http://proxy.company.com:8080
```

---

### 問題: 模型載入慢或失敗

**症狀**: 查詢時長時間等待或超時

**診斷**:

```bash
# 檢查模型是否已下載
docker exec rag_ollama ollama list

# 查看 Ollama 日誌
docker logs rag_ollama -f
```

**解決方案**:

1. **記憶體不足**
```bash
# 檢查記憶體使用
docker stats

# 如果 Ollama 容器記憶體使用接近 100%
# 減少並行處理數或使用較小的模型
```

2. **預載模型** (啟動時自動載入)
```bash
# 在 docker-compose.yml 中添加啟動命令
command: >
  sh -c "ollama serve & sleep 10 && ollama pull qwen2.5:latest && wait"
```

---

### 問題: Embedding 模型未正確配置

**症狀**: 上傳文件後無法查詢，或查詢結果不相關

**診斷**:

```bash
# 檢查 Embedding 模型是否已下載
docker exec rag_ollama ollama list | grep embed

# 檢查 Open WebUI 配置
docker exec rag_open_webui env | grep RAG_EMBEDDING_MODEL
```

**解決方案**:

```bash
# 下載 Embedding 模型
docker exec rag_ollama ollama pull nomic-embed-text

# 在 .env 中確認配置
RAG_EMBEDDING_MODEL=nomic-embed-text

# 重啟 Open WebUI
docker-compose restart open-webui
```

---

## RAG 與查詢問題

### 問題: AI 無法找到已上傳的文件內容

**可能原因與解決方案**:

1. **文件未正確向量化**
```bash
# 查看文件處理狀態
# 在 Open WebUI 中: Documents → 檢查狀態是否為 "Ready"

# 如果狀態為 "Failed"，刪除後重新上傳
```

2. **查詢用詞與文件不匹配**
```
# 嘗試使用不同的關鍵字
# 例如: "年假" vs "特休" vs "休假"
```

3. **RAG 功能未啟用**
```bash
# 在 .env 中確認
ENABLE_RAG_WEB_SEARCH=false  # 確保 RAG 不會被網路搜尋覆蓋

# 在對話設定中確認 RAG 已啟用
```

4. **Top K 設定過低**
```bash
# 在 .env 中增加檢索數量
RAG_TOP_K=10  # 從 5 增加到 10
```

---

### 問題: AI 回答不準確或產生幻覺

**解決方案**:

1. **強化系統提示詞**
```
# 在 Settings → Models 中設定更嚴格的提示詞
# 參考: docs/SYSTEM_PROMPTS.md
```

2. **調整 RAG 參數**
```bash
# 在 .env 中
CHUNK_SIZE=300        # 減少分塊大小以提高精確度
CHUNK_OVERLAP=100     # 增加重疊以保留上下文
RAG_TOP_K=3          # 減少檢索數量以降低雜訊
```

3. **改善文件品質**
- 使用清晰掃描的 PDF
- 移除格式錯亂的文件
- 確保文件內容完整

---

### 問題: 文件上傳失敗

**症狀**: 上傳文件時出現錯誤或一直顯示 "Processing"

**診斷**:

```bash
# 查看 Open WebUI 日誌
docker logs rag_open_webui | grep -i error

# 檢查檔案大小限制
docker exec rag_open_webui env | grep MAX_FILE_SIZE
```

**解決方案**:

1. **檔案過大**
```bash
# 在 docker-compose.yml 中增加大小限制
environment:
  - MAX_FILE_SIZE=52428800  # 50MB (單位: bytes)
```

2. **不支援的格式**
```
# 確認檔案格式是否支援
# 支援: PDF, TXT, MD, DOC, DOCX, XLS, XLSX
# 嘗試轉換為支援的格式
```

3. **PDF 解析失敗**
```bash
# 對於掃描版 PDF，可能需要 OCR
# 使用 OCR 工具預處理 PDF
# 或將 PDF 轉為文字檔

# 安裝 pdftotext
sudo apt-get install poppler-utils
pdftotext document.pdf output.txt
```

---

## 效能問題

### 問題: 回應速度慢

**診斷**:

```bash
# 檢查系統資源
docker stats

# 查看 CPU 和記憶體使用率
top -c

# 檢查磁碟 I/O
iostat -x 1
```

**優化方案**:

1. **啟用 GPU 加速** (如有 NVIDIA GPU)
```bash
# 參考 SETUP.md 中的 GPU 配置章節
```

2. **減少並行處理**
```bash
# 在 .env 中
OLLAMA_NUM_PARALLEL=1  # 降低並行數
```

3. **使用較小的模型**
```bash
# 下載參數量較小的模型
docker exec rag_ollama ollama pull qwen2.5:7b  # 而非 14b 或更大
```

4. **增加記憶體**
```bash
# 檢查當前記憶體
free -h

# 如果記憶體不足，考慮:
# - 增加實體記憶體
# - 增加 Swap 空間
sudo fallocate -l 8G /swapfile
sudo chmod 600 /swapfile
sudo mkswap /swapfile
sudo swapon /swapfile
```

5. **優化 RAG 參數**
```bash
# 減少檢索數量以加快速度
RAG_TOP_K=3  # 從 5 降為 3
```

---

### 問題: 記憶體不足錯誤

**症狀**:
```
Out of memory
或容器被 OOM Killer 終止
```

**解決方案**:

```bash
# 1. 檢查記憶體使用
docker stats

# 2. 限制容器記憶體使用
# 在 docker-compose.yml 中:
services:
  ollama:
    mem_limit: 8g
    mem_reservation: 4g

# 3. 使用較小的模型
# qwen2.5:7b 而非 qwen2.5:14b

# 4. 減少已載入的模型數量
OLLAMA_MAX_LOADED_MODELS=1
```

---

## 網路與連線問題

### 問題: 無法從內網訪問系統

**診斷步驟**:

```bash
# 1. 確認容器正在運行
docker ps | grep open-webui

# 2. 測試本機訪問
curl http://localhost:3000

# 3. 檢查防火牆
sudo ufw status
sudo iptables -L -n | grep 3000

# 4. 檢查埠號監聽
sudo netstat -tulpn | grep 3000
```

**解決方案**:

1. **防火牆阻擋**
```bash
# 開放埠號
sudo ufw allow 3000/tcp
```

2. **Docker 網路問題**
```bash
# 重建 Docker 網路
docker-compose down
docker network prune
docker-compose up -d
```

3. **IP 綁定問題**
```bash
# 在 docker-compose.yml 中確認埠號映射
ports:
  - "0.0.0.0:3000:8080"  # 綁定到所有介面
```

---

### 問題: Open WebUI 無法連接到 Ollama

**症狀**: 對話時出現 "Cannot connect to Ollama" 錯誤

**診斷**:

```bash
# 從 Open WebUI 容器測試連接
docker exec rag_open_webui curl http://ollama:11434/api/tags

# 檢查 Docker 網路
docker network inspect rag_network
```

**解決方案**:

```bash
# 1. 確認兩個容器在同一網路
docker network ls
docker network inspect rag_network

# 2. 重建網路
docker-compose down
docker-compose up -d

# 3. 檢查 OLLAMA_BASE_URL 設定
docker exec rag_open_webui env | grep OLLAMA_BASE_URL
# 應該是: http://ollama:11434 (使用容器名稱，不是 IP)
```

---

## 資料與備份問題

### 問題: 備份腳本執行失敗

**解決方案**:

```bash
# 給予執行權限
chmod +x scripts/backup.sh

# 在 Windows WSL 中可能需要:
bash scripts/backup.sh

# 檢查磁碟空間
df -h data/backups
```

---

### 問題: 還原後資料遺失

**診斷**:

```bash
# 檢查備份檔案完整性
tar -tzf data/backups/rag_backup_XXXXXX.tar.gz

# 查看備份資訊
tar -xzf data/backups/rag_backup_XXXXXX.tar.gz -C /tmp
cat /tmp/rag_backup_XXXXXX/backup_info.txt
```

**解決方案**:

```bash
# 如果還原失敗，手動還原
cd data/backups
tar -xzf rag_backup_XXXXXX.tar.gz

# 手動複製資料
cp -r rag_backup_XXXXXX/openwebui/* ../openwebui/
cp -r rag_backup_XXXXXX/ollama/* ../ollama/

# 重啟服務
cd ../../docker
docker-compose restart
```

---

## 進階診斷工具

### 系統健康檢查腳本

```bash
#!/bin/bash
# 建立 scripts/health-check.sh

echo "=== RAG System Health Check ==="
echo ""

# Docker
echo "[Docker]"
docker --version
docker-compose --version
echo ""

# Containers
echo "[Containers]"
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
echo ""

# Disk Space
echo "[Disk Space]"
df -h /opt/rag2
echo ""

# Memory
echo "[Memory]"
free -h
echo ""

# Ollama Models
echo "[Ollama Models]"
docker exec rag_ollama ollama list
echo ""

# Open WebUI Health
echo "[Open WebUI Health]"
docker exec rag_open_webui curl -s http://localhost:8080/health | jq .
echo ""

# Logs (last 10 lines)
echo "[Recent Errors]"
docker logs rag_ollama --tail 10 2>&1 | grep -i error
docker logs rag_open_webui --tail 10 2>&1 | grep -i error
```

---

## 獲取支援

如果以上方法都無法解決問題:

1. **收集診斷資訊**
```bash
bash scripts/status.sh > system_status.txt
docker logs rag_ollama > ollama_logs.txt
docker logs rag_open_webui > openwebui_logs.txt
```

2. **聯繫支援**
- 附上收集的日誌檔案
- 描述問題發生的步驟
- 說明已嘗試的解決方法

3. **查看官方資源**
- [Open WebUI Issues](https://github.com/open-webui/open-webui/issues)
- [Ollama GitHub](https://github.com/ollama/ollama/issues)

---

**最後更新**: 2025-11-23
**版本**: 1.0
