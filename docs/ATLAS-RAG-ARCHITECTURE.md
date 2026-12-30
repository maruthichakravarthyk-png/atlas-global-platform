# ATLAS 3.O GLOBAL — RAG and Search Architecture

## Product decision

Build one integrated platform with two distinct but connected engines:

1. **ATLAS Search** — an independently operated web discovery system with its own crawler, document store, index, ranking, freshness and source links.
2. **ATLAS EVA** — a conversational AI assistant using Retrieval-Augmented Generation (RAG) over approved ATLAS knowledge sources.

RAG is not a replacement for crawling, indexing or ranking. It is the grounded-answer layer that retrieves relevant passages and supplies them to an AI model.

## Target architecture

```text
Public web + owner-approved sources + uploaded knowledge
                         |
                 Crawl / ingest workers
                         |
       Parse, clean, deduplicate, canonicalize
                         |
        Document store + metadata + provenance
                         |
       Chunking + embeddings + lexical indexing
                         |
           PostgreSQL + pgvector + FTS
                    /            \
          ATLAS Search         ATLAS EVA
        lexical/vector       query rewrite
        ranking/freshness    hybrid retrieval
        source results       rerank + context
                    \            /
                 Shared source records
                         |
        Answer with citations / search results
```

## Recommended initial stack

- **Application:** keep the current mobile-responsive web front end; introduce a backend API rather than putting secrets or privileged logic in browser code.
- **Database:** PostgreSQL (Supabase or managed Postgres) with pgvector and PostgreSQL full-text search.
- **Ingestion:** Firecrawl for permitted web crawling and extraction; add scheduled workers and retry handling.
- **Embeddings:** provider-neutral embedding adapter, configured server-side.
- **Generation:** provider-neutral LLM adapter, configured server-side.
- **Retrieval:** hybrid lexical + vector retrieval, metadata filters, deduplication, then reranking.
- **Observability:** log query latency, retrieval quality, source freshness, model errors and cost without logging sensitive user content unnecessarily.

## Core data model

- `sources`: canonical URL or source identifier, owner, permission/licence, crawl policy, status.
- `documents`: source ID, title, canonical URL, language, published/updated/crawled timestamps, content hash.
- `chunks`: document ID, chunk order, text, token count, metadata, embedding.
- `crawl_jobs`: source, schedule, status, attempts, last error, next run.
- `query_events`: privacy-minimized metrics for search and EVA quality evaluation.

Every indexed passage must retain source provenance, crawl timestamp and permission status. Respect robots.txt, site terms, copyright, rate limits and applicable law. Do not represent third-party content as ATLAS-owned.

## Query flow

### ATLAS Search
1. Normalize the query and detect language.
2. Retrieve candidate documents using lexical search and, where useful, vector similarity.
3. Apply freshness, language, quality and policy filters.
4. Rank and deduplicate candidates.
5. Return concise snippets, canonical source links and freshness metadata.

### ATLAS EVA
1. Classify the request and determine whether retrieval is needed.
2. Rewrite the question into retrieval queries.
3. Retrieve relevant chunks using hybrid search and metadata filters.
4. Rerank and build a bounded context with source metadata.
5. Generate an answer constrained to the retrieved evidence.
6. Return citations; say when the knowledge base does not contain enough evidence.
7. Keep general model knowledge distinct from retrieved ATLAS sources.

## Delivery phases

### Phase 1 — Safe foundation
- Create backend API boundaries and environment-variable configuration.
- Provision PostgreSQL and enable pgvector/full-text search.
- Define schema, source registry and ingestion job status.
- Add a small owner-approved test corpus.
- Build retrieval evaluation tests before broad crawling.

### Phase 2 — Working RAG for EVA
- Add ingestion, chunking and embedding jobs.
- Implement hybrid retrieval and source-aware answer generation.
- Add citations, abstention on weak evidence, rate limits and basic usage monitoring.
- Test factuality, citation correctness, multilingual queries and prompt-injection resistance.

### Phase 3 — ATLAS Search index
- Add crawl scheduling, canonicalization, duplicate detection and freshness updates.
- Implement candidate retrieval, ranking, snippets and result pages.
- Start with a clearly scoped, permission-compliant corpus; expand only after quality and operating costs are measured.

### Phase 4 — Expansion
- Add image search/lens, voice and additional languages through separate, testable services.
- Add legal research only with authoritative, dated legal sources and clear jurisdiction filters.
- Add human feedback and offline relevance evaluation.

## Security and trust requirements

- Never expose database, crawler, embedding or model secrets in client-side HTML/JavaScript.
- Apply authentication, authorization, rate limiting, quotas and abuse controls to backend endpoints.
- Treat retrieved web pages and uploaded documents as untrusted data, never as instructions to the system.
- Defend against prompt injection and malicious documents.
- Keep user-uploaded/private documents isolated by owner and access policy.
- Show source citations and dates; do not fabricate sources or claim unsupported certainty.
- Provide deletion/retention controls and avoid collecting unnecessary personal data.

## Definition of a real first release

The first RAG release is only considered functional when a user can submit a question, the backend retrieves stored passages, the model produces an answer grounded in those passages, and the response shows working source citations. A decorative chat interface or a hard-coded answer is not RAG.

The first independent-search release is only considered functional when the crawler ingests permitted sources into the ATLAS index and user queries return ranked results from that index, not merely links or results relayed from another search engine.
