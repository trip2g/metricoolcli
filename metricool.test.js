import { test } from 'node:test';
import assert from 'node:assert/strict';
import { buildUrl } from './metricool.js';
test('buildUrl adds auth params', () => {
    const url = new URL(buildUrl('https://app.metricool.com/api', '/v2/scheduler/posts', 'tok123', 'uid456'));
    assert.equal(url.searchParams.get('userToken'), 'tok123');
    assert.equal(url.searchParams.get('userId'), 'uid456');
    assert.equal(url.searchParams.get('blogId'), null);
});
test('buildUrl adds blogId when provided', () => {
    const url = new URL(buildUrl('https://app.metricool.com/api', '/v2/scheduler/posts', 'tok', 'uid', 'blog99'));
    assert.equal(url.searchParams.get('blogId'), 'blog99');
});
test('buildUrl preserves path', () => {
    const url = new URL(buildUrl('https://app.metricool.com/api', '/v2/scheduler/posts/abc123', 'tok', 'uid'));
    assert.equal(url.pathname, '/api/v2/scheduler/posts/abc123');
});
test('buildUrl preserves existing query params', () => {
    const url = new URL(buildUrl('https://app.metricool.com/api', '/v2/scheduler/posts?start=2026-01-01', 'tok', 'uid'));
    assert.equal(url.searchParams.get('start'), '2026-01-01');
    assert.equal(url.searchParams.get('userToken'), 'tok');
});
