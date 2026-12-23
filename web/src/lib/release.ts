import data from '../data/release.json';

/** Shape of src/data/release.json. null means "no release yet". */
export interface Release {
  version: string | null;
  releasedAt: string | null; // YYYY-MM-DD
  sizeBytes: number | null;
  apkUrl: string | null;
  sha256: string | null; // 64 hex characters
  certSha256: string | null; // signing certificate, 64 hex characters, colons allowed
}

export const release: Release = data;

export function formatSize(bytes: number, locale: string): string {
  const mb = bytes / (1024 * 1024);
  return `${mb.toLocaleString(locale, { maximumFractionDigits: 1 })} MB`;
}

export function releaseProblems(r: Release): string[] {
  const out: string[] = [];
  if (r.releasedAt && !/^\d{4}-\d{2}-\d{2}$/.test(r.releasedAt)) out.push('releasedAt');
  if (r.sizeBytes !== null && !(r.sizeBytes > 0)) out.push('sizeBytes');
  if (r.apkUrl && !r.apkUrl.startsWith('https://github.com/alfzilham/DoMark/releases/')) out.push('apkUrl');
  if (r.sha256 && !/^[0-9a-fA-F]{64}$/.test(r.sha256)) out.push('sha256');
  if (r.certSha256 && !/^[0-9a-fA-F]{64}$/.test(r.certSha256.replace(/:/g, ''))) out.push('certSha256');
  const filled = [r.version, r.releasedAt, r.sizeBytes, r.apkUrl, r.sha256, r.certSha256].filter((v) => v !== null).length;
  if (filled !== 0 && filled !== 6) out.push('partial');
  return out;
}
