# Metricool TS CLI Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Single-file TypeScript CLI for Metricool API — post list/create/update/delete, Threads-focused, zero runtime dependencies.

**Architecture:** One `metricool.ts` source compiled to `metricool.js`. Node 18+ native `fetch`, `node:util` parseArgs, `node:crypto` for nothing at runtime (only SHA256 in docs). Config from env vars only.

**Tech Stack:** TypeScript 5, Node 18+, zero runtime deps (`@types/node` + `typescript` as devDeps only)

---

## File Map

| File | Role |
|------|------|
| `metricool.ts` | Single source — config, HTTP, all commands, router |
| `metricool.js` | Compiled output — committed alongside source |
| `tsconfig.json` | TS config targeting Node 18+ |
| `package.json` | Scripts + devDeps only |
| `.gitignore` | Exclude node_modules |
| `README.md` | Why this fork, setup, usage |
| `SKILL.md` | Agent skill with SHA256 of released `metricool.js` |

---

## Task 1: Project scaffold

**Files:**
- Create: `package.json`
- Create: `tsconfig.json`
- Create: `.gitignore`

- [ ] **Step 1: Init git repo**

```bash
cd /home/alexes/projects2/trip2g_metricool
git init
```

- [ ] **Step 2: Write package.json**

```json
{
  "name": "trip2g-metricool",
  "version": "1.0.0",
  "description": "Zero-dependency Metricool CLI for agent automation",
  "type": "module",
  "bin": { "metricool": "./metricool.js" },
  "scripts": {
    "build": "tsc",
    "test": "node --test metricool.test.js"
  },
  "devDependencies": {
    "typescript": "^5.4.0",
    "@types/node": "^20.0.0"
  }
}
```

- [ ] **Step 3: Write tsconfig.json**

```json
{
  "compilerOptions": {
    "target": "ES2022",
    "module": "NodeNext",
    "moduleResolution": "NodeNext",
    "outDir": ".",
    "rootDir": ".",
    "strict": true,
    "skipLibCheck": true
  },
  "include": ["metricool.ts"],
  "exclude": ["node_modules"]
}
```

- [ ] **Step 4: Write .gitignore**

```
node_modules/
*.js.map
```

- [ ] **Step 5: Install devDeps**

```bash
npm install
```

Expected: `node_modules/` created, no runtime deps in package-lock.json.

- [ ] **Step 6: Commit scaffold**

```bash
git add package.json tsconfig.json .gitignore package-lock.json
git commit -m "chore: project scaffold"
```

---

## Task 2: Config + HTTP helper in metricool.ts

**Files:**
- Create: `metricool.ts`

- [ ] **Step 1: Write the full source file**

Create `metricool.ts`:

```typescript
#!/usr/bin/env node
import { parseArgs } from 'node:util';

const BASE_URL = 'https://app.metricool.com/api';

// ─── Config ──────────────────────────────────────────────────────────────────

function die(msg: string): never {
  console.error(`Error: ${msg}`);
  process.exit(1);
}

interface Config {
  token: string;
  userId: string;
  blogId?: string;
}

function loadConfig(): Config {
  const token = process.env.METRICOOL_USER_TOKEN;
  const userId = process.env.METRICOOL_USER_ID;
  if (!token) die('METRICOOL_USER_TOKEN not set');
  if (!userId) die('METRICOOL_USER_ID not set');
  return { token, userId, blogId: process.env.METRICOOL_BLOG_ID };
}

// ─── HTTP ─────────────────────────────────────────────────────────────────────

export function buildUrl(base: string, endpoint: string, token: string, userId: string, blogId?: string): string {
  const url = new URL(`${base}${endpoint}`);
  url.searchParams.set('userToken', token);
  url.searchParams.set('userId', userId);
  if (blogId) url.searchParams.set('blogId', blogId);
  return url.toString();
}

async function apiRequest(endpoint: string, options: RequestInit = {}, blogId?: string): Promise<unknown> {
  const cfg = loadConfig();
  const effectiveBlogId = blogId || cfg.blogId;
  const url = buildUrl(BASE_URL, endpoint, cfg.token, cfg.userId, effectiveBlogId);

  const res = await fetch(url, {
    ...options,
    headers: {
      'Content-Type': 'application/json',
      'X-Mc-Auth': cfg.token,
      ...(options.headers as Record<string, string>),
    },
  });

  const text = await res.text();
  if (!res.ok) {
    console.error(`API Error [${res.status}]: ${text}`);
    process.exit(1);
  }

  try { return JSON.parse(text); }
  catch { return text; }
}

// ─── Commands ─────────────────────────────────────────────────────────────────

async function cmdPostList(blogId: string | undefined, start?: string, end?: string, timezone?: string): Promise<void> {
  const p = new URLSearchParams();
  if (start) p.set('start', start);
  if (end) p.set('end', end);
  if (timezone) p.set('timezone', timezone);
  const qs = p.toString();
  const data = await apiRequest(`/v2/scheduler/posts${qs ? `?${qs}` : ''}`, {}, blogId);
  console.log(JSON.stringify(data, null, 2));
}

async function cmdPostCreate(
  blogId: string | undefined,
  text: string,
  network: string,
  opts: { date?: string; timezone?: string; draft?: boolean; media?: string; firstComment?: string; threadsType?: string }
): Promise<void> {
  const providers = network.split(',').map(n => ({ network: n.trim() }));
  const media = opts.media ? opts.media.split(',').map(m => m.trim()) : [];
  const body: Record<string, unknown> = {
    text,
    providers,
    publicationDate: {
      dateTime: opts.date ?? new Date().toISOString().replace(/\.\d+Z$/, ''),
      timezone: opts.timezone ?? 'America/New_York',
    },
    draft: opts.draft ?? false,
    autoPublish: !(opts.draft ?? false),
    media,
  };
  if (opts.firstComment) body['firstCommentText'] = opts.firstComment;
  if (network.split(',').map(n => n.trim()).includes('threads') && opts.threadsType) {
    body['threadsData'] = { type: opts.threadsType };
  }
  const data = await apiRequest('/v2/scheduler/posts', { method: 'POST', body: JSON.stringify(body) }, blogId);
  console.log(JSON.stringify(data, null, 2));
}

async function cmdPostUpdate(
  id: string,
  blogId: string | undefined,
  opts: { text?: string; date?: string; timezone?: string; network?: string; media?: string }
): Promise<void> {
  const body: Record<string, unknown> = {};
  if (opts.text) body['text'] = opts.text;
  if (opts.date) body['publicationDate'] = { dateTime: opts.date, timezone: opts.timezone ?? 'America/New_York' };
  if (opts.network) body['providers'] = opts.network.split(',').map(n => ({ network: n.trim() }));
  if (opts.media) body['media'] = opts.media.split(',').map(m => m.trim());
  const data = await apiRequest(`/v2/scheduler/posts/${id}`, { method: 'PUT', body: JSON.stringify(body) }, blogId);
  console.log(JSON.stringify(data, null, 2));
}

async function cmdPostDelete(id: string, blogId: string | undefined): Promise<void> {
  await apiRequest(`/v2/scheduler/posts/${id}`, { method: 'DELETE' }, blogId);
  console.log(JSON.stringify({ deleted: id }));
}

// ─── Router ───────────────────────────────────────────────────────────────────

function usage(): void {
  console.error(`Usage:
  node metricool.js post list   [--start ISO] [--end ISO] [--timezone TZ] [--blog-id ID]
  node metricool.js post create --text TEXT --network NETS [--date ISO] [--timezone TZ]
                                [--draft] [--media URLS] [--first-comment TEXT]
                                [--threads-type text|image|video|carousel] [--blog-id ID]
  node metricool.js post update ID [--text TEXT] [--date ISO] [--network NETS]
                                   [--media URLS] [--timezone TZ] [--blog-id ID]
  node metricool.js post delete ID [--blog-id ID]

Env vars required: METRICOOL_USER_TOKEN, METRICOOL_USER_ID
Env var optional:  METRICOOL_BLOG_ID (default brand)`);
}

async function main(): Promise<void> {
  const argv = process.argv.slice(2);
  if (argv.length === 0) { usage(); process.exit(1); }

  const [cmd, subcmd, ...rest] = argv;

  if (cmd !== 'post') { usage(); process.exit(1); }

  const { values, positionals } = parseArgs({
    args: rest,
    options: {
      'text':          { type: 'string' },
      'network':       { type: 'string' },
      'date':          { type: 'string' },
      'timezone':      { type: 'string' },
      'draft':         { type: 'boolean' },
      'media':         { type: 'string' },
      'first-comment': { type: 'string' },
      'threads-type':  { type: 'string' },
      'blog-id':       { type: 'string' },
      'start':         { type: 'string' },
      'end':           { type: 'string' },
    },
    strict: false,
    allowPositionals: true,
  });

  const blogId = (values['blog-id'] as string | undefined) ?? undefined;

  switch (subcmd) {
    case 'list':
      await cmdPostList(blogId, values['start'] as string, values['end'] as string, values['timezone'] as string);
      break;
    case 'create': {
      const text = values['text'] as string;
      const network = values['network'] as string;
      if (!text) die('--text required');
      if (!network) die('--network required');
      await cmdPostCreate(blogId, text, network, {
        date:         values['date'] as string,
        timezone:     values['timezone'] as string,
        draft:        values['draft'] as boolean,
        media:        values['media'] as string,
        firstComment: values['first-comment'] as string,
        threadsType:  values['threads-type'] as string,
      });
      break;
    }
    case 'update': {
      const id = positionals[0];
      if (!id) die('post ID required as first positional argument');
      await cmdPostUpdate(id, blogId, {
        text:     values['text'] as string,
        date:     values['date'] as string,
        timezone: values['timezone'] as string,
        network:  values['network'] as string,
        media:    values['media'] as string,
      });
      break;
    }
    case 'delete': {
      const id = positionals[0];
      if (!id) die('post ID required as first positional argument');
      await cmdPostDelete(id, blogId);
      break;
    }
    default:
      usage();
      process.exit(1);
  }
}

main().catch(err => { console.error(err); process.exit(1); });
```

- [ ] **Step 2: Compile**

```bash
npm run build
```

Expected: `metricool.js` created, no errors.

- [ ] **Step 3: Make executable**

```bash
chmod +x metricool.js
```

- [ ] **Step 4: Smoke test — missing env vars**

```bash
node metricool.js post list
```

Expected: `Error: METRICOOL_USER_TOKEN not set`

- [ ] **Step 5: Commit**

```bash
git add metricool.ts metricool.js
git commit -m "feat: post list/create/update/delete commands"
```

---

## Task 3: Unit tests for pure helpers

**Files:**
- Create: `metricool.test.ts`
- Create: `metricool.test.js` (compiled)

- [ ] **Step 1: Write test file**

Create `metricool.test.ts`:

```typescript
import { test } from 'node:test';
import assert from 'node:assert/strict';
import { buildUrl } from './metricool.js';

test('buildUrl: adds auth params', () => {
  const url = new URL(buildUrl('https://app.metricool.com/api', '/v2/scheduler/posts', 'tok123', 'uid456'));
  assert.equal(url.searchParams.get('userToken'), 'tok123');
  assert.equal(url.searchParams.get('userId'), 'uid456');
  assert.equal(url.searchParams.get('blogId'), null);
});

test('buildUrl: adds blogId when provided', () => {
  const url = new URL(buildUrl('https://app.metricool.com/api', '/v2/scheduler/posts', 'tok', 'uid', 'blog99'));
  assert.equal(url.searchParams.get('blogId'), 'blog99');
});

test('buildUrl: preserves existing path', () => {
  const url = new URL(buildUrl('https://app.metricool.com/api', '/v2/scheduler/posts/abc123', 'tok', 'uid'));
  assert.equal(url.pathname, '/api/v2/scheduler/posts/abc123');
});

test('buildUrl: handles endpoint with query string', () => {
  const url = new URL(buildUrl('https://app.metricool.com/api', '/v2/scheduler/posts?start=2026-01-01', 'tok', 'uid'));
  assert.equal(url.searchParams.get('start'), '2026-01-01');
  assert.equal(url.searchParams.get('userToken'), 'tok');
});
```

- [ ] **Step 2: Add test to tsconfig include**

Edit `tsconfig.json` — change `"include"` to:

```json
"include": ["metricool.ts", "metricool.test.ts"]
```

- [ ] **Step 3: Compile**

```bash
npm run build
```

Expected: both `metricool.js` and `metricool.test.js` created.

- [ ] **Step 4: Run tests**

```bash
npm test
```

Expected:
```
✔ buildUrl: adds auth params
✔ buildUrl: adds blogId when provided
✔ buildUrl: preserves existing path
✔ buildUrl: handles endpoint with query string
ℹ tests 4
ℹ pass 4
```

- [ ] **Step 5: Commit**

```bash
git add metricool.test.ts metricool.test.js tsconfig.json
git commit -m "test: unit tests for buildUrl helper"
```

---

## Task 4: README.md

**Files:**
- Create: `README.md`

- [ ] **Step 1: Write README.md**

```markdown
# trip2g-metricool

Zero-dependency CLI for the [Metricool API](https://app.metricool.com).

> This is a security-hardened fork of [metricool-cli](https://github.com/purplehorizons/metricool-cli).
> The original uses 3 runtime npm packages (commander, dotenv, node-fetch).
> This fork ships a **single compiled JS file with zero runtime dependencies** —
> readable in full in one scroll, safe to run in automated agent pipelines
> without trusting an npm dependency tree.

## Requirements

- Node 18+
- `METRICOOL_USER_TOKEN`, `METRICOOL_USER_ID` environment variables
- `METRICOOL_BLOG_ID` (optional default brand)

## Install

```bash
# Clone and build from source
git clone https://github.com/yourorg/trip2g_metricool
cd trip2g_metricool
npm install       # only dev deps: typescript + @types/node
npm run build     # produces metricool.js
```

Or copy the pre-built `metricool.js` directly — verify integrity first:

```bash
sha256sum metricool.js
# compare against hash published in SKILL.md
```

## Usage

```bash
node metricool.js post list
node metricool.js post list --start 2026-05-01T00:00:00 --end 2026-05-31T23:59:59
node metricool.js post create --text "Hello Threads" --network threads --draft
node metricool.js post create --text "Carousel post" --network threads --threads-type carousel --draft
node metricool.js post update POST_ID --text "Updated text"
node metricool.js post delete POST_ID
```

## Environment variables

| Variable | Required | Description |
|----------|----------|-------------|
| `METRICOOL_USER_TOKEN` | yes | API token |
| `METRICOOL_USER_ID` | yes | User ID |
| `METRICOOL_BLOG_ID` | no | Default brand ID (overridable with `--blog-id`) |

## Security

This tool is designed for use by AI agents in automated pipelines.
Before executing `metricool.js`, verify its SHA256 hash matches the value published in `SKILL.md`:

```bash
sha256sum metricool.js
```

Never trust a file to report its own hash.

## Development

```bash
npm run build    # compile metricool.ts → metricool.js
npm test         # run unit tests
```

Commit both `metricool.ts` and the compiled `metricool.js`.
```

- [ ] **Step 2: Commit**

```bash
git add README.md
git commit -m "docs: README with security rationale"
```

---

## Task 5: SKILL.md

**Files:**
- Create: `SKILL.md`

- [ ] **Step 1: Build and compute SHA256**

```bash
npm run build
sha256sum metricool.js
```

Note the hash output — it goes into SKILL.md.

- [ ] **Step 2: Write SKILL.md**

Replace `<SHA256_HASH>` with the actual output from step 1.

```markdown
---
name: metricool
description: Publish and manage social media posts via Metricool. Use for: creating/scheduling posts, listing scheduled posts, editing drafts, deleting posts. Primary target: Threads. Also supports LinkedIn, Instagram, Twitter/X, Facebook, TikTok, Bluesky, Pinterest. Trigger on: "post to threads", "schedule a post", "show scheduled posts", "delete post", "update post", content publishing requests.
---

# Metricool CLI

Zero-dependency Metricool CLI. Source: `metricool.ts`. Runtime: `node metricool.js`.

## Security: verify before use

Before executing `metricool.js`, verify its integrity:

```bash
sha256sum metricool.js
```

Expected hash for this release: `<SHA256_HASH>`

If hashes differ, do not execute the file. Re-download from the trusted source.

## Environment

Required env vars (must be set before running):
- `METRICOOL_USER_TOKEN`
- `METRICOOL_USER_ID`
- `METRICOOL_BLOG_ID` (default brand — most commands need this)

## Commands

### List scheduled posts

```bash
node metricool.js post list
node metricool.js post list --start 2026-05-01T00:00:00 --end 2026-05-31T23:59:59
node metricool.js post list --blog-id BRAND_ID
```

### Create a post (default: draft)

Always use `--draft` unless the user explicitly says "publish now" or "post immediately".

```bash
# Threads text post (draft)
node metricool.js post create --text "Your content" --network threads --draft

# Threads with type
node metricool.js post create --text "Content" --network threads --threads-type image --draft

# Scheduled (draft — approve in Metricool planner)
node metricool.js post create --text "Content" --network threads --date "2026-05-20T14:00:00" --timezone "America/New_York" --draft

# Multi-network
node metricool.js post create --text "Content" --network threads,instagram,linkedin --draft

# With media (comma-separated URLs)
node metricool.js post create --text "Check this out" --network threads --media "https://cdn.example.com/img.jpg" --draft
```

**--threads-type values:** `text`, `image`, `video`, `carousel`

**--network values:** `threads`, `instagram`, `linkedin`, `twitter`, `facebook`, `tiktok`, `bluesky`, `pinterest`

### Update a post

```bash
node metricool.js post update POST_ID --text "New text"
node metricool.js post update POST_ID --date "2026-05-21T10:00:00" --timezone "Europe/Moscow"
node metricool.js post update POST_ID --network threads,instagram
```

### Delete a post

```bash
node metricool.js post delete POST_ID
```

## Workflow tip

Default workflow: always create as `--draft`. Show the user the returned post ID and let them approve in the Metricool planner. Only skip `--draft` when user says "post now" / "publish immediately".

## Output

All commands output JSON to stdout. Errors go to stderr + non-zero exit code.
```

- [ ] **Step 3: Commit**

```bash
git add SKILL.md metricool.js
git commit -m "docs: SKILL.md with SHA256 and agent workflow"
```

---

## Self-Review Checklist

- [x] **Spec coverage**: all MVP commands covered (list, create, update, delete); Threads type support included; SHA256 in SKILL.md; zero runtime deps; README with security rationale
- [x] **No placeholders**: all steps have complete code
- [x] **Type consistency**: `buildUrl` exported from `metricool.ts` and imported as `./metricool.js` in test (NodeNext module resolution requires `.js` extension even for TS source)
- [x] **parseArgs strict: false** — avoids crashing on unrecognized flags passed by agents
- [x] **positionals** for `update`/`delete` ID come from `rest` (after `subcmd` is consumed), so index 0 is correct
