import type { ReactNode } from 'react';

function inlineMarkdown(text: string): ReactNode[] {
  const pattern = /(\[([^\]]+)\]\((https?:\/\/[^\s)]+)\)|`([^`]+)`|\*\*([^*]+)\*\*|\*([^*]+)\*)/g;
  const result: ReactNode[] = [];
  let cursor = 0;
  for (const match of text.matchAll(pattern)) {
    const start = match.index ?? 0;
    if (start > cursor) result.push(text.slice(cursor, start));
    if (match[2] && match[3]) {
      let safeUrl: string | null = null;
      try {
        const parsed = new URL(match[3]);
        if (parsed.protocol === 'https:' || parsed.protocol === 'http:') safeUrl = parsed.href;
      } catch { /* URL eksternal yang tidak valid tetap menjadi teks. */ }
      result.push(safeUrl ? <a href={safeUrl} rel="noopener noreferrer" key={start}>{match[2]}</a> : match[2]);
    } else if (match[4]) result.push(<code key={start}>{match[4]}</code>);
    else if (match[5]) result.push(<strong key={start}>{match[5]}</strong>);
    else if (match[6]) result.push(<em key={start}>{match[6]}</em>);
    cursor = start + match[0].length;
  }
  if (cursor < text.length) result.push(text.slice(cursor));
  return result;
}

export function ReleaseMarkdown({ source }: { source: string }) {
  const blocks: ReactNode[] = [];
  let paragraph: string[] = [];
  let list: string[] = [];
  const flushParagraph = () => {
    if (paragraph.length) blocks.push(<p key={`p-${blocks.length}`}>{inlineMarkdown(paragraph.join(' '))}</p>);
    paragraph = [];
  };
  const flushList = () => {
    if (list.length) blocks.push(<ul key={`ul-${blocks.length}`}>{list.map((line, index) => <li key={index}>{inlineMarkdown(line)}</li>)}</ul>);
    list = [];
  };

  for (const [index, rawLine] of source.replaceAll('\r\n', '\n').split('\n').entries()) {
    const line = rawLine.trim();
    if (!line) { flushParagraph(); flushList(); continue; }
    const heading = /^(#{1,3})\s+(.+)$/.exec(line);
    if (heading) {
      flushParagraph(); flushList();
      const content = inlineMarkdown(heading[2]);
      if (heading[1].length === 1) blocks.push(<h2 key={`h-${index}`}>{content}</h2>);
      else if (heading[1].length === 2) blocks.push(<h3 key={`h-${index}`}>{content}</h3>);
      else blocks.push(<h4 key={`h-${index}`}>{content}</h4>);
      continue;
    }
    const bullet = /^(?:[-*+] |\d+\. )(.+)$/.exec(line);
    if (bullet) { flushParagraph(); list.push(bullet[1]); continue; }
    flushList(); paragraph.push(line);
  }
  flushParagraph(); flushList();
  return <div className="release-markdown">{blocks}</div>;
}
