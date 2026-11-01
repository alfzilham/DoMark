import type { Metadata } from 'next';
import { LegalDraftPage } from '@/components/legal-draft-page';

export const metadata: Metadata = { title: 'Terms of Service | DoMark', robots: { index: false, follow: false } };

export default function TermsPage() {
  return <LegalDraftPage kind="terms" />;
}
