import { createHmac, timingSafeEqual } from 'node:crypto';
import { revalidateReleases } from '@/lib/releases/revalidate';

export const runtime = 'nodejs';

function validSignature(rawBody: string, header: string | null, secret: string): boolean {
  if (!header || !/^sha256=[a-f0-9]{64}$/i.test(header)) return false;
  const expected = Buffer.from(`sha256=${createHmac('sha256', secret).update(rawBody).digest('hex')}`);
  const received = Buffer.from(header);
  return expected.length === received.length && timingSafeEqual(expected, received);
}

export async function POST(request: Request) {
  const secret = process.env.GITHUB_WEBHOOK_SECRET;
  if (!secret) return new Response('Server misconfigured', { status: 500 });

  const rawBody = await request.text();
  if (!validSignature(rawBody, request.headers.get('x-hub-signature-256'), secret)) {
    return new Response('Invalid signature', { status: 401 });
  }

  const event = request.headers.get('x-github-event');
  if (event === 'ping') return new Response('ok', { status: 200 });
  if (event === 'release') {
    try {
      JSON.parse(rawBody);
    } catch {
      return new Response('Invalid payload', { status: 400 });
    }
    revalidateReleases();
  }
  return new Response('ok', { status: 200 });
}
