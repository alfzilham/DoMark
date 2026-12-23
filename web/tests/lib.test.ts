import { describe, expect, it } from 'vitest';
import { changelog } from '../src/data/changelog';
import { demoScreens, screen } from '../src/demo/screens';
import { words } from '../src/demo/words';
import { locales, path } from '../src/i18n';
import { formatSize, release, releaseProblems, type Release } from '../src/lib/release';
import { searchEntries } from '../src/lib/search';

describe('release data', () => {
  const empty: Release = { version: null, releasedAt: null, sizeBytes: null, apkUrl: null, sha256: null, certSha256: null };
  const full: Release = {
    version: '1.1.0', releasedAt: '2027-01-05', sizeBytes: 52428800, sha256: 'a'.repeat(64), certSha256: 'AB:'.repeat(31) + 'AB',
    apkUrl: 'https://github.com/alfzilham/DoMark/releases/download/v1.1.0/DoMark.apk',
  };
  it('release.json is valid', () => expect(releaseProblems(release)).toEqual([]));
  it('accepts no release and a complete release', () => {
    expect(releaseProblems(empty)).toEqual([]);
    expect(releaseProblems(full)).toEqual([]);
  });
  it('rejects a half-filled or malformed release', () => {
    expect(releaseProblems({ ...empty, version: '1.1.0' })).toContain('partial');
    expect(releaseProblems({ ...full, sha256: 'abc' })).toEqual(['sha256']);
    expect(releaseProblems({ ...full, apkUrl: 'https://example.com/x.apk' })).toEqual(['apkUrl']);
  });
  it('formats the size per locale', () => expect(formatSize(52428800, 'id-ID')).toBe('50 MB'));
});

describe('search', () => {
  const entries = [
    { url: '/a', title: 'Ukuran file', description: 'Batas 15 MB.', group: 'Batas', text: 'tidak mengurangi kuota harian' },
    { url: '/b', title: 'Kuota harian', description: 'Lima file per hari.', group: 'Batas', text: 'diatur ulang' },
  ];
  it('ranks title matches first and requires every term', () => {
    expect(searchEntries(entries, 'kuota').map((e) => e.url)).toEqual(['/b', '/a']);
    expect(searchEntries(entries, 'kuota 15').map((e) => e.url)).toEqual(['/a']);
    expect(searchEntries(entries, 'ekspor pdf')).toEqual([]);
    expect(searchEntries(entries, '   ')).toEqual([]);
  });
});

describe('UI demo', () => {
  it.each(locales)('renders every screen in %s without form controls', (lang) => {
    for (const name of demoScreens) {
      const html = screen(name, lang);
      expect(html.length, name).toBeGreaterThan(500);
      expect(html, name).not.toMatch(/<(input|button|form|select|textarea)\b|undefined/);
    }
  });
  it('has the same text keys in both languages', () => {
    expect(Object.keys(words.en)).toEqual(Object.keys(words.id));
  });
});

describe('routes and changelog', () => {
  it('builds prefixed paths', () => {
    expect(path('id')).toBe('/id/');
    expect(path('en', 'docs/pdf')).toBe('/en/docs/pdf/');
  });
  it('lists releases newest first with notes in both languages', () => {
    const dates = changelog.filter((e) => e.date).map((e) => e.date as string);
    expect(dates).toEqual([...dates].sort().reverse());
    for (const e of changelog) for (const lang of locales) expect(e.notes[lang].length).toBeGreaterThan(0);
  });
});
