import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import test from 'node:test';
import { validateContent } from './validate-content.mjs';

function fixture({ english = 'status: planned', indonesian = 'status: planned', englishBody = '', indonesianBody = '' } = {}) {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'domark-content-'));
  fs.mkdirSync(path.join(root, 'content', 'docs'), { recursive: true });
  fs.mkdirSync(path.join(root, 'messages'), { recursive: true });
  const frontmatter = (status) => `---\ntitle: Example\ndescription: Example page\norder: 0\n${status}\n---\n`;
  fs.writeFileSync(path.join(root, 'content', 'docs', 'index.en.mdx'), `${frontmatter(english)}${englishBody}`);
  fs.writeFileSync(path.join(root, 'content', 'docs', 'index.mdx'), `${frontmatter(indonesian)}${indonesianBody}`);
  fs.writeFileSync(path.join(root, 'messages', 'en.json'), JSON.stringify({ common: { title: 'Example' } }));
  fs.writeFileSync(path.join(root, 'messages', 'id.json'), JSON.stringify({ common: { title: 'Contoh' } }));
  return root;
}

function clean(root) {
  fs.rmSync(root, { recursive: true, force: true });
}

test('menerima konten dengan pasangan bahasa dan frontmatter valid', () => {
  const root = fixture();
  try {
    assert.deepEqual(validateContent(root).errors, []);
  } finally {
    clean(root);
  }
});

test('menolak pasangan halaman EN/ID yang hilang', () => {
  const root = fixture();
  fs.rmSync(path.join(root, 'content', 'docs', 'index.mdx'));
  try {
    assert.match(validateContent(root).errors.join('\n'), /tidak memiliki padanan Indonesia/u);
  } finally {
    clean(root);
  }
});

test('menolak halaman released tanpa bukti verifikasi', () => {
  const root = fixture({ english: 'status: released' });
  try {
    assert.match(validateContent(root).errors.join('\n'), /wajib memiliki since dan verifiedAgainst/u);
  } finally {
    clean(root);
  }
});

test('menolak tautan dokumentasi yang tidak ada', () => {
  const root = fixture({ englishBody: '\n[Missing](/en/docs/missing)' });
  try {
    assert.match(validateContent(root).errors.join('\n'), /tautan dokumentasi tidak ditemukan/u);
  } finally {
    clean(root);
  }
});

test('menolak tautan dari halaman released ke halaman planned', () => {
  const root = fixture({
    english: 'status: released\nsince: 1.0.0\nverifiedAgainst: 1.0.0',
    englishBody: '\n[Planned](/id/docs)',
  });
  try {
    assert.match(validateContent(root).errors.join('\n'), /tidak boleh menautkan halaman planned/u);
  } finally {
    clean(root);
  }
});

test('menolak kunci pesan yang tidak berpasangan antar locale', () => {
  const root = fixture();
  fs.writeFileSync(path.join(root, 'messages', 'en.json'), JSON.stringify({ common: { title: 'Example', extra: 'Missing' } }));
  try {
    assert.match(validateContent(root).errors.join('\n'), /kunci locale hilang: common.extra/u);
  } finally {
    clean(root);
  }
});
