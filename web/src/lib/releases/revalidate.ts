import { revalidateTag } from 'next/cache';

export function revalidateReleases() {
  revalidateTag('releases', { expire: 0 });
}
