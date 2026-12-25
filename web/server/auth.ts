import { betterAuth } from 'better-auth';
import { bearer, emailOTP } from 'better-auth/plugins';

export type CodeKind = 'sign-in' | 'email-verification' | 'forget-password' | 'change-email';

export interface AuthDeps {
  database: unknown;
  baseUrl: string;
  secret: string;
  sendCode: (email: string, code: string, kind: CodeKind) => Promise<void>;
  /** Runs before an account is removed; throwing keeps the account. */
  beforeDelete: (userId: string) => Promise<void>;
  rateLimit?: boolean;
}

export function authOptions(d: AuthDeps) {
  return {
    database: d.database as never,
    baseURL: d.baseUrl,
    secret: d.secret,
    trustedOrigins: [d.baseUrl],
    emailAndPassword: {
      enabled: true,
      requireEmailVerification: true,
      minPasswordLength: 8,
      revokeSessionsOnPasswordReset: true,
    },
    emailVerification: { autoSignInAfterVerification: true },
    user: { deleteUser: { enabled: true, beforeDelete: async (user: { id: string }) => d.beforeDelete(user.id) } },
    session: { expiresIn: 60 * 60 * 24 * 30, updateAge: 60 * 60 * 24 },
    rateLimit: {
      enabled: d.rateLimit ?? true,
      storage: 'database' as const,
      window: 60,
      max: 100,
      customRules: {
        '/sign-in/email': { window: 60, max: 5 },
        '/sign-up/email': { window: 60, max: 5 },
        '/email-otp/*': { window: 60, max: 5 },
        '/delete-user': { window: 60, max: 3 },
      },
    },
    plugins: [
      bearer(),
      emailOTP({
        overrideDefaultEmailVerification: true,
        sendVerificationOnSignUp: true,
        expiresIn: 600,
        allowedAttempts: 5,
        storeOTP: 'hashed',
        changeEmail: { enabled: true },
        sendVerificationOTP: ({ email, otp, type }) => d.sendCode(email, otp, type as CodeKind),
      }),
    ],
  };
}

export const createAuth = (d: AuthDeps) => betterAuth(authOptions(d));
export type Auth = ReturnType<typeof createAuth>;
