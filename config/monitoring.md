# 系統監控指南 (Monitoring Guide)

本文件說明 RAG AI 知識助手系統的監控機制與最佳實踐。

## 內建監控工具

### 1. 健康檢查腳本

執行完整的系統健康檢查:

```bash
bash scripts/health-check.sh
```

此腳本檢查:
- Docker 與 Docker Compose 安裝狀態
- 容器運行狀態
- 服務健康狀態 (API 回應)
- AI 模型安裝狀況
- 系統資源使用 (記憶體、磁碟)
- 資料目錄完整性
- 網路連線
- 錯誤日誌

### 2. 服務狀態查詢

快速查看服務狀態:

```bash
bash scripts/status.sh
```

### 3. 日誌查看

即時查看服務日誌:

```bash
bash scripts/logs.sh
```

## 關鍵指標監控

### CPU 使用率

```bash
# 即時監控
docker stats --no-stream

# 持續監控
docker stats

# 只監控 RAG 相關容器
docker stats rag_ollama rag_open_webui
```

**正常範圍**:
- 待機: 0-10%
- 處理查詢: 30-80%
- 模型載入: 可能達到 100% (短暫)

**警告閾值**: 持續 > 90%

### 記憶體使用

```bash
# 系統總記憶體
free -h

# 容器記憶體使用
docker stats --no-stream --format "table {{.Name}}\t{{.MemUsage}}\t{{.MemPerc}}"
```

**正常範圍**:
- Ollama: 4-8 GB (取決於模型大小)
- Open WebUI: 500MB - 2GB

**警告閾值**:
- 系統總記憶體使用 > 85%
- Ollama 容器 > 12GB

### 磁碟空間

```bash
# 檢查專案目錄
df -h /opt/rag2

# 檢查資料目錄大小
du -sh /opt/rag2/data/*
```

**重要目錄**:
- `/data/ollama`: 模型儲存 (7-15 GB)
- `/data/openwebui`: 資料庫與上傳文件 (視使用情況)
- `/data/backups`: 備份檔案 (建議保留 30 天)

**警告閾值**:
- 總使用 > 80%
- 可用空間 < 10GB

### 網路連線

```bash
# 檢查埠號監聽
sudo netstat -tulpn | grep -E '(3000|11434)'

# 測試服務連線
curl -I http://localhost:3000
curl http://localhost:11434/api/tags
```

## 效能監控

### 查詢回應時間

在 Open WebUI 中觀察:
- 正常查詢: 3-8 秒
- 複雜查詢: 8-15 秒
- 長文件: 可能 > 20 秒

如果持續 > 30 秒，需要調查。

### 文件處理時間

上傳文件後的處理時間:
- 小文件 (< 1MB): 10-30 秒
- 中型文件 (1-10MB): 30-120 秒
- 大文件 (> 10MB): 可能數分鐘

### 模型載入時間

第一次使用模型時的載入時間:
- 無 GPU: 30-60 秒
- 有 GPU: 10-20 秒

## 自動化監控

### Cron 定時檢查

設定每小時自動健康檢查:

```bash
# 編輯 crontab
crontab -e

# 添加以下行 (每小時執行一次)
0 * * * * /opt/rag2/scripts/health-check.sh >> /opt/rag2/logs/health-check.log 2>&1

# 每天凌晨 2 點備份
0 2 * * * /opt/rag2/scripts/backup.sh >> /opt/rag2/logs/backup.log 2>&1
```

### 監控腳本範例

建立簡單的監控腳本 `/opt/rag2/scripts/monitor.sh`:

```bash
#!/bin/bash

# 設定閾值
MEM_THRESHOLD=85
DISK_THRESHOLD=80

# 檢查記憶體
MEM_USAGE=$(free | awk '/^Mem:/ {printf "%.0f", $3/$2 * 100}')
if [ "$MEM_USAGE" -gt "$MEM_THRESHOLD" ]; then
    echo "警告: 記憶體使用率 ${MEM_USAGE}% 超過閾值 ${MEM_THRESHOLD}%"
    # 可以發送通知
fi

# 檢查磁碟
DISK_USAGE=$(df -h /opt/rag2 | awk 'NR==2 {print $5}' | sed 's/%//')
if [ "$DISK_USAGE" -gt "$DISK_THRESHOLD" ]; then
    echo "警告: 磁碟使用率 ${DISK_USAGE}% 超過閾值 ${DISK_THRESHOLD}%"
    # 可以發送通知
fi

# 檢查容器狀態
if ! docker ps | grep -q rag_ollama; then
    echo "嚴重: Ollama 容器未運行"
    # 嘗試重啟
    cd /opt/rag2/docker && docker-compose restart ollama
fi

if ! docker ps | grep -q rag_open_webui; then
    echo "嚴重: Open WebUI 容器未運行"
    # 嘗試重啟
    cd /opt/rag2/docker && docker-compose restart open-webui
fi
```

## 日誌管理

### 日誌位置

- **Docker 容器日誌**: `docker logs rag_ollama` / `docker logs rag_open_webui`
- **系統日誌**: `/opt/rag2/logs/`
- **健康檢查日誌**: `/opt/rag2/logs/health-check.log`
- **備份日誌**: `/opt/rag2/logs/backup.log`

### 日誌輪替

防止日誌檔案過大，設定日誌輪替:

建立 `/etc/logrotate.d/rag-ai`:

```
/opt/rag2/logs/*.log {
    daily
    rotate 30
    compress
    delaycompress
    notifempty
    missingok
    create 644 root root
}
```

### 查看重要日誌

```bash
# 最近的錯誤
docker logs rag_ollama --tail 100 | grep -i error
docker logs rag_open_webui --tail 100 | grep -i error

# 即時追蹤
docker logs -f rag_ollama
docker logs -f rag_open_webui

# 特定時間範圍
docker logs rag_ollama --since 1h
docker logs rag_ollama --since "2025-01-23T10:00:00"
```

## 告警與通知

### Email 通知範例

安裝 mailutils:

```bash
sudo apt-get install mailutils
```

修改監控腳本加入 Email 通知:

```bash
send_alert() {
    local subject="$1"
    local message="$2"
    echo "$message" | mail -s "$subject" admin@company.com
}

# 在檢測到問題時呼叫
if [ "$MEM_USAGE" -gt 90 ]; then
    send_alert "RAG AI 記憶體告警" "記憶體使用率: ${MEM_USAGE}%"
fi
```

### Webhook 通知 (Slack/Teams)

```bash
send_slack_alert() {
    local message="$1"
    local webhook_url="YOUR_WEBHOOK_URL"

    curl -X POST -H 'Content-type: application/json' \
        --data "{\"text\":\"$message\"}" \
        "$webhook_url"
}
```

## 效能優化監控

### 識別瓶頸

1. **CPU 瓶頸**
```bash
# 查看 CPU 使用
top -c

# 如果 Ollama 持續高 CPU
# 考慮: 啟用 GPU、減少並行數、使用較小模型
```

2. **記憶體瓶頸**
```bash
# 查看記憶體使用詳情
docker stats --no-stream

# 如果記憶體不足
# 考慮: 增加實體記憶體、限制模型大小、減少並行
```

3. **磁碟 I/O 瓶頸**
```bash
# 安裝 iotop
sudo apt-get install iotop

# 查看磁碟 I/O
sudo iotop -o

# 如果 I/O 高
# 考慮: 使用 SSD、優化資料庫、減少日誌頻率
```

### 效能基準

建立效能基準以便比較:

```bash
# 記錄正常運行時的指標
echo "=== Performance Baseline $(date) ===" >> baseline.txt
docker stats --no-stream >> baseline.txt
free -h >> baseline.txt
df -h /opt/rag2 >> baseline.txt
```

## 容量規劃

### 使用者數量估算

- 10 個並行使用者: 16GB RAM, 4 核 CPU
- 50 個並行使用者: 32GB RAM, 8 核 CPU
- 100+ 並行使用者: 64GB+ RAM, 16+ 核 CPU, 建議 GPU

### 儲存空間估算

- 基礎安裝: 10 GB
- Ollama 模型: 7-15 GB
- 每 1000 份文件 (~100MB): 約 500MB (向量資料)
- 備份空間: 實際使用空間 × 備份數量

### 擴展計劃

當達到以下閾值時考慮擴展:
- CPU 平均使用 > 70%
- 記憶體平均使用 > 80%
- 磁碟使用 > 75%
- 查詢回應時間持續 > 15 秒

## 維護檢查清單

### 每日檢查
- [ ] 容器運行狀態
- [ ] 服務可訪問性
- [ ] 磁碟空間

### 每週檢查
- [ ] 完整健康檢查
- [ ] 日誌檢查
- [ ] 備份驗證
- [ ] 效能指標回顧

### 每月檢查
- [ ] 系統更新
- [ ] 清理舊備份
- [ ] 容量規劃檢視
- [ ] 使用者反饋檢視

## 進階監控工具 (可選)

### Prometheus + Grafana

如需更專業的監控,可以整合 Prometheus:

1. 安裝 cAdvisor 監控 Docker 容器
2. 設定 Prometheus 收集指標
3. 使用 Grafana 視覺化

### ELK Stack

用於集中式日誌管理:

1. Elasticsearch: 儲存日誌
2. Logstash: 處理日誌
3. Kibana: 視覺化與查詢

**注意**: 這些工具需要額外資源,適合大規模部署。

---

**最後更新**: 2025-11-23
**維護者**: 技術團隊
