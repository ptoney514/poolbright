const PASSWORD_ALGORITHM = "pbkdf2_sha256";
// Cloudflare Workers WebCrypto currently rejects PBKDF2 iteration counts >100k.
const PASSWORD_ITERATIONS = 100_000;
const MAX_SUPPORTED_PBKDF2_ITERATIONS = 100_000;
const PASSWORD_SALT_BYTES = 16;
const PASSWORD_HASH_BYTES = 32;
const RESET_TOKEN_BYTES = 32;
const SESSION_TOKEN_BYTES = 48;

function bytesToHex(bytes: Uint8Array): string {
  return Array.from(bytes, (byte) => byte.toString(16).padStart(2, "0")).join("");
}

function hexToBytes(hex: string): Uint8Array {
  if (hex.length % 2 !== 0) {
    throw new Error("Invalid hex string length");
  }

  const bytes = new Uint8Array(hex.length / 2);
  for (let i = 0; i < bytes.length; i++) {
    const value = Number.parseInt(hex.slice(i * 2, i * 2 + 2), 16);
    if (Number.isNaN(value)) {
      throw new Error("Invalid hex string value");
    }
    bytes[i] = value;
  }
  return bytes;
}

function timingSafeEqual(a: Uint8Array, b: Uint8Array): boolean {
  if (a.length !== b.length) {
    return false;
  }

  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff === 0;
}

async function derivePasswordHash(
  password: string,
  salt: Uint8Array,
  iterations: number
): Promise<Uint8Array> {
  const saltBuffer = new Uint8Array(salt.length);
  saltBuffer.set(salt);

  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(password),
    "PBKDF2",
    false,
    ["deriveBits"]
  );

  const bits = await crypto.subtle.deriveBits(
    {
      name: "PBKDF2",
      hash: "SHA-256",
      iterations,
      salt: saltBuffer,
    },
    key,
    PASSWORD_HASH_BYTES * 8
  );

  return new Uint8Array(bits);
}

export async function hashPassword(password: string): Promise<string> {
  const salt = crypto.getRandomValues(new Uint8Array(PASSWORD_SALT_BYTES));
  const hash = await derivePasswordHash(password, salt, PASSWORD_ITERATIONS);
  return `${PASSWORD_ALGORITHM}$${PASSWORD_ITERATIONS}$${bytesToHex(salt)}$${bytesToHex(hash)}`;
}

export async function verifyPassword(
  password: string,
  encodedHash: string | null | undefined
): Promise<boolean> {
  if (!encodedHash) {
    return false;
  }

  const [algorithm, iterationText, saltHex, hashHex] = encodedHash.split("$");
  if (!algorithm || !iterationText || !saltHex || !hashHex) {
    return false;
  }

  if (algorithm !== PASSWORD_ALGORITHM) {
    return false;
  }

  const iterations = Number.parseInt(iterationText, 10);
  if (
    !Number.isInteger(iterations) ||
    iterations < 10_000 ||
    iterations > MAX_SUPPORTED_PBKDF2_ITERATIONS
  ) {
    return false;
  }

  try {
    const salt = hexToBytes(saltHex);
    const expectedHash = hexToBytes(hashHex);
    const actualHash = await derivePasswordHash(password, salt, iterations);
    return timingSafeEqual(expectedHash, actualHash);
  } catch {
    return false;
  }
}

export function generateResetToken(): string {
  const tokenBytes = crypto.getRandomValues(new Uint8Array(RESET_TOKEN_BYTES));
  return bytesToHex(tokenBytes);
}

export function generateSessionToken(): string {
  const tokenBytes = crypto.getRandomValues(new Uint8Array(SESSION_TOKEN_BYTES));
  return bytesToHex(tokenBytes);
}

export async function sha256Hex(input: string): Promise<string> {
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(input));
  return bytesToHex(new Uint8Array(digest));
}

export function normalizeEmail(email: string): string {
  return email.trim().toLowerCase();
}

export function isValidEmail(email: string): boolean {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}
