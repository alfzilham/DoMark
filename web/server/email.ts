import { Resend } from 'resend';
import type { CodeKind } from './auth.js';

const SUBJECT: Record<CodeKind, string> = {
  'sign-in': 'Kode masuk DoMark / DoMark sign-in code',
  'email-verification': 'Kode verifikasi DoMark / DoMark verification code',
  'forget-password': 'Kode atur ulang kata sandi / Password reset code',
  'change-email': 'Kode ganti email / Email change code',
};

export function resendSender(apiKey: string, from: string) {
  const resend = new Resend(apiKey);
  return async (to: string, code: string, kind: CodeKind): Promise<void> => {
    const { error } = await resend.emails.send({
      from,
      to,
      subject: SUBJECT[kind],
      text: `${code}\n\nBerlaku 10 menit. Abaikan jika Anda tidak memintanya.\nValid for 10 minutes. Ignore this message if you did not ask for it.`,
    });
    // The provider error can contain the address; keep only its name in logs.
    if (error) throw new Error(`email_failed:${error.name}`);
  };
}
