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
  /** OAuth client id(s) whose Google ID tokens are accepted. Google is off without one. */
  googleClientId?: string;
}

/**
 * A Google token is only needed while it is being verified. It also carries the profile
 * picture link, so no provider token is ever written to the account row.
 */
const NO_PROVIDER_TOKENS = {
  idToken: null,
  accessToken: null,
  refreshToken: null,
  accessTokenExpiresAt: null,
  refreshTokenExpiresAt: null,
};
const dropProviderTokens = async (account: Record<string, unknown>) => ({ data: { ...account, ...NO_PROVIDER_TOKENS } });

export function authOptions(d: AuthDeps) {
  const googleClientIds = d.googleClientId?.split(',').map((v) => v.trim()).filter(Boolean) ?? [];
  return {
    // The app sends the ID token it got from Android, so no client secret and no redirect.
    // Accounts are linked by email only when Google says it is verified, and only to
    // accounts that verified their own email (Better Auth's defaults).
    socialProviders: googleClientIds.length
      ? {
          google: {
            clientId: googleClientIds,
            requireEmailVerification: true,
            // The profile picture is not needed, so it is not stored.
            mapProfileToUser: () => ({ image: undefined }),
          },
        }
      : {},
    // Every way an account row is written goes through these: sign-up, sign-in and linking.
    databaseHooks: {
      account: { create: { before: dropProviderTokens }, update: { before: dropProviderTokens } },
    },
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
        '/sign-in/social': { window: 60, max: 10 }, '/sign-in/email-otp': { window: 60, max: 5 },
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
        // A code signs in an existing account (web account deletion); it never creates one.
        disableSignUp: true,
        storeOTP: 'hashed',
        changeEmail: { enabled: true },
        sendVerificationOTP: ({ email, otp, type }) => d.sendCode(email, otp, type as CodeKind),
      }),
    ],
  };
}

export const createAuth = (d: AuthDeps) => betterAuth(authOptions(d));
export type Auth = ReturnType<typeof createAuth>;
