import { appFromEnv } from '../server/env.js';

let app: ReturnType<typeof appFromEnv> | null = null;

export default {
  async fetch(request: Request): Promise<Response> {
    try {
      app ??= appFromEnv();
    } catch (e) {
      console.error('api_config', e instanceof Error ? e.message : 'unknown');
      return Response.json({ error: 'not_configured' }, { status: 503 });
    }
    return app(request);
  },
};
