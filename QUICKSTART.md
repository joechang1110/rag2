# 快速開始指南 (Quick Start Guide)

5 分鐘啟動 RAG AI 知識助手系統！

## 前置需求

- Ubuntu 20.04+ 或 Windows WSL2
- Docker 20.10+
- Docker Compose 2.0+
- 16GB+ RAM
- 100GB+ 可用儲存空間

---

## 步驟 1: 環境準備

### 安裝 Docker (Ubuntu)

```bash
# 安裝 Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh

# 將使用者加入 docker 群組
sudo usermod -aG docker $USER
newgrp docker

# 驗證
docker --version
docker-compose --version
```

---

## 步驟 2: 配置環境

```bash
# 進入專案目錄
cd /mnt/d/phpstudy_pro/WWW/rag2

# 編輯環境變數
nano .env

# 必須修改以下項目:
# 1. WEBUI_SECRET_KEY - 生成隨機金鑰:
openssl rand -hex 32

# 2. INTERNAL_IP - 設定為您的伺服器 IP:
# 例如: INTERNAL_IP=192.168.1.100
```

---

## 步驟 3: 初始化系統

```bash
# 執行初始化腳本
bash scripts/init.sh
```

這會:
- 檢查 Docker 安裝
- 建立必要目錄
- 啟動 Docker 容器
- 驗證服務健康

**預期時間**: 2-3 分鐘

---

## 步驟 4: 下載 AI 模型

```bash
# 下載 Qwen 2.5 與 Embedding 模型
bash scripts/pull-models.sh
```

這會下載:
- Qwen 2.5 語言模型 (~4-7 GB)
- nomic-embed-text 向量化模型 (~274 MB)

**預期時間**: 15-45 分鐘 (取決於網路速度)

**提示**: 可以在下載時繼續進行步驟 5

---

## 步驟 5: 驗證系統

```bash
# 檢查系統狀態
bash scripts/health-check.sh
```

確認所有項目顯示 ✓ (綠色勾選)

---

## 步驟 6: 訪問系統

1. 開啟瀏覽器
2. 訪問: `http://localhost:3000` 或 `http://YOUR_IP:3000`
3. 點擊 "Sign up" 註冊
4. 填寫資訊建立管理員帳號
5. 登入系統

---

## 步驟 7: 配置系統提示詞

1. 點擊右上角頭像 → Settings
2. 進入 Models 標籤
3. 選擇 "qwen2.5:latest"
4. 在 System Prompt 欄位貼上:

```
你是公司內部的 AI 知識助手。你的任務是根據提供的參考文件回答員工的問題。

重要規則:
1. 只能根據參考文件的內容回答問題
2. 如果參考文件中沒有相關資訊，請明確回答「我在提供的文件中找不到相關資訊」
3. 不要編造或推測文件中未提及的內容
4. 在回答時，盡可能引用或標註資訊來源
5. 使用繁體中文回答
6. 保持專業、友善的語氣

如果不確定答案，請誠實告知，不要猜測。
```

5. 點擊 Save

---

## 步驟 8: 上傳測試文件

1. 點擊左側 "Documents" 圖示
2. 點擊 "Upload Files"
3. 上傳一份測試 PDF 或 TXT 檔案
4. 等待處理完成 (狀態變為 "Ready")

---

## 步驟 9: 測試查詢

1. 開始新對話 (New Chat)
2. 確保選擇 "qwen2.5:latest" 模型
3. 輸入與上傳文件相關的問題
4. 驗證 AI 回答是否基於文件內容

---

## 步驟 10: 關閉公開註冊 (建議)

建立管理員帳號後:

```bash
# 編輯 .env
nano .env

# 將 ENABLE_SIGNUP 改為 false
ENABLE_SIGNUP=false

# 重啟服務
bash scripts/stop.sh
bash scripts/start.sh
```

---

## 🎉 完成！

您的 RAG AI 知識助手已經就緒！

### 下一步

- 閱讀 [使用者手冊](docs/USER_GUIDE.md) 了解更多功能
- 參考 [系統提示詞範本](docs/SYSTEM_PROMPTS.md) 優化 AI 行為
- 查看 [監控指南](config/monitoring.md) 設定監控

### 常用指令

```bash
# 啟動服務
bash scripts/start.sh

# 停止服務
bash scripts/stop.sh

# 查看狀態
bash scripts/status.sh

# 查看日誌
bash scripts/logs.sh

# 備份資料
bash scripts/backup.sh

# 健康檢查
bash scripts/health-check.sh
```

---

## 疑難排解

### 問題: 容器無法啟動

```bash
# 查看日誌
docker logs rag_ollama
docker logs rag_open_webui

# 重啟容器
bash scripts/stop.sh
bash scripts/start.sh
```

### 問題: 模型下載失敗

```bash
# 檢查網路連線
ping ollama.ai

# 手動下載
docker exec -it rag_ollama ollama pull qwen2.5:latest
```

### 問題: 無法訪問網頁

```bash
# 檢查防火牆
sudo ufw status
sudo ufw allow 3000/tcp

# 檢查埠號
sudo netstat -tulpn | grep 3000
```

更多問題請參考 [疑難排解文件](docs/TROUBLESHOOTING.md)

---

## 獲取協助

- 詳細文件: [README.md](README.md)
- 安裝指南: [docs/SETUP.md](docs/SETUP.md)
- 疑難排解: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)
- 實施報告: [IMPLEMENTATION_REPORT.md](IMPLEMENTATION_REPORT.md)

---

**版本**: 1.0
**更新日期**: 2025-11-23
