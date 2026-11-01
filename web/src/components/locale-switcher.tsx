'use client';

import { Check, ChevronDown, Globe } from 'lucide-react';
import { useLocale, useTranslations } from 'next-intl';
import { Select } from '@animate-ui/react/primitives/base-ui/select';
import { usePathname, useRouter } from '@/i18n/navigation';
import type { AppLocale } from '@/i18n/routing';

const options = [
  { value: 'id', label: 'Indonesia' },
  { value: 'en', label: 'English' },
] as const;

export function LocaleSwitcher() {
  const locale = useLocale() as AppLocale;
  const pathname = usePathname();
  const router = useRouter();
  const t = useTranslations('navigation');

  return (
    <Select.Root
      value={locale}
      items={options.map((option) => ({ ...option }))}
      onValueChange={(value: string | null) => {
        if (value === 'id' || value === 'en') {
          router.replace(pathname, { locale: value });
        }
      }}
    >
      <Select.Trigger className="locale-trigger" aria-label={t('language')}>
        <Globe aria-hidden="true" size={18} />
        <span className="locale-full">{locale === 'id' ? 'Indonesia' : 'English'}</span>
        <span className="locale-short">{locale.toUpperCase()}</span>
        <ChevronDown aria-hidden="true" size={16} />
      </Select.Trigger>
      <Select.Portal>
        <Select.Positioner alignItemWithTrigger={false} sideOffset={6}>
          <Select.Popup className="locale-popup">
            <Select.List>
              {options.map((option) => (
                <Select.Item className="locale-option" key={option.value} value={option.value}>
                  <Select.ItemText>{option.label}</Select.ItemText>
                  <Select.ItemIndicator aria-hidden="true"><Check size={14} /></Select.ItemIndicator>
                </Select.Item>
              ))}
            </Select.List>
          </Select.Popup>
        </Select.Positioner>
      </Select.Portal>
    </Select.Root>
  );
}
