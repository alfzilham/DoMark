import type { Metadata } from 'next';
import { LegalDraftPage } from '@/components/legal-draft-page';

export const metadata: Metadata = { title: 'Privacy Policy | DoMark', robots: { index: false, follow: false } };

export default function PrivacyPage() {
  return <LegalDraftPage kind="privacy" />;
}
