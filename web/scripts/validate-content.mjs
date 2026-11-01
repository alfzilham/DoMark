import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { parseDocument } from 'yaml';

const projectRoot = path.dirname(path.dirname(fileURLToPath(import.meta.url)));

function listFiles(directory) {
  if (!fs.existsSync(directory)) return [];

  return fs.readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const absolutePath = path.join(directory, entry.name);
    return entry.isDirectory() ? listFiles(absolutePath) : [absolutePath];
  });
}

function readFrontmatter(filePath, errors) {
  const source = fs.readFileSync(filePath, 'utf8');
  const match = source.match(/^---\s*\r?\n([\s\S]*?)\r?\n---(?:\r?\n|$)/);
  if (!match) {
    errors.push(`${filePath}: frontmatter tidak ditemukan.`);
    return null;
  }

  const document = parseDocument(match[1]);
  if (document.errors.length > 0) {
    errors.push(`${filePath}: YAML frontmatter tidak valid: ${document.errors.map((error) => error.message).join('; ')}`);
    return null;
  }

  const data = document.toJS();
  if (!data || typeof data !== 'object' || Array.isArray(data)) {
    errors.push(`${filePath}: frontmatter harus berupa mapping YAML.`);
    return null;
  }
  return { data, source };
}

function localeAndSlug(filePath, contentRoot) {
  const relativePath = path.relative(contentRoot, filePath).split(path.sep).join('/');
  const locale = relativePath.endsWith('.en.mdx') ? 'en' : 'id';
  const slugPath = relativePath.replace(/\.en\.mdx$|\.mdx$/u, '');
  return { locale, slug: slugPath === 'index' ? '' : slugPath };
}

function flattenKeys(value, prefix = '') {
  return Object.entries(value).flatMap(([key, child]) => {
    const current = prefix ? `${prefix}.${key}` : key;
    return child && typeof child === 'object' && !Array.isArray(child)
      ? flattenKeys(child, current)
      : [current];
  });
}

function resolveDocLink(target, currentLocale, currentSlug) {
  const cleanTarget = decodeURIComponent(target.split(/[?#]/u, 1)[0]);
  let match = cleanTarget.match(/^\/(en|id)?\/?docs(?:\/(.*))?$/u);
  if (match) return { kind: 'doc', locale: match[1] || currentLocale, slug: match[2] || '' };

  if (!cleanTarget || cleanTarget.startsWith('#') || /^[a-z][a-z\d+.-]*:/iu.test(cleanTarget) || cleanTarget.startsWith('//')) {
    return null;
  }

  if (cleanTarget.endsWith('.mdx')) {
    const base = cleanTarget.startsWith('/')
      ? cleanTarget.slice(1)
      : path.posix.join(path.posix.dirname(currentSlug || '.'), cleanTarget);
    return { locale: currentLocale, slug: base.replace(/\.en\.mdx$|\.mdx$/u, '') };
  }

  if (cleanTarget.startsWith('/')) {
    const appRoute = cleanTarget.match(/^\/(en|id)(?:\/(.*))?$/u);
    if (appRoute) {
      const route = appRoute[2] || '';
      return { kind: 'route', path: route };
    }
    return { kind: 'asset', path: cleanTarget.slice(1) };
  }

  return null;
}

export function validateContent(root = projectRoot) {
  const errors = [];
  const docsRoot = path.join(root, 'content', 'docs');
  const mdxFiles = listFiles(docsRoot).filter((filePath) => filePath.endsWith('.mdx'));
  const pages = new Map([['en', new Map()], ['id', new Map()]]);
  const parsed = [];

  for (const filePath of mdxFiles) {
    const frontmatter = readFrontmatter(filePath, errors);
    if (!frontmatter) continue;

    const { data, source } = frontmatter;
    const { locale, slug } = localeAndSlug(filePath, docsRoot);
    const relative = path.relative(root, filePath);
    if (typeof data.title !== 'string' || data.title.trim() === '') errors.push(`${relative}: title wajib berupa teks nonkosong.`);
    if (typeof data.description !== 'string' || data.description.trim() === '') errors.push(`${relative}: description wajib berupa teks nonkosong.`);
    if (!Number.isInteger(data.order) || data.order < 0) errors.push(`${relative}: order wajib berupa bilangan bulat nonnegatif.`);
    if (!['planned', 'released'].includes(data.status)) errors.push(`${relative}: status wajib planned atau released.`);
    if (data.status === 'released' && (typeof data.since !== 'string' || !data.since.trim() || typeof data.verifiedAgainst !== 'string' || !data.verifiedAgainst.trim())) {
      errors.push(`${relative}: halaman released wajib memiliki since dan verifiedAgainst.`);
    }
    if (pages.get(locale).has(slug)) errors.push(`${relative}: slug duplikat untuk locale ${locale}: ${slug || '(index)'}.`);
    pages.get(locale).set(slug, { status: data.status, relative });
    parsed.push({ locale, slug, source, relative, status: data.status });
  }

  for (const slug of new Set([...pages.get('en').keys(), ...pages.get('id').keys()])) {
    if (!pages.get('en').has(slug)) errors.push(`Dokumentasi ${slug || '(index)'} tidak memiliki padanan English.`);
    if (!pages.get('id').has(slug)) errors.push(`Dokumentasi ${slug || '(index)'} tidak memiliki padanan Indonesia.`);
  }

  for (const page of parsed) {
    const linkPattern = /!?\[[^\]]*\]\(([^\s)]+)(?:\s+[^)]*)?\)/gu;
    for (const [, target] of page.source.matchAll(linkPattern)) {
      const resolved = resolveDocLink(target, page.locale, page.slug);
      if (!resolved) continue;
      if (resolved.kind === 'doc') {
        const destination = pages.get(resolved.locale)?.get(resolved.slug);
        if (!destination) {
          errors.push(`${page.relative}: tautan dokumentasi tidak ditemukan: ${target}.`);
        } else if (page.status === 'released' && destination.status !== 'released') {
          errors.push(`${page.relative}: halaman released tidak boleh menautkan halaman planned: ${target}.`);
        }
      } else if (resolved.kind === 'route') {
        const validRoutes = ['', 'changelog', 'privacy', 'terms', 'getting-started/convert-a-file'];
        if (!validRoutes.includes(resolved.path)) errors.push(`${page.relative}: route internal tidak ditemukan: ${target}.`);
      } else {
        const publicRoot = path.resolve(root, 'public');
        const assetPath = path.resolve(publicRoot, resolved.path);
        if (!assetPath.startsWith(`${publicRoot}${path.sep}`) || !fs.existsSync(assetPath)) {
          errors.push(`${page.relative}: aset internal tidak ditemukan: ${target}.`);
        }
      }
    }
  }

  for (const locale of ['en', 'id']) {
    const messagePath = path.join(root, 'messages', `${locale}.json`);
    if (!fs.existsSync(messagePath)) {
      errors.push(`Berkas pesan locale ${locale} tidak ditemukan.`);
      continue;
    }
  }

  const englishMessagesPath = path.join(root, 'messages', 'en.json');
  const indonesianMessagesPath = path.join(root, 'messages', 'id.json');
  if (fs.existsSync(englishMessagesPath) && fs.existsSync(indonesianMessagesPath)) {
    const englishKeys = flattenKeys(JSON.parse(fs.readFileSync(englishMessagesPath, 'utf8'))).sort();
    const indonesianKeys = flattenKeys(JSON.parse(fs.readFileSync(indonesianMessagesPath, 'utf8'))).sort();
    for (const key of englishKeys.filter((item) => !indonesianKeys.includes(item))) errors.push(`messages/id.json: kunci locale hilang: ${key}.`);
    for (const key of indonesianKeys.filter((item) => !englishKeys.includes(item))) errors.push(`messages/en.json: kunci locale hilang: ${key}.`);
  }

  return { errors, pageCount: mdxFiles.length };
}

if (process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const result = validateContent();
  if (result.errors.length > 0) {
    console.error(`Validasi konten gagal dengan ${result.errors.length} masalah:`);
    for (const error of result.errors) console.error(`- ${error}`);
    process.exitCode = 1;
  } else {
    console.log(`Validasi konten lulus: ${result.pageCount} halaman MDX; pasangan EN/ID, frontmatter, status, tautan dokumentasi, dan kunci pesan cocok.`);
  }
}
