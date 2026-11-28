/**
 * A same-site path to send the user to after sign-in, or the fallback.
 * Rejects full URLs and anything a browser could read as another site ("//evil.com", "/\evil.com", "@evil.com").
 */
export function safeReturnPath(value: string | null | undefined, fallback = '/staff'): string {
  if (!value || !value.startsWith('/') || value.startsWith('//') || value.includes('\\')) return fallback;
  return value;
}
