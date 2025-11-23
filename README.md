# RAG AI 知識助手 (RAG AI Knowledge Assistant)

內部 AI 驅動的知識助手系統，使用檢索增強生成 (RAG) 技術，讓員工能夠透過類似 ChatGPT 的介面查詢公司文件。

## 專案概述

此專案建立一個本地部署的 AI 知識助手系統，完全運行於公司內網環境，無需外部 API 呼叫，確保資料隱私與安全。

### 核心特點

- **完全本地運行**: 所有資料與運算都在內網環境，無外部 API
- **RAG 技術**: 結合文件檢索與 AI 生成，提供準確的知識查詢
- **繁體中文優化**: 使用 Qwen 2.5 模型，優異的繁體中文支援
- **ChatGPT 體驗**: Open WebUI 提供熟悉的對話介面
- **多使用者支援**: 完整的使用者認證與權限管理
- **文件格式**: 支援 PDF, Word, Excel, TXT, Markdown 等格式

## 技術堆疊

| 元件 | 技術 | 說明 |
|------|------|------|
| LLM 後端 | Ollama + Qwen 2.5 | 本地語言模型推理 |
| 向量化模型 | nomic-embed-text | 文件向量化與檢索 |
| 前端介面 | Open WebUI | 使用者互動介面 |
| 部署方式 | Docker Compose | 容器化部署 |
| 向量資料庫 | 內建 (Open WebUI) | 向量儲存與檢索 |

## 系統架構

```
使用者介面 (Open WebUI)
    ↓
RAG 引擎
    ↓
    ├─→ 向量資料庫 (文件向量)
    └─→ Ollama (LLM 模型)
```

### 工作流程

1. **知識庫建立**: 上傳公司文件 → 文件分塊 → 向量化 → 儲存至向量資料庫
2. **使用者查詢**: 員工提出問題
3. **檢索階段**: 在向量資料庫中搜尋相關文件片段
4. **生成階段**: 將問題與檢索到的文件片段傳送給 LLM
5. **回覆使用者**: LLM 基於文件內容生成答案

## 快速開始

### 前置要求

- Linux 伺服器 (推薦 Ubuntu 20.04+) 或 Windows
- Docker 與 Docker Compose
- 最小配置:
  - CPU: 8+ 核心
  - RAM: 16GB (建議 32GB)
  - 儲存: 100GB+ SSD
  - GPU: 可選但建議 (8GB+ VRAM)

### 安裝步驟

1. **克隆專案**
```bash
cd /path/to/rag2
```

2. **執行初始化**
```bash
bash scripts/init.sh
```

3. **編輯環境配置**
```bash
# 編輯 .env 檔案，設定以下重要參數:
# - WEBUI_SECRET_KEY: 使用 openssl rand -hex 32 生成
# - INTERNAL_IP: 您的內網 IP 位址
nano .env
```

4. **下載 AI 模型**
```bash
bash scripts/pull-models.sh
```
這將下載:
- Qwen 2.5 (大語言模型, ~4-7 GB)
- nomic-embed-text (向量化模型, ~274 MB)

5. **訪問系統**

開啟瀏覽器，訪問: `http://localhost:3000` 或 `http://YOUR_INTERNAL_IP:3000`

6. **建立管理員帳號**

首次訪問時，註冊第一個使用者帳號，該帳號將自動成為管理員。

## 常用指令

```bash
# 啟動服務
bash scripts/start.sh

# 停止服務
bash scripts/stop.sh

# 查看服務狀態
bash scripts/status.sh

# 查看日誌
bash scripts/logs.sh

# 備份資料
bash scripts/backup.sh

# 還原資料
bash scripts/restore.sh [備份名稱]
```

## 目錄結構

```
rag2/
├── docker/                    # Docker 配置
│   └── docker-compose.yml    # Docker Compose 配置檔
├── scripts/                   # 自動化腳本
│   ├── init.sh               # 初始化腳本
│   ├── pull-models.sh        # 模型下載腳本
│   ├── start.sh              # 啟動服務
│   ├── stop.sh               # 停止服務
│   ├── status.sh             # 狀態查詢
│   ├── backup.sh             # 資料備份
│   ├── restore.sh            # 資料還原
│   └── logs.sh               # 日誌查看
├── config/                    # 配置檔案
│   └── openwebui/            # Open WebUI 配置
├── data/                      # 資料目錄
│   ├── ollama/               # Ollama 模型資料
│   ├── openwebui/            # Open WebUI 資料庫
│   └── backups/              # 備份檔案
├── docs/                      # 文件
│   ├── SETUP.md              # 安裝指南
│   ├── USER_GUIDE.md         # 使用者手冊
│   └── TROUBLESHOOTING.md    # 疑難排解
├── logs/                      # 日誌檔案
├── .env                       # 環境變數 (需自行配置)
├── .env.example              # 環境變數範例
├── README.md                 # 本檔案
├── 0000-spec.md              # 產品需求文件
└── idea.md                   # 專案構想

```

## 詳細文件

- [安裝與部署指南](docs/SETUP.md) - 詳細的安裝步驟與配置說明
- [使用者操作手冊](docs/USER_GUIDE.md) - 如何使用系統、上傳文件、查詢知識
- [系統提示詞設定](docs/SYSTEM_PROMPTS.md) - 防止幻覺的提示詞範本
- [疑難排解](docs/TROUBLESHOOTING.md) - 常見問題與解決方案
- [產品需求文件](0000-spec.md) - 完整的 PRD 與實施計劃

## 重要注意事項

### 防止 AI 幻覺

LLM 可能會生成不存在於文件中的內容 (幻覺)。為了最小化此問題:

1. 在 Open WebUI 設定中配置**系統提示詞** (System Prompt)
2. 使用推薦的提示詞範本 (參見 [SYSTEM_PROMPTS.md](docs/SYSTEM_PROMPTS.md))
3. 要求 AI 在回答時引用來源文件
4. 教育使用者驗證重要資訊

### 資料品質

回答品質高度依賴文件品質:
- 避免使用掃描品質差的 PDF
- 確保文件格式整齊
- 定期更新過時文件
- 移除不相關或錯誤資料

### 安全性

- 系統設計為內網使用，不應暴露於公網
- 定期備份資料
- 定期更改 WEBUI_SECRET_KEY
- 監控使用者活動日誌

## 系統監控

查看服務健康狀態:

```bash
bash scripts/status.sh
```

查看即時日誌:

```bash
bash scripts/logs.sh
```

## 備份與還原

### 備份

```bash
bash scripts/backup.sh
```

備份包含:
- Open WebUI 資料庫 (對話歷史、使用者資料)
- 知識庫文件向量
- Ollama 模型
- 配置檔案

### 還原

```bash
# 列出可用備份
ls -lh data/backups/

# 還原指定備份
bash scripts/restore.sh rag_backup_20250123_143000
```

## 效能調校

在 `.env` 檔案中調整以下參數:

```bash
# 文件分塊大小 (200-500 建議)
CHUNK_SIZE=500

# 分塊重疊 (提高上下文連貫性)
CHUNK_OVERLAP=50

# 檢索文件片段數量 (3-10 建議)
RAG_TOP_K=5

# Ollama 並行處理數
OLLAMA_NUM_PARALLEL=2
```

## 未來改進方向

- 文件層級權限控制
- 多語言支援 (英文)
- 分析儀表板 (使用統計、熱門查詢)
- 與現有系統整合
- 行動裝置支援

## 問題回報

如遇到問題，請:

1. 查看 [疑難排解文件](docs/TROUBLESHOOTING.md)
2. 檢查日誌: `bash scripts/logs.sh`
3. 確認服務狀態: `bash scripts/status.sh`
4. 聯繫系統管理員

## 授權

內部專案，僅供公司內部使用。

## 參考資源

- [Ollama 官方文件](https://ollama.ai)
- [Open WebUI GitHub](https://github.com/open-webui/open-webui)
- [Qwen 2.5 模型](https://ollama.ai/library/qwen2.5)
- [產品需求文件](0000-spec.md)

---

**版本**: 1.0
**最後更新**: 2025-11-23
**狀態**: Production Ready
