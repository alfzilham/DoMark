type ThemeLogoProps = {
  asset?: 'logo-lockup' | 'logo-mark';
  className?: string;
};

export function ThemeLogo({ asset = 'logo-lockup', className = '' }: ThemeLogoProps) {
  return <span aria-hidden="true" className={`theme-logo theme-logo-${asset} ${className}`} />;
}
