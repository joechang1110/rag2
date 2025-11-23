# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is an **Internal RAG-Based AI Knowledge Assistant** project designed to enable employees to query company documents through a ChatGPT-like interface using Retrieval-Augmented Generation (RAG) technology.

**Technology Stack:**
- **LLM Backend**: Ollama + Qwen 2.5 (optimized for Traditional Chinese)
- **Embedding Model**: nomic-embed-text or mxbai-embed-large
- **Frontend UI**: Open WebUI
- **Deployment**: Docker containers
- **Language**: Traditional Chinese (繁體中文)

## Project Documentation

### Key Documents
- **`idea.md`**: Original project concept and technical architecture (in Traditional Chinese)
  - Contains system workflow, tech stack rationale, implementation steps
  - Defines challenges like hallucination prevention and Traditional Chinese support

- **`0000-spec.md`**: Complete Product Requirements Document (PRD)
  - Functional and non-functional requirements
  - Implementation phases and timeline
  - Risk mitigation strategies
  - Hardware requirements and success criteria

## Architecture Overview

The system follows a RAG (Retrieval-Augmented Generation) pattern:

1. **Knowledge Base Ingestion**: Documents (PDF, Word, Excel) → Chunking → Embeddings → Vector DB
2. **Query Processing**: User question → Vector search for relevant chunks
3. **Generation**: Query + Retrieved chunks → Ollama LLM → Response

```
User Interface (Open WebUI)
    ↓
RAG Engine
    ↓
    ├─→ Vector DB (Embeddings)
    └─→ Ollama (LLM)
```

## Development Context

### Language and Localization
- All user-facing content must be in **Traditional Chinese (繁體中文)**
- The target LLM is Qwen 2.5, chosen specifically for superior Traditional Chinese support
- System prompts should enforce document-based answers only: "只能根據參考文件回答,若文件中沒有提及,請回答不知道"

### Critical Design Decisions

**Why Qwen 2.5 over Llama:**
- Better Traditional Chinese understanding and generation
- Documented in idea.md:37

**Why Open WebUI:**
- ChatGPT-like interface with zero learning curve
- Native RAG support with automatic vectorization
- Multi-user authentication and role management
- Documented in 0000-spec.md Section 3.1

**Embedding Model Selection:**
- Use `nomic-embed-text` or `mxbai-embed-large`
- Critical for retrieval accuracy (idea.md:27)

### Key Constraints and Challenges

1. **Hallucination Prevention**: Despite RAG, LLM may generate false information
   - Solution: Strict system prompts requiring document-only answers
   - Include source citations in responses

2. **Data Quality**: Poor quality source documents = poor answers
   - Scanned PDFs with low quality reduce effectiveness
   - Format consistency is critical (idea.md:31)

3. **Privacy**: Single knowledge base means all users see all documents
   - Current scope: General, non-sensitive documents
   - Future: Document-level access controls (0000-spec.md Section 9.1)

## Implementation Phases

Refer to **0000-spec.md Section 6** for complete implementation plan:

1. **Phase 1**: Infrastructure Setup (Ollama + models)
2. **Phase 2**: UI Deployment (Open WebUI + Docker)
3. **Phase 3**: Knowledge Base Population
4. **Phase 4**: Testing & Launch

## Project Status

This is currently in the **Planning Phase**. The repository contains:
- Project specification documents (PRD)
- No code implementation yet
- Ready for infrastructure setup phase

## Future Development Notes

When implementing this project:

1. **Model Installation Commands**:
   ```bash
   ollama pull qwen2.5
   ollama pull nomic-embed-text  # or mxbai-embed-large
   ```

2. **System Prompt Configuration**: Configure in Open WebUI settings to minimize hallucinations

3. **Network Access**: Internal network only (e.g., http://192.168.x.x:3000)

4. **Success Metrics** (from 0000-spec.md Section 8.1):
   - 70%+ user adoption within 3 months
   - 85%+ response accuracy
   - <8 second average response time
   - 99%+ uptime during business hours

## Hardware Considerations

Minimum requirements (0000-spec.md Section 10.1):
- CPU: 8+ cores
- RAM: 16GB min, 32GB recommended
- Storage: 100GB+ SSD
- GPU: Optional but recommended (8GB+ VRAM)

Recommended for production:
- CPU: 16+ cores
- RAM: 64GB
- GPU: NVIDIA with 16GB+ VRAM (RTX 4090, A4000)
