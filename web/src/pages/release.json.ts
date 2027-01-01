import type { APIRoute } from 'astro';
import release from '../data/release.json';

/** The update feed of the app. It changes only when a release is published and deployed. */
export const GET: APIRoute = () => {
  const { version, versionCode, apkUrl, sha256, sizeBytes } = release;
  return Response.json({ version, versionCode, apkUrl, sha256, sizeBytes });
};
