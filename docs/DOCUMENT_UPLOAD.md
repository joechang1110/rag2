# 文件上傳與向量化指南 (Document Upload & Vectorization Guide)

## 📖 目錄

1. [向量化流程說明](#向量化流程說明)
2. [文件上傳方式](#文件上傳方式)
3. [文件準備最佳實踐](#文件準備最佳實踐)
4. [知識庫管理](#知識庫管理)
5. [批次上傳方法](#批次上傳方法)
6. [常見問題](#常見問題)

---

## 向量化流程說明

### 自動向量化機制

**Open WebUI 內建完整的 RAG 向量化功能**，無需手動轉換！

```
文件上傳 (透過 Web UI)
    ↓
自動文件解析 (PDF/Word/Excel/TXT/MD)
    ↓
智能切塊 Chunking
├─ 區塊大小: 500 tokens (可調整)
└─ 重疊大小: 50 tokens (保持上下文連貫)
    ↓
向量化 Embedding
└─ 使用模型: nomic-embed-text
    ↓
存入向量資料庫 (Vector Database)
└─ 儲存位置: ./data/vector_db/
    ↓
✅ 完成！可立即查詢
```

### 系統配置參數

這些參數已在 `.env` 檔案中配置：

```bash
# RAG 向量化參數
CHUNK_SIZE=500              # 每個文件區塊的大小
CHUNK_OVERLAP=50            # 區塊間重疊的 token 數量
RAG_TOP_K=5                 # 檢索時返回最相關的 5 個區塊
EMBEDDING_MODEL=nomic-embed-text  # 向量化模型
```

---

## 文件上傳方式

### 方式一：透過 Web UI 上傳 (推薦)

#### 步驟 1: 訪問系統

```bash
# 在瀏覽器中開啟
http://YOUR_IP:3000
# 例如: http://192.168.1.100:3000
```

#### 步驟 2: 登入系統

- 使用您的帳號密碼登入
- 首次使用需要先註冊帳號

#### 步驟 3: 進入知識庫管理

有兩種方式上傳文件：

**選項 A: 建立專屬知識庫 (Knowledge Base)**

1. 點擊左側選單 **"Workspace" → "Knowledge"**
2. 點擊 **"+ Create Knowledge Base"**
3. 輸入知識庫名稱，例如：
   - "人事規章" (HR Policies)
   - "技術文件" (Technical Documentation)
   - "財務流程" (Finance Procedures)
4. 點擊 **"Upload Files"** 或直接拖曳文件到視窗
5. 選擇文件（支援多選）
6. 系統自動開始處理：
   ```
   📄 解析文件內容 → ✂️ 切塊 → 🧮 向量化 → ✅ 完成
   ```

**選項 B: 在對話中直接上傳**

1. 開啟新對話 (New Chat)
2. 點擊輸入框旁的 **📎 附加檔案** 圖示
3. 選擇文件上傳
4. 系統自動處理後，即可針對該文件提問

#### 步驟 4: 驗證上傳成功

上傳完成後，您會看到：
- ✅ 綠色勾選標記
- 文件名稱顯示在知識庫列表中
- 狀態: "Ready" 或 "已就緒"

#### 步驟 5: 測試查詢

嘗試提問測試：
```
請問我們公司的年假有幾天？
我們的報銷流程是什麼？
如何設定開發環境？
```

---

### 方式二：使用 API 批次上傳

適合需要上傳大量文件的情況。

#### 使用 API 上傳腳本

```bash
# 執行批次上傳腳本
bash scripts/bulk-upload-documents.sh /path/to/documents/folder
```

詳見下方「批次上傳方法」章節。

---

## 文件準備最佳實踐

### 支援的文件格式

✅ **完全支援**：
- PDF (.pdf) - 文字型 PDF，非掃描版
- Word (.docx, .doc)
- Excel (.xlsx, .xls)
- 純文字 (.txt)
- Markdown (.md)
- CSV (.csv)

⚠️ **部分支援**：
- 掃描式 PDF - 需要 OCR 處理，準確度較低
- 圖片中的文字 - 需要 OCR，建議轉換成文字

❌ **不支援**：
- 影片檔案 (.mp4, .avi)
- 音訊檔案 (.mp3, .wav)
- 加密的 PDF
- 損壞的檔案

### 文件品質要求

**高品質文件特徵**：
- ✅ 文字清晰可選取（非掃描圖片）
- ✅ 格式一致（統一的標題、段落格式）
- ✅ 內容結構化（有明確章節、條目）
- ✅ 文件是最新版本
- ✅ 檔案大小合理（建議 < 50MB）

**應避免的文件**：
- ❌ 低解析度掃描檔
- ❌ 格式混亂（多種字型、顏色、大小不一）
- ❌ 內容過時或錯誤
- ❌ 過大的檔案（> 100MB）
- ❌ 包含大量圖表但文字說明不足

### 文件組織建議

**推薦的目錄結構**（準備階段）：

```
company_documents/
├── HR/                          # 人事相關
│   ├── 員工手冊.pdf
│   ├── 休假規定.docx
│   └── 薪資福利說明.pdf
│
├── Finance/                     # 財務相關
│   ├── 報銷流程.pdf
│   ├── 預算編列指南.docx
│   └── 採購規範.pdf
│
├── IT/                          # 技術文件
│   ├── 開發環境設定.md
│   ├── API文件.pdf
│   └── 系統架構說明.docx
│
├── Operations/                  # 營運流程
│   ├── SOP_客戶服務.pdf
│   ├── SOP_產品出貨.pdf
│   └── 品質管理.docx
│
└── Training/                    # 教育訓練
    ├── 新人訓練手冊.pdf
    ├── 產品知識.pptx
    └── 安全規範.pdf
```

### 文件命名規範

**建議命名方式**：
```
[類別]_[主題]_[版本]_[日期].副檔名

範例：
HR_員工手冊_v2.0_20250101.pdf
IT_API文件_v1.5_20241215.md
Finance_報銷流程_v3.0_20250110.docx
```

**命名原則**：
- 使用有意義的名稱（避免 "文件1.pdf"）
- 包含版本號
- 包含日期（方便識別最新版）
- 避免特殊符號（`/`, `\`, `:`, `*`, `?`, `"`, `<`, `>`, `|`）

---

## 知識庫管理

### 建立多個知識庫

**為什麼要分類？**
- 提高搜尋準確度
- 不同部門使用不同知識庫
- 便於管理和更新

**範例知識庫分類**：

| 知識庫名稱 | 用途 | 包含文件 |
|-----------|------|----------|
| HR_人事規章 | 員工查詢人事相關問題 | 員工手冊、休假規定、福利說明 |
| IT_技術文件 | 技術團隊查詢開發資訊 | API文件、架構說明、開發指南 |
| Finance_財務流程 | 財務相關查詢 | 報銷流程、預算規範、採購指南 |
| Customer_Service | 客服團隊使用 | 客服SOP、產品FAQ、問題處理 |

### 在對話中指定知識庫

上傳文件到知識庫後，在對話中使用：

1. 開啟新對話
2. 點擊 **"+ Models"** 或模型選擇區
3. 在 **"Knowledge"** 區塊選擇要使用的知識庫
4. 選擇後，AI 只會從該知識庫中檢索資訊

### 更新文件

當文件有新版本時：

**方式 1: 刪除舊版，上傳新版**
1. 進入 Knowledge Base
2. 找到舊版文件
3. 點擊 **刪除** (Delete)
4. 上傳新版文件

**方式 2: 保留版本歷史**
- 以不同名稱上傳（例如：`員工手冊_v2.0.pdf`, `員工手冊_v3.0.pdf`）
- 建議定期清理舊版本

### 刪除文件

1. 進入 **Workspace → Knowledge**
2. 選擇知識庫
3. 找到要刪除的文件
4. 點擊 **🗑️ 刪除**
5. 確認刪除

⚠️ **注意**: 刪除後無法復原，確保有備份！

---

## 批次上傳方法

### 使用批次上傳腳本

我們提供了批次上傳腳本，方便一次上傳大量文件。

#### 準備工作

```bash
# 1. 建立文件目錄
mkdir -p /path/to/company_documents

# 2. 將所有文件放入該目錄（可包含子目錄）
# 例如：
/path/to/company_documents/
├── HR/
│   ├── file1.pdf
│   └── file2.docx
└── IT/
    └── file3.md
```

#### 執行批次上傳

```bash
# 基本用法
bash scripts/bulk-upload-documents.sh /path/to/company_documents

# 指定知識庫名稱
bash scripts/bulk-upload-documents.sh /path/to/company_documents "公司內部文件"

# 查看幫助
bash scripts/bulk-upload-documents.sh --help
```

#### 腳本功能

- ✅ 自動掃描目錄下所有支援的文件
- ✅ 顯示上傳進度（1/10, 2/10...）
- ✅ 自動處理錯誤（跳過無法上傳的文件）
- ✅ 生成上傳報告
- ✅ 支援子目錄遞迴掃描

### 使用 API 手動上傳

如果需要自訂上傳邏輯，可直接使用 Open WebUI API：

```bash
# 取得 API Token
# 1. 登入 Open WebUI
# 2. 進入 Settings → Account → API Keys
# 3. 建立新的 API Key

# 使用 API 上傳文件
curl -X POST "http://YOUR_IP:3000/api/v1/knowledge/upload" \
  -H "Authorization: Bearer YOUR_API_TOKEN" \
  -F "file=@/path/to/document.pdf" \
  -F "knowledge_id=YOUR_KNOWLEDGE_ID"
```

---

## 文件存放位置

### 向量資料庫儲存位置

所有向量化後的資料存放在：

```
/mnt/d/phpstudy_pro/WWW/rag2/data/
├── vector_db/              # 向量資料庫（自動管理）
│   ├── chroma.sqlite3     # 向量資料庫檔案
│   └── embeddings/        # 向量資料
│
├── uploads/               # 上傳的原始文件
│   └── documents/        # 文件儲存
│
└── models/               # Ollama 模型
    └── qwen2.5/         # LLM 模型
```

### 備份重要性

⚠️ **重要**: 定期備份向量資料庫和上傳的文件！

```bash
# 使用備份腳本
bash scripts/backup.sh

# 備份會存放在
./backups/backup_YYYYMMDD_HHMMSS.tar.gz
```

備份包含：
- 向量資料庫
- 上傳的文件
- 系統配置

### 資料大小估算

**儲存空間需求**：

| 項目 | 大小估算 |
|------|----------|
| 原始文件 | 實際文件大小總和 |
| 向量資料 | 約為原始文件的 10-20% |
| Qwen 2.5 模型 | 4-7 GB |
| nomic-embed-text | 274 MB |
| 系統日誌 | 1-5 GB (視使用量) |

**範例**：
- 1000 份 PDF 文件，平均 2MB = 2GB 原始文件
- 向量資料約 200-400MB
- 總計需求: 約 10GB（含模型）

---

## 常見問題

### Q1: 上傳後多久可以查詢？

**A**: 取決於文件大小：
- 小文件（< 5MB）: 10-30 秒
- 中型文件（5-20MB）: 30-60 秒
- 大型文件（20-50MB）: 1-3 分鐘

可在 Knowledge Base 中查看處理狀態。

### Q2: 為什麼搜尋不到文件內容？

**可能原因**：
1. 文件尚未處理完成 → 等待處理完成
2. 沒有選擇對應的知識庫 → 在對話中選擇知識庫
3. 文件是掃描版 PDF → 轉換成文字版
4. 查詢方式不精確 → 嘗試不同的問法

**解決方法**：
```bash
# 檢查系統日誌
bash scripts/logs.sh

# 查看是否有錯誤訊息
docker logs rag_webui | grep ERROR
```

### Q3: 可以上傳多大的文件？

**建議限制**：
- 單一文件: < 50MB
- 總共上傳: 無限制（受硬碟空間限制）

**超大文件處理**：
- 將大文件分割成多個小文件
- 或調整系統參數（需修改 docker-compose.yml）

### Q4: 支援 OCR 掃描版 PDF 嗎？

**部分支援**：
- Open WebUI 可處理部分掃描版 PDF
- 但準確度較文字版 PDF 低

**建議**：
- 使用 Adobe Acrobat 或 OCR 工具先轉換成文字版
- 或重新取得文字版文件

### Q5: 如何提高檢索準確度？

**調整方法**：

1. **調整 RAG 參數** (編輯 `.env`):
```bash
# 增加檢索數量（預設 5）
RAG_TOP_K=10

# 調整區塊大小（預設 500）
CHUNK_SIZE=300  # 減小以提高精確度
CHUNK_SIZE=800  # 增大以保留更多上下文

# 調整重疊（預設 50）
CHUNK_OVERLAP=100  # 增加重疊以避免斷句
```

2. **改善文件品質**：
   - 使用清晰的標題和章節
   - 避免過多格式化
   - 保持內容結構化

3. **優化系統提示詞**：
   - 參考 `docs/SYSTEM_PROMPTS.md`
   - 要求 AI 引用來源

### Q6: 可以刪除某些文件嗎？

**可以**：
1. 進入 Workspace → Knowledge
2. 選擇知識庫
3. 找到文件並刪除

**注意**: 刪除後向量資料也會移除。

### Q7: 向量資料庫會不會越來越大？

**會**，但可管理：
- 定期清理不需要的文件
- 刪除舊版本文件
- 使用多個知識庫分類管理

**清理方法**：
```bash
# 檢查資料大小
du -sh data/vector_db/

# 如果太大，進入 UI 刪除不需要的文件
```

### Q8: 如何驗證文件已正確向量化？

**驗證步驟**：

1. **檢查狀態**：
   - 在 Knowledge Base 中查看文件狀態
   - 狀態應為 "Ready" 或 "✅"

2. **測試查詢**：
   - 針對文件內容提出已知問題
   - 檢查回答是否正確

3. **查看區塊**：
   - 點擊文件詳情
   - 查看已切分的區塊數量

### Q9: 如何處理繁體/簡體中文混合的文件？

**系統支援**：
- Qwen 2.5 同時支援繁體和簡體中文
- 可混合上傳，不需轉換

**建議**：
- 統一使用繁體中文（符合公司規範）
- 如果需要，可用工具批次轉換

### Q10: 上傳失敗怎麼辦？

**檢查清單**：

```bash
# 1. 檢查系統狀態
bash scripts/health-check.sh

# 2. 查看錯誤日誌
bash scripts/logs.sh

# 3. 檢查磁碟空間
df -h

# 4. 重啟服務
bash scripts/stop.sh
bash scripts/start.sh
```

**常見錯誤**：
- 磁碟空間不足 → 清理空間
- 檔案格式不支援 → 轉換格式
- 服務未啟動 → 重啟服務
- 檔案損壞 → 重新下載文件

---

## 進階配置

### 更換 Embedding 模型

如果需要更好的向量化效果：

```bash
# 下載更大的 embedding 模型
docker exec rag_ollama ollama pull mxbai-embed-large

# 修改 .env
EMBEDDING_MODEL=mxbai-embed-large

# 重啟服務
bash scripts/stop.sh
bash scripts/start.sh
```

**模型比較**：

| 模型 | 大小 | 速度 | 品質 | 建議使用 |
|------|------|------|------|----------|
| nomic-embed-text | 274MB | 快 | 好 | 通用場景 |
| mxbai-embed-large | 670MB | 中 | 很好 | 高準確度需求 |
| bge-large-zh | 1.3GB | 慢 | 極好 | 專業中文場景 |

### 調整向量資料庫設定

進階使用者可在 Open WebUI 設定中調整：

1. 登入 Open WebUI
2. 進入 **Settings → Admin Settings → Documents**
3. 調整參數：
   - Chunk Size (區塊大小)
   - Chunk Overlap (重疊大小)
   - Top K (檢索數量)

---

## 總結

### 快速操作流程

```
1. 準備文件
   ├─ 整理公司文件
   ├─ 檢查品質
   └─ 分類整理

2. 啟動系統
   ├─ bash scripts/start.sh
   └─ 開啟 http://YOUR_IP:3000

3. 上傳文件
   ├─ 建立知識庫
   ├─ 上傳文件
   └─ 等待處理完成（自動向量化）

4. 測試查詢
   ├─ 選擇知識庫
   ├─ 提出問題
   └─ 驗證回答

5. 持續維護
   ├─ 定期更新文件
   ├─ 清理舊版本
   └─ 定期備份
```

### 重要提醒

✅ **向量化是自動的** - 無需手動執行
✅ **透過 UI 上傳** - 最簡單直觀
✅ **文件品質很重要** - 影響搜尋準確度
✅ **定期備份** - 使用 `bash scripts/backup.sh`
✅ **分類管理** - 建立多個知識庫
✅ **持續更新** - 保持文件為最新版本

---

## 相關文件

- [快速開始指南](../QUICKSTART.md) - 系統安裝與啟動
- [使用者手冊](./USER_GUIDE.md) - 完整使用說明
- [系統提示詞範本](./SYSTEM_PROMPTS.md) - 提示詞設定
- [疑難排解](./TROUBLESHOOTING.md) - 問題解決

---

**文件版本**: 1.0
**最後更新**: 2025-11-23
**適用系統**: RAG AI Knowledge Assistant v1.0
