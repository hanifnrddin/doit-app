import { createRemoteJWKSet, importPKCS8, jwtVerify, SignJWT } from "jose";
import { Galat } from "./galat";

interface AkunLayanan {
  client_email: string;
  private_key: string;
}

const kunciFirebase = createRemoteJWKSet(
  new URL(
    "https://www.googleapis.com/service_accounts/v1/jwk/securetoken@system.gserviceaccount.com",
  ),
);

/** Memeriksa ID token Firebase dan mengembalikan uid-nya. */
export async function uidDariPermintaan(
  permintaan: Request,
  env: Env,
): Promise<string> {
  const token = permintaan.headers.get("Authorization")?.replace(/^Bearer /, "");
  if (!token) throw new Galat(401, "Masuk dulu untuk melanjutkan.");
  try {
    const { payload } = await jwtVerify(token, kunciFirebase, {
      algorithms: ["RS256"],
      audience: env.FIREBASE_PROJECT_ID,
      issuer: `https://securetoken.google.com/${env.FIREBASE_PROJECT_ID}`,
    });
    if (!payload.sub) throw new Error("sub kosong");
    return payload.sub;
  } catch {
    throw new Galat(401, "Sesimu sudah berakhir. Masuk lagi, ya.");
  }
}

// Token akses milik Worker sendiri, bukan milik pengguna, jadi aman dipakai
// bersama antar permintaan.
let tokenAkses: { nilai: string; sampai: number } | undefined;

/** Token akses Google untuk Firestore dan FCM. */
export async function tokenGoogle(env: Env): Promise<string> {
  const kini = Math.floor(Date.now() / 1000);
  if (tokenAkses && tokenAkses.sampai > kini + 60) return tokenAkses.nilai;
  const akun = JSON.parse(env.FIREBASE_SERVICE_ACCOUNT) as AkunLayanan;
  const kunci = await importPKCS8(akun.private_key, "RS256");
  const pernyataan = await new SignJWT({
    scope:
      "https://www.googleapis.com/auth/datastore https://www.googleapis.com/auth/firebase.messaging",
  })
    .setProtectedHeader({ alg: "RS256", typ: "JWT" })
    .setIssuer(akun.client_email)
    .setAudience("https://oauth2.googleapis.com/token")
    .setIssuedAt(kini)
    .setExpirationTime(kini + 3600)
    .sign(kunci);
  const balasan = await fetch("https://oauth2.googleapis.com/token", {
    method: "POST",
    body: new URLSearchParams({
      grant_type: "urn:ietf:params:oauth:grant-type:jwt-bearer",
      assertion: pernyataan,
    }),
  });
  if (!balasan.ok) throw new Error(`Token Google gagal: ${balasan.status}`);
  const isi = await balasan.json<{ access_token: string; expires_in: number }>();
  tokenAkses = { nilai: isi.access_token, sampai: kini + isi.expires_in };
  return isi.access_token;
}
