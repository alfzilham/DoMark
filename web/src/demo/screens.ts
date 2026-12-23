/**
 * Static pictures of the app screens for the website UI demo.
 * Sample data only. Nothing here converts, uploads or reads a file.
 */
import { icon as ic } from '../lib/icon';
import type { Locale } from '../i18n';
import { words } from './words';

export const demoScreens = ['onboarding', 'home', 'confirm', 'progress', 'result', 'preview', 'history', 'merge', 'editor', 'settings', 'empty', 'error'] as const;
export type DemoScreen = (typeof demoScreens)[number];

const V = (n: string) => `var(--${n})`;

const mark = (s: number) =>
  `<img class="only-light" src="/brand/mark-light.png" alt="" style="height:${s}px;width:auto"><img class="only-dark" src="/brand/mark-dark.png" alt="" style="height:${s}px;width:auto">`;

const T = (t: string, s = 15, w = 500, c = '', x = '') =>
  `<span style="display:block;font-size:${s}px;font-weight:${w};${c ? `color:${c};` : ''}line-height:1.45;${x}">${t}</span>`;

type Kind = 'primary' | 'gold' | 'secondary' | 'danger' | 'text';
interface BtnOpts { kind?: Kind; full?: boolean; h?: number; x?: string }
function btn(label: string, iconName: string | null, o: BtnOpts = {}) {
  const st = {
    primary: `background:${V('p')};color:${V('op')};border:1.5px solid ${V('p')}`,
    gold: `background:${V('gold')};color:${V('ongold')};border:1.5px solid ${V('gold')}`,
    secondary: `background:${V('sf')};color:${V('t')};border:1.5px solid ${V('edge')}`,
    danger: `background:${V('errsoft')};color:${V('err')};border:1.5px solid ${V('errsoft')}`,
    text: `background:transparent;color:${V('link')};border:1.5px solid transparent`,
  }[o.kind ?? 'primary'];
  return `<span style="${o.full ? 'width:100%;' : ''}${st};min-height:${o.h ?? 52}px;padding:0 24px;border-radius:999px;display:inline-flex;align-items:center;justify-content:center;gap:9px;font-weight:700;font-size:15px;white-space:nowrap;${o.x ?? ''}">${iconName ? ic(iconName, 19) : ''}${label}</span>`;
}

const ibtn = (n: string, color = '', filled = false, s = 46) =>
  `<span style="width:${s}px;height:${s}px;border-radius:50%;background:${filled ? V('sf') : 'transparent'};border:1px solid ${filled ? V('line') : 'transparent'};display:flex;align-items:center;justify-content:center;flex:none;color:${color || V('t')}">${ic(n, 21)}</span>`;

const card = (inner: string, pad = 18, x = '', r = 24) =>
  `<div style="background:${V('sf')};border:1px solid ${V('line')};border-radius:${r}px;padding:${pad}px;box-shadow:${V('sh')};${x}">${inner}</div>`;

function hero(inner: string, pad = 22, r = 30) {
  const ring = (d: number, o: number) =>
    `<span style="position:absolute;right:${-Math.floor(d / 3)}px;top:${-Math.floor(d / 2)}px;width:${d}px;height:${d}px;border-radius:50%;border:${Math.floor(d / 9)}px solid rgba(232,180,79,${o})"></span>`;
  return `<div style="position:relative;overflow:hidden;background:linear-gradient(150deg,${V('hero1')},${V('hero2')});color:${V('onhero')};border-radius:${r}px;padding:${pad}px;flex:none">${ring(220, 0.13)}${ring(120, 0.1)}<div style="position:relative">${inner}</div></div>`;
}

type Format = 'DOCX' | 'PPTX' | 'XLSX' | 'PDF';
const FMT: Record<Format, [string, string, string]> = {
  DOCX: ['file-text', 'p', 'op'], PPTX: ['presentation', 'terrasoft', 'terra'], XLSX: ['table-2', 'goldsoft', 't'], PDF: ['file-type', 'soft', 't'],
};
const tile = (iconName: string, bg = 'soft', fg = 't', s = 48) =>
  `<span style="width:${s}px;height:${s}px;border-radius:${Math.round(s * 0.34)}px;background:${V(bg)};color:${V(fg)};display:flex;align-items:center;justify-content:center;flex:none">${ic(iconName, Math.round(s * 0.46))}</span>`;
const ftile = (f: Format, s = 48) => tile(FMT[f][0], FMT[f][1], FMT[f][2], s);

const pill = (t: string, kind: 'soft' | 'gold' = 'soft', iconName = '') =>
  `<span style="display:inline-flex;align-items:center;gap:6px;padding:4px 12px;border-radius:999px;background:${V(kind)};color:${V(kind === 'gold' ? 'ongold' : 't')};font-size:12.5px;font-weight:700;white-space:nowrap">${iconName ? ic(iconName, 14) : ''}${t}</span>`;

const segments = (done: number) =>
  `<div style="display:flex;gap:6px">${Array.from({ length: 5 }, (_, i) => `<span style="flex:1;height:10px;border-radius:10px;background:${i < done ? V('gold') : 'rgba(248,242,231,.2)'}"></span>`).join('')}</div>`;

const col = (x: string, gap = 14, pad = '0 20px 20px') => `<div style="display:flex;flex-direction:column;gap:${gap}px;padding:${pad}">${x}</div>`;
const bar = (title: string, lead: string | null = 'arrow-left', acts = '') =>
  `<div style="min-height:68px;flex:none;display:flex;align-items:center;gap:12px;padding:8px 18px">${lead ? ibtn(lead, '', true) : ''}<span style="flex:1;font-size:${lead ? 21 : 27}px;font-weight:700;letter-spacing:-.02em;line-height:1.2">${title}</span>${acts}</div>`;
const center = (x: string) => `<div style="flex:1;display:flex;flex-direction:column;justify-content:center;align-items:center;text-align:center;gap:16px;padding:24px 28px">${x}</div>`;
const bottom = (x: string) => `<div style="margin-top:auto;flex:none">${col(x, 10, '12px 20px 22px')}</div>`;
const row = (lead: string, title: string, sub: string, right = '', pad = 12) =>
  `<div style="display:flex;align-items:center;gap:13px;padding:${pad}px;background:${V('sf')};border:1px solid ${V('line')};border-radius:22px;min-height:72px">${lead}<span style="flex:1;min-width:0">${T(title, 15, 700, '', 'overflow:hidden;text-overflow:ellipsis;white-space:nowrap')}${T(sub, 12.5, 500, V('t2'))}</span>${right}</div>`;
const head = (t: string, link = '') =>
  `<div style="display:flex;justify-content:space-between;align-items:center">${T(t, 17, 700)}${link ? `<span style="font-size:13px;font-weight:700;color:${V('link')}">${link}</span>` : ''}</div>`;
const chips = (items: string[], on = 0) =>
  `<div style="display:flex;gap:6px;flex-wrap:wrap">${items.map((x, i) => `<span style="min-height:40px;display:inline-flex;align-items:center;padding:0 11px;border-radius:999px;border:1.5px solid ${V(i === on ? 'p' : 'line')};background:${V(i === on ? 'p' : 'sf')};color:${V(i === on ? 'op' : 't')};font-weight:700;font-size:13px;white-space:nowrap">${x}</span>`).join('')}</div>`;
const toggle = (on: boolean) =>
  `<span style="width:52px;height:32px;border-radius:16px;border:2px solid ${V(on ? 'p' : 'edge')};background:${V(on ? 'p' : 'sf2')};position:relative;flex:none;display:block"><span style="position:absolute;top:4px;left:${on ? 24 : 4}px;width:20px;height:20px;border-radius:50%;background:${V(on ? 'op' : 'edge')}"></span></span>`;
const stat = (v: string, l: string) => card(T(v, 21, 700) + T(l, 12, 500, V('t2')), 14, '', 20);

function frame(content: string, nav: number | null, navLabels: string[]) {
  const status = `<div style="height:36px;flex:none;display:flex;align-items:center;justify-content:space-between;padding:0 24px;font-size:13px;font-weight:700"><span>09.41</span><span style="display:flex;gap:7px">${ic('signal', 14)}${ic('wifi', 14)}${ic('battery-full', 17)}</span></div>`;
  let body = `${status}<div style="flex:1;min-height:0;overflow:hidden;display:flex;flex-direction:column">${content}</div>`;
  if (nav !== null) {
    const icons = ['house', 'history', 'square-pen', 'settings'];
    const items = icons.map((i, n) =>
      `<span style="display:flex;flex-direction:column;align-items:center;justify-content:center;gap:4px;width:72px;min-height:54px;font-size:11.5px;font-weight:${n === nav ? 700 : 500};color:${V(n === nav ? 't' : 't2')}"><span style="display:flex;padding:4px 16px;border-radius:999px;background:${n === nav ? V('goldsoft') : 'transparent'}">${ic(i, 21, n === nav ? 2.3 : 1.8)}</span>${navLabels[n]}</span>`);
    const fab = `<span style="width:64px;height:64px;border-radius:50%;border:5px solid ${V('bg')};background:${V('p')};color:${V('op')};display:flex;align-items:center;justify-content:center;box-shadow:${V('sh')}">${ic('plus', 27, 2.6)}</span>`;
    body += `<div style="flex:none;display:flex;justify-content:space-between;align-items:center;padding:8px 8px 14px;background:${V('sf')};border-top:1px solid ${V('line')};border-radius:28px 28px 0 0">${items[0]}${items[1]}<span style="margin-top:-38px;display:flex">${fab}</span>${items[2]}${items[3]}</div>`;
  }
  return `<div style="width:390px;height:844px;overflow:hidden;display:flex;flex-direction:column;background:${V('bg')};color:${V('t')};font-size:15px;line-height:1.5">${body}</div>`;
}

export function screen(name: DemoScreen, lang: Locale): string {
  const w = words[lang];
  const F = (content: string, nav: number | null = null) => frame(content, nav, w.nav);
  const md = (n: number) =>
    `<div style="font-family:var(--mono);font-size:13.5px;line-height:1.7">${w.markdown.slice(0, n).map((l) => `<div style="white-space:pre;min-height:23px;${l.startsWith('#') ? `color:${V('terra')};font-weight:500` : ''}">${l}</div>`).join('')}</div>`;
  const history: [Format, string, string][] = (['DOCX', 'PPTX', 'XLSX', 'PDF', 'DOCX'] as const).map((f, i) => [f, w.files[i], w.dates[i]]);
  const thumb = (tw: number) =>
    `<div style="width:${tw}px;aspect-ratio:3/4;background:#fffdf8;border-radius:12px;padding:14px;display:flex;flex-direction:column;gap:7px;box-shadow:0 18px 30px -18px rgba(0,0,0,.55)">${[70, 100, 92, 96, 60, 100, 88, 40].map((p, i) => `<span style="height:${i === 0 ? 9 : 5}px;width:${p}%;border-radius:3px;background:${i === 0 ? '#16473a' : '#d8cdb9'}"></span>`).join('')}</div>`;
  const avatar = (s: number) =>
    `<span style="width:${s}px;height:${s}px;border-radius:50%;background:${V('gold')};color:${V('ongold')};display:flex;align-items:center;justify-content:center;flex:none;font-weight:700;font-size:19px">A</span>`;

  switch (name) {
    case 'onboarding': {
      const steps = `<div style="display:flex;gap:6px;padding:14px 24px 0">${[0, 1, 2].map((i) => `<span style="flex:1;height:8px;border-radius:8px;background:${V(i < 1 ? 'gold' : 'sf2')}"></span>`).join('')}</div>`;
      const field = `<div style="display:flex;flex-direction:column;gap:7px">${T(w.name, 13, 700)}<span style="display:flex;align-items:center;gap:10px;height:54px;border-radius:18px;border:2px solid ${V('p')};background:${V('sf')};padding:0 16px">${ic('user-round', 19)}Alfiz</span></div>`;
      return F(steps + col(`<div>${mark(64)}</div>${T(w.askName, 32, 700, '', 'letter-spacing:-.03em;line-height:1.15')}${T(w.askNameText, 15, 500, V('t2'))}${field}`, 14, '28px 24px') + bottom(btn(w.next, 'arrow-right', { full: true, h: 56 })));
    }
    case 'home': {
      const greet = `<div style="display:flex;align-items:center;gap:12px;padding:8px 20px 12px">${avatar(48)}<div style="flex:1">${T(w.hello, 20, 700)}${T(w.role, 12.5, 500, V('t2'))}</div>${ibtn('menu', '', true)}</div>`;
      const quota = hero(`<div style="display:flex;justify-content:space-between;align-items:center">${T(w.quotaLeft, 13.5, 500, V('onhero2'))}${pill(w.onDevice, 'gold', 'smartphone')}</div><div style="display:flex;align-items:baseline;gap:8px;margin:6px 0 12px"><span style="font-size:52px;font-weight:700;line-height:1;letter-spacing:-.03em">3</span><span style="font-size:18px;color:${V('onhero2')}">${w.ofFive}</span></div>${segments(3)}${T(w.quotaNote, 12.5, 500, V('onhero2'), 'margin:10px 0 14px')}${btn(w.choose, 'file-up', { kind: 'gold', full: true })}`, 20);
      const formats = `<div style="display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:10px">${(['DOCX', 'PPTX', 'XLSX', 'PDF'] as const).map((f) => `<div style="display:flex;flex-direction:column;align-items:center;gap:6px">${ftile(f, 58)}<span style="font-size:12.5px;font-weight:700">${f}</span></div>`).join('')}</div>`;
      const recent = head(w.recent, w.seeAll) + row(ftile(history[0][0], 46), history[0][1], history[0][2], ic('chevron-right', 19), 10);
      return F(greet + col(quota + btn(w.chooseMany, 'files', { kind: 'secondary', full: true, h: 50 }) + head(w.formats) + formats + recent, 12, '0 20px 12px'), 0);
    }
    case 'confirm': {
      const top = hero(`<div style="display:flex;justify-content:center">${thumb(140)}</div>`);
      const info = row(ftile('DOCX', 46), w.confirmFile, 'DOCX, 1.2 MB', pill(w.ready, 'soft', 'check'));
      const note = `<div style="display:flex;gap:11px;padding:13px 16px;border-radius:18px;background:${V('soft')}">${ic('gauge', 19)}${T(w.remaining, 14)}</div>`;
      const opt = card(`<div style="display:flex;align-items:center;gap:12px"><span style="flex:1">${T(w.wikilink, 15, 700)}${T(w.wikilinkSub, 12.5, 500, V('t2'))}</span>${toggle(false)}</div>`, 16, '', 22);
      return F(bar(w.confirm) + col(top + info + note + opt, 12) + bottom(btn(w.convert, 'wand-sparkles', { full: true, h: 56 })));
    }
    case 'progress': {
      const donut = `<div style="width:220px;height:220px;border-radius:50%;background:conic-gradient(${V('gold')} 0 40%,${V('sf2')} 40% 100%);display:flex;align-items:center;justify-content:center"><div style="width:184px;height:184px;border-radius:50%;background:${V('bg')};display:flex;flex-direction:column;align-items:center;justify-content:center">${T('40%', 44, 700)}${T(w.page, 13, 500, V('t2'))}</div></div>`;
      return F(bar(w.converting, 'x') + center(donut + T(w.progressFile, 19, 700) + T(w.leave, 13.5, 500, V('t2'))) + bottom(btn(w.cancel, null, { kind: 'secondary', full: true })));
    }
    case 'result': {
      const top = hero(`<div style="display:flex;gap:14px;align-items:center"><span style="width:52px;height:52px;border-radius:50%;background:${V('gold')};color:${V('ongold')};display:flex;align-items:center;justify-content:center;flex:none">${ic('check', 28, 3)}</span><span style="flex:1;min-width:0">${T(w.done, 22, 700)}${T(w.doneSub, 13, 500, V('onhero2'))}</span></div>`, 18, 26);
      const stats = `<div style="display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:10px">${stat(w.seconds, w.duration)}${stat(w.charCount, w.characters)}${stat('3', w.images)}</div>`;
      const acts = btn(w.seePreview, 'eye', { full: true }) + `<div style="display:grid;grid-template-columns:1fr 1fr;gap:10px">${btn(w.copy, 'copy', { kind: 'secondary', full: true })}${btn(w.share, 'share-2', { kind: 'secondary', full: true })}</div>`;
      return F(bar(w.result, 'x') + col(top + stats + card(md(6), 16, '', 22), 12) + bottom(acts));
    }
    case 'preview': {
      const seg = `<div style="display:grid;grid-template-columns:1fr 1fr;gap:4px;padding:5px;background:${V('sf2')};border-radius:999px">${[['eye', 'Preview', true], ['code', 'Markdown', false]].map(([i, l, on]) => `<span style="height:44px;border-radius:999px;background:${on ? V('p') : 'transparent'};color:${on ? V('op') : V('t')};font-weight:700;display:flex;gap:8px;align-items:center;justify-content:center">${ic(i as string, 18)}${l}</span>`).join('')}</div>`;
      const cell = (x: string, b = false) => `<div style="border-bottom:1px solid ${V('line')};padding:8px 12px;${b ? `background:${V('sf2')};font-weight:700` : ''}">${x}</div>`;
      const s = w.sample;
      const doc = T(s.title, 26, 700) + T(s.text) + T(s.h1, 20, 700) + `<div style="display:grid;grid-template-columns:1fr 1fr;border:1px solid ${V('line')};border-radius:16px;overflow:hidden">${cell(s.colA, true)}${cell(s.colB, true)}${cell('A')}${cell(s.a)}${cell('B')}${cell(s.b)}</div>` + T(s.h2, 20, 700) + `<ul style="padding-left:20px"><li>${s.li1}</li><li>${s.li2}</li></ul>`;
      const acts = `<div style="display:flex;gap:10px">${btn(w.copy, 'copy', { x: 'flex:1', h: 56 })}${ibtn('share-2', '', true, 56)}${ibtn('pencil', '', true, 56)}</div>`;
      return F(bar(w.previewTitle) + col(T(w.mdName, 13, 700, V('t2')) + seg + card(col(doc, 11, '0'), 20), 12) + bottom(acts));
    }
    case 'history':
    case 'empty': {
      if (name === 'empty') {
        const art = `<div style="width:140px;height:140px;border-radius:50%;background:${V('goldsoft')};display:flex;align-items:center;justify-content:center">${mark(80)}</div>`;
        return F(bar(w.history, null) + center(art + T(w.emptyTitle, 22, 700) + T(w.emptyText, 15, 500, V('t2')) + btn(w.choose, 'file-up')), 1);
      }
      const search = `<span style="display:flex;align-items:center;gap:10px;height:52px;padding:0 18px;border:1.5px solid ${V('edge')};border-radius:999px;background:${V('sf')};color:${V('t2')}">${ic('search', 19)}${w.searchName}</span>`;
      const rows = history.map(([f, n, date]) => row(ftile(f, 46), n, date, ibtn('trash-2', V('t2')), 11)).join('');
      return F(bar(w.history, null, ibtn('combine', '', true)) + col(search + chips(w.periods) + chips([w.all, 'DOCX', 'PPTX', 'XLSX', 'PDF']) + rows, 10), 1);
    }
    case 'merge': {
      const rows = history.slice(0, 3).map(([f, n], j) => row(ftile(f, 46), n, `${w.order} ${j + 1}`, ibtn('grip-vertical', V('t2')))).join('');
      const field = `<div style="display:flex;flex-direction:column;gap:7px">${T(w.resultTitle, 13, 700)}<span style="display:flex;align-items:center;height:54px;border-radius:18px;border:1.5px solid ${V('edge')};background:${V('sf')};padding:0 16px">${w.mergeName}</span></div>`;
      const opt = card(`<div style="display:flex;align-items:center;gap:12px"><span style="flex:1">${T(w.autoToc, 15, 700)}${T(w.autoTocSub, 12.5, 500, V('t2'))}</span>${toggle(true)}</div>`, 16, '', 22);
      return F(bar(w.merge) + col(field + head(w.docOrder) + T(w.dragHint, 13, 500, V('t2')) + rows + opt, 11) + bottom(btn(w.mergeButton, 'combine', { full: true, h: 56 })));
    }
    case 'editor': {
      const tools = `<div style="display:flex;gap:4px;padding:6px 10px;border-radius:999px;background:linear-gradient(150deg,${V('hero1')},${V('hero2')})">${['bold', 'italic', 'heading', 'table', 'link'].map((i) => ibtn(i, V('onhero'))).join('')}</div>`;
      return F(bar(w.editor, null, pill(w.saved, 'soft', 'check')) + col(T(w.mdName, 13, 700, V('t2')) + card(md(w.markdown.length), 20), 10) + `<div style="margin-top:auto;display:flex;justify-content:center;padding:12px 12px 16px">${tools}</div>`, 2);
    }
    case 'settings': {
      const li = (i: string, t: string, right: string) => `<div style="display:flex;align-items:center;gap:12px;min-height:50px;padding:4px 14px;border-bottom:1px solid ${V('line')}">${tile(i, 'soft', 't', 34)}<span style="flex:1;min-width:0">${T(t, 14.5, 700)}</span>${right}</div>`;
      const group = (h: string, x: string) => `<div style="display:flex;flex-direction:column;gap:6px">${T(h, 14, 700)}<div style="background:${V('sf')};border:1px solid ${V('line')};border-radius:22px;overflow:hidden">${x}</div></div>`;
      const profile = hero(`<div style="display:flex;gap:14px;align-items:center">${avatar(52)}<span style="flex:1">${T('Alfiz', 19, 700)}${T(w.role, 13, 500, V('onhero2'))}</span>${ibtn('pencil', V('onhero'))}</div>`, 14, 26);
      const theme = card(T(w.themeLabel, 13, 700) + '<div style="height:6px"></div>' + chips(w.themes, 2) + '<div style="height:10px"></div>' + T(w.languageLabel, 13, 700) + '<div style="height:6px"></div>' + chips(w.languages, 0), 14, '', 22);
      const conv = group(w.conversion, li('image', w.wikilink, toggle(false)) + li('bell', w.notify, toggle(true)));
      const data = group(w.data, li('trash-2', `<span style="color:${V('err')}">${w.deleteAll}</span>`, ic('chevron-right', 18)));
      return F(bar(w.settings, null) + col(profile + theme + conv + data, 8, '0 18px 8px'), 3);
    }
    case 'error': {
      const art = `<div style="width:150px;height:150px;border-radius:50%;background:${V('errsoft')};display:flex;align-items:center;justify-content:center;color:${V('err')}">${ic('scan-line', 66, 1.5)}</div>`;
      return F(bar(w.conversion, 'x') + center(art + T(w.scanTitle, 24, 700) + T(w.scanText, 15, 500, V('t2'))) + bottom(btn(w.chooseOther, 'file-up', { full: true, h: 56 })));
    }
  }
}
