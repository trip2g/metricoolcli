# Metricool CLI (TypeScript) — Design Spec

**Date:** 2026-05-18  
**Project:** trip2g_metricool  
**Original:** https://github.com/purplehorizons/metricool-cli (JS, commander+dotenv+node-fetch)

---

## Why this fork

The original requires npm + 3 runtime dependencies (commander, dotenv, node-fetch). For agent-driven automation this creates supply chain risk — any of those packages can introduce malicious code. This fork is a single TypeScript source compiled to a single JS file with **zero runtime dependencies**, readable in full in one scroll, safe to deploy in automated pipelines.

---

## Goals

- MVP: `post list`, `post create`, `post update`, `post delete`
- Primary target: **Threads** publishing
- Zero runtime dependencies (Node 18+ native fetch + util.parseArgs)
- TypeScript source → compiled JS committed alongside source
- Config via environment variables only (no .env parsing)
- Output: JSON to stdout, errors to stderr

---

## Config

All via `process.env`:
```
METRICOOL_USER_TOKEN   — required
METRICOOL_USER_ID      — required
METRICOOL_BLOG_ID      — default brand, can override with --blog-id
```

---

## Architecture

Single file: `metricool.ts` → compiled to `metricool.js`.

Sections:
1. **Config** — read env vars, fail fast with clear error if missing
2. **HTTP** — `apiRequest(endpoint, options, blogId?)` using native `fetch`
3. **Commands** — one function per command
4. **Router** — `util.parseArgs` + manual subcommand dispatch

### HTTP helper

```ts
async function apiRequest(endpoint: string, options: RequestInit = {}, blogId?: string): Promise<unknown>
```

Auth: query params `userToken` + `userId` + optional `blogId`, plus header `X-Mc-Auth: <token>`.  
Base URL: `https://app.metricool.com/api`

### CLI structure

```
metricool post list   [--start ISO] [--end ISO] [--timezone TZ] [--blog-id ID]
metricool post create --text TEXT --network NETS [--date ISO] [--timezone TZ]
                      [--draft] [--media URLS] [--first-comment TEXT]
                      [--threads-type text|image|video|carousel]
                      [--blog-id ID]
metricool post update ID [--text TEXT] [--date ISO] [--network NETS]
                         [--media URLS] [--timezone TZ] [--blog-id ID]
metricool post delete ID [--blog-id ID]
```

Global: `--blog-id` overrides `METRICOOL_BLOG_ID`.

### Integrity verification (agent workflow)

SKILL.md stores the SHA256 hash of `metricool.js` for each release. Agent verifies before executing:

```bash
sha256sum metricool.js   # compare against hash in SKILL.md
```

Agent must not trust the file itself to report its own hash.

### Threads-specific

When `--network` includes `threads`, optional `--threads-type` sets post type (text/image/video/carousel). Passed as `threadsData: { type }` in request body.

---

## Build

```json
// package.json
{
  "scripts": { "build": "tsc" },
  "devDependencies": { "typescript": "^5", "@types/node": "^20" }
}
```

```json
// tsconfig.json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "NodeNext",
    "moduleResolution": "NodeNext",
    "outDir": ".",
    "strict": true
  }
}
```

Pre-commit: run `npm run build`, commit both `metricool.ts` and `metricool.js`.

---

## SKILL.md

Agent skill file describing all commands, options, defaults, and Threads-specific usage. Mirrors structure of original SKILL.md but references `node metricool.js` (or symlinked `metricool`).

---

## Out of scope (MVP)

Analytics, AI features, competitors, inbox, smart links, library, hashtags, brand management, reports, ads, dashboards, media, calendar, agency — all deferred.
