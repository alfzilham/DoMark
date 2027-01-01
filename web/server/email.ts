import { Resend } from 'resend';
import type { CodeKind } from './auth.js';

const SUBJECT: Record<CodeKind, string> = {
  'sign-in': 'Kode masuk DoMark / DoMark sign-in code',
  'email-verification': 'Kode verifikasi DoMark / DoMark verification code',
  'forget-password': 'Kode atur ulang kata sandi / Password reset code',
  'change-email': 'Kode ganti email / Email change code',
};

const LOGO = 'https://domark.xyz/brand/mark-light.png';

const PURPOSE: Record<CodeKind, [string, string]> = {
  'sign-in': ['Masukkan kode ini untuk masuk.', 'Enter this code to sign in.'],
  'email-verification': ['Masukkan kode ini untuk memverifikasi email Anda.', 'Enter this code to verify your email.'],
  'forget-password': ['Masukkan kode ini untuk mengatur ulang kata sandi.', 'Enter this code to reset your password.'],
  'change-email': ['Masukkan kode ini untuk mengganti email.', 'Enter this code to change your email.'],
};

const NOTE_ID = 'Berlaku 10 menit. Abaikan jika Anda tidak memintanya.';
const NOTE_EN = 'Valid for 10 minutes. Ignore this message if you did not ask for it.';

const escapeHtml = (v: string) => v.replace(/[&<>"]/g, (c) => `&#${c.charCodeAt(0)};`);

/** Both languages in one message, since the server does not know which one the reader uses. */
export function renderCodeEmail(code: string, kind: CodeKind) {
  const [id, en] = PURPOSE[kind];
  const text = `DoMark\n\n${id}\n${en}\n\n${code}\n\n${NOTE_ID}\n${NOTE_EN}\n\ndomark.xyz`;
  // Tables and inline styles: mail apps ignore stylesheets and scripts.
  const html = `<!doctype html>
<html lang="id"><body style="margin:0;padding:0;background:#f3ebe0">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#f3ebe0;font-family:Arial,Helvetica,sans-serif;color:#12291f">
<tr><td align="center" style="padding:32px 16px">
<table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:440px;background:#fffdf8;border-radius:24px;overflow:hidden">
<tr><td style="background:#16473a;padding:24px 28px">
<img src="${LOGO}" alt="DoMark" height="40" style="display:inline-block;vertical-align:middle;border:0;background:#fffdf8;border-radius:10px;padding:4px">
<span style="vertical-align:middle;margin-left:10px;color:#f8f2e7;font-size:22px;font-weight:bold">DoMark</span></td></tr>
<tr><td style="padding:28px">
<p style="margin:0 0 4px;font-size:16px;line-height:1.5">${id}</p>
<p style="margin:0 0 20px;font-size:14px;line-height:1.5;color:#5b6b63">${en}</p>
<p style="margin:0 0 20px;padding:18px;background:#fbefd3;border-radius:16px;text-align:center;font-size:34px;font-weight:bold;letter-spacing:8px">${escapeHtml(code)}</p>
<p style="margin:0;font-size:13px;line-height:1.5;color:#5b6b63">${NOTE_ID}<br>${NOTE_EN}</p>
</td></tr>
<tr><td style="padding:16px 28px 24px;border-top:1px solid #e2d6c0;font-size:12px;color:#5b6b63"><a href="https://domark.xyz" style="color:#16473a">domark.xyz</a></td></tr>
</table></td></tr></table></body></html>`;
  return { subject: SUBJECT[kind], text, html };
}

export function resendSender(apiKey: string, from: string) {
  const resend = new Resend(apiKey);
  return async (to: string, code: string, kind: CodeKind): Promise<void> => {
    const { error } = await resend.emails.send({ from, to, ...renderCodeEmail(code, kind) });
    // The provider error can contain the address; keep only its name in logs.
    if (error) throw new Error(`email_failed:${error.name}`);
  };
}
