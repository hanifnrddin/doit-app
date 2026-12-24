import { baca } from "./firestore";
import { Galat } from "./galat";

const BATAS = 1_500_000;
const UMUR_KTM = 30 * 24 * 60 * 60;

type Jenis = "profil" | "ktm";
interface Meta {
  uid: string;
  jenis: Jenis;
}

export async function simpanFoto(
  env: Env,
  uid: string,
  jenis: string,
  permintaan: Request,
): Promise<Response> {
  if (jenis !== "profil" && jenis !== "ktm") {
    throw new Galat(404, "Jenis foto tidak dikenal.");
  }
  const panjang = Number(permintaan.headers.get("Content-Length") ?? BATAS + 1);
  if (panjang > BATAS) throw new Galat(413, "Fotonya terlalu besar.");
  const isi = await permintaan.arrayBuffer();
  const awal = new Uint8Array(isi.slice(0, 3));
  if (isi.byteLength > BATAS) throw new Galat(413, "Fotonya terlalu besar.");
  if (awal[0] !== 0xff || awal[1] !== 0xd8 || awal[2] !== 0xff) {
    throw new Galat(415, "Foto harus berupa JPEG.");
  }
  const id = `${jenis}-${crypto.randomUUID()}`;
  await env.FOTO.put(id, isi, {
    metadata: { uid, jenis } satisfies Meta,
    // KTM tetap terhapus walaupun Admin lupa meninjau.
    ...(jenis === "ktm" ? { expirationTtl: UMUR_KTM } : {}),
  });
  return Response.json({ id }, { status: 201 });
}

const adalahAdmin = async (env: Env, uid: string) =>
  (await baca(env, `admin/${uid}`)) !== null;

export async function muatFoto(
  env: Env,
  uid: string,
  id: string,
): Promise<Response> {
  const { value, metadata } = await env.FOTO.getWithMetadata<Meta>(id, "stream");
  const boleh =
    value &&
    metadata &&
    (metadata.jenis === "profil" ||
      metadata.uid === uid ||
      (await adalahAdmin(env, uid)));
  if (!boleh) throw new Galat(404, "Foto tidak ditemukan.");
  return new Response(value, {
    headers: {
      "Content-Type": "image/jpeg",
      "Cache-Control":
        metadata.jenis === "profil" ? "private, max-age=86400" : "no-store",
    },
  });
}

export async function hapusFoto(
  env: Env,
  uid: string,
  id: string,
): Promise<Response> {
  const { value, metadata } = await env.FOTO.getWithMetadata<Meta>(id, "stream");
  await value?.cancel();
  if (value) {
    const boleh =
      metadata?.uid === uid ||
      (metadata?.jenis === "ktm" && (await adalahAdmin(env, uid)));
    if (!boleh) throw new Galat(404, "Foto tidak ditemukan.");
    await env.FOTO.delete(id);
  }
  return new Response(null, { status: 204 });
}
