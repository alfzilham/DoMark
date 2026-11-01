import type { CSSProperties, HTMLAttributes, ReactNode } from 'react';

type TextProps = { children: ReactNode; className?: string };

export function TechText({ children, className }: TextProps) {
  return <h1 className={`tech-text ${className ?? ''}`}>{children}</h1>;
}

export function FoldText({ children, className }: TextProps) {
  return <p className={`fold-text ${className ?? ''}`}>{children}</p>;
}

export function SplitText({ children, className, ...props }: Omit<HTMLAttributes<HTMLParagraphElement>, 'children'> & { children: string }) {
  return (
    <p className={`split-text ${className ?? ''}`} aria-label={children} {...props}>
      <span aria-hidden="true" className="split-text-content">
        {[...children].map((character, index) => (
          <span className="split-glyph" key={`${index}-${character}`} style={{ '--split-delay': `${index * 4}ms` } as CSSProperties}>
            {character === ' ' ? '\u00a0' : character}
          </span>
        ))}
      </span>
    </p>
  );
}
