# ATLAS 3.O Global Search — deployment
## Architecture
The Pages Function serves ATLAS-owned results from Cloudflare D1 FTS5 first. Firecrawl is an optional crawler and live discovery fallback, not the index or ranking engine. Search uses ATLAS BM25 ranking for stored pages, canonical URL de-duplication and bounded result output.
## Required setup
1. Create Cloudflare D1 database `atlas-global-search`.
2. Run `schema.sql` in D1 Console.
3. Bind D1 to the Pages project as `ATLAS_DB`.
4. Add server-side Pages secrets `FIRECRAWL_API_KEY` and `ATLAS_INGEST_TOKEN`. Never expose either in browser code or Git.
5. Deploy the Pages project. Check `/api/health`.
6. Ingest seed URLs through POST `/api/ingest` with Authorization: Bearer token and JSON `{"urls":["https://example.org/"]}` (maximum 10 URLs per call).
## Production scope
The foundation indexes only URLs deliberately submitted to ingestion. Global coverage requires a lawful seed/sitemap discovery system, scheduled recrawls, robots.txt and publisher policy handling, language-aware ranking, deduplication, monitoring, backups and load testing. Do not claim complete worldwide coverage until measured.
