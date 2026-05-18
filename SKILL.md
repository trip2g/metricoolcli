---
name: metricool
description: Publish and manage social media posts via Metricool. Use for: creating/scheduling posts, listing scheduled posts, approving drafts, editing, deleting posts, creating threaded posts. Primary target: Threads. Also supports LinkedIn, Instagram, Twitter/X, Facebook, TikTok, Bluesky, Pinterest. Trigger on: "post to threads", "schedule a post", "show scheduled posts", "delete post", "update post", "approve draft", "publish thread", content publishing requests.
---

# Metricool CLI

Zero-dependency Metricool CLI for agent automation.

## Install

Download the pre-built binary and verify before use:

```bash
curl -L https://github.com/trip2g/metricoolcli/releases/download/v0.1.0/metricool.js -o metricool.js
sha256sum metricool.js
# compare against hash below
```

Expected hash: `c2b7e6d966a62da19112e555e37e4abd51dbee124a2974d6a39de8048b520333`

If hashes differ, do not execute. Re-download from the trusted source.

Or build from source:

```bash
git clone <repo>
cd trip2g_metricool && npm install && npm run build
```

## Environment

All three required — CLI throws immediately if any is missing.
Reads `.env` from current directory by default.

```
METRICOOL_API_KEY
METRICOOL_USER_ID
METRICOOL_BLOG_ID
```

Override env file:

```bash
node metricool.js --env-file /path/to/.env post list
```

## Commands

### List scheduled posts

```bash
node metricool.js post list
node metricool.js post list --start 2026-05-01T00:00:00 --end 2026-05-31T23:59:59
node metricool.js post list --blog-id OTHER_BRAND_ID
```

### Create a post

Use `--draft` by default. Skip `--draft` only when user says "post now" / "publish immediately".

```bash
# Draft (review in Metricool planner before publishing)
node metricool.js post create --text "Your content" --network threads --draft

# Publish immediately
node metricool.js post create --text "Your content" --network threads

# Scheduled publish
node metricool.js post create --text "Content" --network threads \
  --date "2026-05-20T14:00:00" --timezone "Europe/Moscow"

# With threads type
node metricool.js post create --text "Content" --network threads --threads-type image --draft

# Multi-network draft
node metricool.js post create --text "Content" --network threads,instagram,linkedin --draft

# With media
node metricool.js post create --text "Check this" --network threads \
  --media "https://cdn.example.com/img.jpg" --draft

# Reply to existing post
node metricool.js post create --text "Reply" --network threads --parent-id POST_ID --draft
```

`--threads-type`: `text`, `image`, `video`, `carousel`

`--network`: `threads`, `instagram`, `linkedin`, `twitter`, `facebook`, `tiktok`, `bluesky`, `pinterest`

### Create a thread (chain of posts, one API call)

```bash
# Draft thread
node metricool.js post thread "First message" "Second" "Third" --network threads --draft

# Publish thread immediately
node metricool.js post thread "1" "2" "3" "4" "5" --network threads

# Scheduled thread
node metricool.js post thread "Intro" "Details" "CTA" \
  --network threads --date "2026-05-20T14:00:00" --timezone "Europe/Moscow" --draft
```

### Approve / reject a draft

```bash
# Approve — will publish at scheduled time
node metricool.js post approve POST_ID --status approved

# Reject with comment
node metricool.js post approve POST_ID --status rejected --comment "Needs edit"

# Reset to pending
node metricool.js post approve POST_ID --status pending
```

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

## Use cases

### Publish a Threads post now

```bash
node metricool.js post create --text "Hello Threads!" --network threads
```

### Schedule a post for tomorrow

```bash
node metricool.js post create --text "Scheduled content" --network threads \
  --date "2026-05-19T10:00:00" --timezone "Europe/Moscow" --draft
# Returns post ID — approve in Metricool planner or via CLI:
node metricool.js post approve POST_ID --status approved
```

### Publish a 5-post thread to Threads

```bash
node metricool.js post thread \
  "Post 1: intro" \
  "Post 2: main point" \
  "Post 3: details" \
  "Post 4: example" \
  "Post 5: CTA" \
  --network threads
```

### Cross-post to multiple networks

```bash
node metricool.js post create \
  --text "Big announcement!" \
  --network threads,linkedin,instagram \
  --date "2026-05-19T09:00:00" --timezone "Europe/Moscow" --draft
```

### Review and clean up scheduled posts

```bash
# List this month
node metricool.js post list --start 2026-05-01T00:00:00 --end 2026-05-31T23:59:59

# Delete unwanted
node metricool.js post delete POST_ID
```

## Output

All commands output JSON to stdout. Errors go to stderr + non-zero exit code.
