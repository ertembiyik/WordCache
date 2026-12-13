# MCPServerKit

**Purpose:** the Mac app's MCP server: AI apps on the same Mac add words, look them up, list what is due, record reviews, read statistics and manage packs. Linked into the Mac app only; it builds for iOS so its tests run with the others.
**Tier:** Services (nonisolated; `MCPServer` is `@MainActor`)
**Project deps:** WordModelKit, LearningKit (packages: SQLiteData, FactoryKit, MCP: modelcontextprotocol/swift-sdk, Apache-2.0)
**Public Factory keys:** `Container.mcpServer` (`@MainActor`, one per process)
**Entry points:**
- `WordToolCatalog+Packs` implements list, read, create, update, add cards, edit card, remove cards, delete and share. Read and create use version 1 pack documents. Card indices are zero-based in document order.
- `MCPServer` — `state` (`stopped → starting → running(port) | failed`), `isEnabled` (kept in `UserDefaults`, off until the person turns it on in Settings), `setEnabled(_:)`, `startIfEnabled()` (the app delegate, at launch), `endpoint`.
- `WordTools` — what the tools do, as plain functions over `Vocabulary` and a database reader: `addWord`, `searchWords`, `listDueWords`, `recordReview`, `statistics`, `listLanguages`. The tests call these.
- `WordToolCatalog` — the six word tools as MCP sees them (`wordcache_add_word`, `wordcache_search_words`, `wordcache_list_due_words`, `wordcache_record_review`, `wordcache_get_statistics`, `wordcache_list_languages`): descriptions, argument and result schemas, read-only and destructive hints, and the step from a call's JSON to `WordTools` and back.
- `SessionRouter` — one SDK `Server` on a `StatefulHTTPServerTransport` per client session, found by `MCP-Session-Id`; idle sessions close after an hour, and the longest-idle one when there are 16.
- `LoopbackListener` with `HTTPRequestParser` and `HTTPResponseWriter` — the HTTP/1.1 front the SDK leaves to the app: Network.framework, bound to 127.0.0.1.

## Rules

- **Transport:** Streamable HTTP (MCP 2025-11-25) at `http://127.0.0.1:<port>/mcp`. The port is 28645, or the first free one of the nine after it. The listener's local endpoint is the loopback address, so nothing off the Mac can connect.
- **DNS rebinding:** every request's `Host` and `Origin` must be this Mac's loopback address and port (`OriginValidator.localhost(port:)`), or it gets a 403 before it reaches a session. Keep that check first in `SessionRouter.handle`.
- **No authentication:** any local program can use the server while enabled. Reading and creating packs and editing details, adding or editing cards in owned packs need no prompt. Before removing cards, deleting a pack with or without its words, or sharing a link, await the injected main-actor confirmation naming the action and target. Refusal, an unavailable foreground alert or 60 seconds without an answer returns a declined `isError` result. Validate the snapshot again before destructive writes.
- **One writer:** a tool that changes anything calls `Vocabulary` (`add`, `grade`); reads are queries on the same database. No SQL writes here.
- **Tools are for a model to read:** `wordcache_` prefix, a description that says what it does and when to use it, hints (`readOnlyHint`, `destructiveHint`, `openWorldHint`), `limit`/`offset` with `total`, `has_more` and `next_offset` on lists, results as JSON text and `structuredContent` that matches the tool's `outputSchema` (a test checks every tool returns what its schema requires). What a tool can't do is an error result (`isError`) whose text says what to do next (`WordToolError`); only an unknown tool is a protocol error. Tool text is English and not localized, like log messages.
- **Translation:** `wordcache_add_word` without a translation uses LearningKit’s `OnDeviceTranslator`, which works only for language pairs already downloaded; otherwise the call fails and asks for `translation`. `wordcache_list_languages` says beforehand which languages are installed (`LanguageAvailability`). Only the system's sheet may ask to download a language, and a server has no sheet.
- **Text search is done in memory:** SQLite's `LIKE` folds only ASCII, so "über" wouldn't find "Über". The language and stage are still filtered in SQL.
- The server runs while the app is open, also with its window closed; quitting the app stops it.
- Privacy: only confirmed pack link sharing may publish a pack document to wordcache.app. Any new destination needs an issue, PRIVACY.md and the privacy manifest first.
