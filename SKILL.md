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

Expected hash: `51c812e841eb2f7f5320f45bfd762585b81f6ef08a215f60f9d5d1391e2a8749`

If hashes differ, do not execute. Re-clone from the trusted source.

## Environment

All three required — CLI throws immediately if any is missing:

- `METRICOOL_API_KEY`
- `METRICOOL_USER_ID`
- `METRICOOL_BLOG_ID`

By default reads `.env` from the current directory. Override:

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

Always use `--draft` unless the user says "publish now" or "post immediately".

```bash
# Threads text post (draft)
node metricool.js post create --text "Your content" --network threads --draft

# Threads with type
node metricool.js post create --text "Content" --network threads --threads-type image --draft

# Scheduled (draft — approve in Metricool planner)
node metricool.js post create --text "Content" --network threads \
  --date "2026-05-20T14:00:00" --timezone "Europe/Moscow" --draft

# Multi-network
node metricool.js post create --text "Content" --network threads,instagram,linkedin --draft

# With media (comma-separated URLs)
node metricool.js post create --text "Check this" --network threads \
  --media "https://cdn.example.com/img.jpg" --draft
```

`--threads-type` values: `text`, `image`, `video`, `carousel`

`--network` values: `threads`, `instagram`, `linkedin`, `twitter`, `facebook`, `tiktok`, `bluesky`, `pinterest`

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

## Output

All commands output JSON to stdout. Errors go to stderr + non-zero exit code.

## Default workflow

Create posts as `--draft`. Show the returned post ID to the user and let them approve in the Metricool planner. Skip `--draft` only when user says "post now" / "publish immediately".
