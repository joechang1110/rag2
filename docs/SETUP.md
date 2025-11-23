# 安裝與部署指南 (Setup Guide)

本文件提供 RAG AI 知識助手系統的詳細安裝與部署步驟。

## 目錄

1. [系統需求](#系統需求)
2. [環境準備](#環境準備)
3. [安裝步驟](#安裝步驟)
4. [網路配置](#網路配置)
5. [初始設定](#初始設定)
6. [驗證部署](#驗證部署)

---

## 系統需求

### 硬體需求

#### 最低配置
- **CPU**: 8+ 核心
- **RAM**: 16GB
- **儲存**: 100GB+ SSD
- **GPU**: 可選 (無 GPU 也可運行，但速度較慢)
- **網路**: 內網連線

#### 建議配置 (生產環境)
- **CPU**: 16+ 核心
- **RAM**: 64GB
- **儲存**: 500GB+ NVMe SSD
- **GPU**: NVIDIA GPU 16GB+ VRAM (如 RTX 4090, A4000)
- **網路**: 千兆網路

### 軟體需求

- **作業系統**:
  - Linux: Ubuntu 20.04+ (推薦)
  - Windows: Windows 10/11 Pro with WSL2
  - macOS: 不建議 (效能較差)

- **Docker**:
  - Docker Engine 20.10+
  - Docker Compose 2.0+

- **其他**:
  - curl
  - git
  - openssl (用於生成安全金鑰)

---

## 環境準備

### 1. 安裝 Docker

#### Ubuntu/Debian

```bash
# 更新套件索引
sudo apt-get update

# 安裝必要套件
sudo apt-get install -y \
    ca-certificates \
    curl \
    gnupg \
    lsb-release

# 添加 Docker 官方 GPG key
sudo mkdir -p /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg

# 設定 Docker repository
echo \
  "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
  $(lsb_release -cs) stable" | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

# 安裝 Docker Engine
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

# 將當前使用者加入 docker 群組 (避免每次都要 sudo)
sudo usermod -aG docker $USER
newgrp docker

# 驗證安裝
docker --version
docker compose version
```

#### Windows (WSL2)

1. 安裝 [Docker Desktop for Windows](https://www.docker.com/products/docker-desktop)
2. 啟用 WSL2 整合
3. 在 WSL2 Ubuntu 中執行後續步驟

### 2. GPU 支援 (可選)

如果您有 NVIDIA GPU 並希望加速推理:

```bash
# 安裝 NVIDIA Container Toolkit
distribution=$(. /etc/os-release;echo $ID$VERSION_ID)
curl -s -L https://nvidia.github.io/nvidia-docker/gpgkey | sudo apt-key add -
curl -s -L https://nvidia.github.io/nvidia-docker/$distribution/nvidia-docker.list | sudo tee /etc/apt/sources.list.d/nvidia-docker.list

sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit

# 重啟 Docker
sudo systemctl restart docker

# 驗證 GPU 可用性
docker run --rm --gpus all nvidia/cuda:11.8.0-base-ubuntu22.04 nvidia-smi
```

然後在 `docker/docker-compose.yml` 中取消註解 GPU 相關配置。

---

## 安裝步驟

### Phase 1: 基礎設定

#### 1. 準備專案目錄

```bash
# 假設專案位於 /opt/rag2
cd /opt/rag2

# 如果是從 git 克隆，確保有完整檔案
ls -la
```

#### 2. 配置環境變數

```bash
# 複製環境變數範本
cp .env.example .env

# 生成安全金鑰
openssl rand -hex 32

# 編輯 .env 檔案
nano .env
```

**重要配置項目**:

```bash
# 安全金鑰 (替換為上一步生成的金鑰)
WEBUI_SECRET_KEY=your-generated-secret-key-here

# 內網 IP 位址 (替換為您伺服器的實際 IP)
INTERNAL_IP=192.168.1.100

# HTTP 埠號 (預設 3000，可自訂)
HTTP_PORT=3000
```

#### 3. 執行初始化腳本

```bash
# 給予腳本執行權限 (Linux)
chmod +x scripts/*.sh

# 執行初始化
bash scripts/init.sh
```

初始化腳本會:
- 檢查 Docker 與 Docker Compose 安裝
- 建立必要目錄
- 啟動 Docker 容器
- 驗證服務健康狀態

### Phase 2: 模型下載

```bash
# 下載 AI 模型 (這是最耗時的步驟)
bash scripts/pull-models.sh
```

此步驟會下載:
1. **Qwen 2.5** (大語言模型): 約 4-7 GB，需要 10-30 分鐘
2. **nomic-embed-text** (向量化模型): 約 274 MB，需要 3-5 分鐘

下載時間取決於網路速度。

### Phase 3: 驗證安裝

```bash
# 查看服務狀態
bash scripts/status.sh
```

預期輸出應顯示:
- ✓ Ollama 服務運行正常
- ✓ Open WebUI 服務運行正常
- 已安裝的模型列表

---

## 網路配置

### 1. 防火牆設定

確保以下埠號可被內網訪問:

```bash
# Ubuntu/Debian (使用 ufw)
sudo ufw allow 3000/tcp
sudo ufw allow 11434/tcp

# CentOS/RHEL (使用 firewalld)
sudo firewall-cmd --permanent --add-port=3000/tcp
sudo firewall-cmd --permanent --add-port=11434/tcp
sudo firewall-cmd --reload
```

### 2. 埠號說明

- **3000**: Open WebUI 網頁介面 (對員工開放)
- **11434**: Ollama API (僅 Docker 內部使用，可選擇性開放)

### 3. 內網訪問設定

#### 獲取伺服器 IP

```bash
# Linux
ip addr show | grep "inet " | grep -v 127.0.0.1

# 或
hostname -I
```

#### 更新 .env 配置

```bash
# 在 .env 中設定實際 IP
INTERNAL_IP=192.168.1.100  # 替換為實際 IP
```

#### 重啟服務使配置生效

```bash
bash scripts/stop.sh
bash scripts/start.sh
```

### 4. 測試訪問

在內網中的任意電腦上開啟瀏覽器:

```
http://192.168.1.100:3000
```

應該會看到 Open WebUI 登入畫面。

---

## 初始設定

### 1. 建立管理員帳號

首次訪問 Open WebUI:

1. 點擊 "Sign up" (註冊)
2. 填寫資訊:
   - Name: 管理員名稱
   - Email: admin@company.com
   - Password: 設定強密碼
3. 第一個註冊的使用者自動成為管理員

### 2. 關閉公開註冊 (建議)

建立管理員帳號後，建議關閉公開註冊:

```bash
# 編輯 .env
nano .env

# 將 ENABLE_SIGNUP 改為 false
ENABLE_SIGNUP=false

# 重啟服務
bash scripts/stop.sh
bash scripts/start.sh
```

之後只有管理員可以邀請新使用者。

### 3. 配置系統提示詞

登入後，進入設定頁面:

1. 點擊右上角個人圖示 → Settings
2. 進入 "Models" 標籤
3. 選擇 "qwen2.5:latest"
4. 在 "System Prompt" 欄位輸入:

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

詳細的提示詞範本請參考 [SYSTEM_PROMPTS.md](SYSTEM_PROMPTS.md)

### 4. 設定 RAG 參數

在 Settings → Documents 中設定:

- **Query Settings**:
  - Top K: 5 (檢索前 5 個最相關片段)
  - Chunk Size: 500 (每個文件片段的字數)
  - Chunk Overlap: 50 (片段之間的重疊)

- **Embedding Model**:
  - 選擇 "nomic-embed-text"

---

## 驗證部署

### 1. 功能檢查清單

- [ ] 可以訪問 Open WebUI 介面
- [ ] 可以建立管理員帳號
- [ ] 可以登入系統
- [ ] Qwen 2.5 模型可用 (在對話中選擇)
- [ ] 可以上傳測試文件 (PDF/TXT)
- [ ] 可以查詢上傳的文件內容
- [ ] 系統提示詞生效 (AI 拒絕回答文件外的問題)

### 2. 測試上傳文件

1. 登入 Open WebUI
2. 點擊左側 "Documents" 或文件圖示
3. 點擊 "Upload Files"
4. 上傳一個測試 PDF 或 TXT 檔案
5. 等待處理完成 (會顯示進度)

### 3. 測試 RAG 查詢

1. 開始新對話
2. 確保選擇 "qwen2.5:latest" 模型
3. 在對話框中輸入與上傳文件相關的問題
4. 驗證 AI 回答是否基於文件內容
5. 嘗試詢問文件中不存在的內容，驗證 AI 是否拒絕回答

### 4. 效能驗證

```bash
# 查看資源使用情況
docker stats

# 查看模型載入狀態
docker exec rag_ollama ollama list

# 查看日誌是否有錯誤
bash scripts/logs.sh
```

---

## 進階配置

### 使用 GPU 加速

如果已安裝 NVIDIA Container Toolkit:

1. 編輯 `docker/docker-compose.yml`
2. 取消註解 ollama 服務中的 GPU 配置:

```yaml
deploy:
  resources:
    reservations:
      devices:
        - driver: nvidia
          count: 1
          capabilities: [gpu]
```

3. 重啟服務:

```bash
bash scripts/stop.sh
bash scripts/start.sh
```

### 自訂埠號

在 `.env` 中修改:

```bash
HTTP_PORT=8080  # 將 3000 改為 8080
```

同時更新 `docker/docker-compose.yml` 中的 ports 映射:

```yaml
ports:
  - "8080:8080"  # 從 3000:8080 改為 8080:8080
```

### 效能調校

根據伺服器規格調整 `.env`:

```bash
# 高記憶體伺服器
OLLAMA_MAX_LOADED_MODELS=3
OLLAMA_NUM_PARALLEL=4

# 低記憶體伺服器
OLLAMA_MAX_LOADED_MODELS=1
OLLAMA_NUM_PARALLEL=1
```

---

## 疑難排解

如遇到問題，請參考 [TROUBLESHOOTING.md](TROUBLESHOOTING.md)

常見問題:
- 容器無法啟動
- 模型下載失敗
- 無法訪問網頁介面
- RAG 查詢不準確

---

## 下一步

安裝完成後，請參考:

1. [使用者操作手冊](USER_GUIDE.md) - 學習如何使用系統
2. [系統提示詞設定](SYSTEM_PROMPTS.md) - 優化 AI 回答品質
3. [產品需求文件](../0000-spec.md) - 了解完整功能規劃

---

**Phase 完成檢查**:
- ✓ Phase 1: 基礎架構設定完成
- ✓ Phase 2: UI 系統部署完成
- ⧗ Phase 3: 知識庫建立 (下一階段)

現在系統已準備好進入 Phase 3: 知識庫填充階段！
