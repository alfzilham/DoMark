import * as icons from 'lucide-static';

const set = icons as unknown as Record<string, string>;

/** Inline Lucide icon, e.g. icon('file-up', 19). Decorative: hidden from assistive technology. */
export function icon(name: string, size = 20, stroke = 2): string {
  const key = name.replace(/(^|-)([a-z0-9])/g, (_, __, c: string) => c.toUpperCase());
  const svg = set[key];
  if (!svg) throw new Error(`Unknown icon: ${name}`);
  return svg
    .replace(/<!--[\s\S]*?-->/g, '')
    .replace(/\sclass="[^"]*"/, '')
    .replace(/width="24"/, `width="${size}"`)
    .replace(/height="24"/, `height="${size}"`)
    .replace(/stroke-width="2"/, `stroke-width="${stroke}"`)
    .replace('<svg', '<svg aria-hidden="true" focusable="false" style="flex:none"')
    .trim();
}
