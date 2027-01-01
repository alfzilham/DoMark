import { describe, expect, it } from 'vitest';
import { renderCodeEmail } from '../server/email.js';

describe('code email', () => {
  it.each(['sign-in', 'email-verification', 'forget-password', 'change-email'] as const)('has a branded and a plain version for %s', (kind) => {
    const mail = renderCodeEmail('482913', kind);
    expect(mail.subject).toMatch(/DoMark|kata sandi|email/i);
    for (const body of [mail.html, mail.text]) {
      expect(body).toContain('482913');
      expect(body).toContain('10 menit');
      expect(body).toContain('10 minutes');
    }
    expect(mail.html).toContain('https://domark.xyz/brand/mark-light.png');
    expect(mail.html).toContain('alt="DoMark"');
    expect(mail.html).not.toMatch(/<script|<link|@import/i);
    expect(mail.text).not.toContain('<');
  });

  it('never puts markup from the code into the message', () => {
    expect(renderCodeEmail('<b>1</b>', 'sign-in').html).not.toContain('<b>1</b>');
  });
});
