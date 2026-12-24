import { tokenGoogle } from "./google";

export type Nilai =
  | null
  | boolean
  | number
  | string
  | Date
  | Nilai[]
  | { [kunci: string]: Nilai };
export type Data = { [kunci: string]: Nilai };

type Mentah = Record<string, unknown>;

export interface Dokumen {
  id: string;
  data: Data;
  updateTime: string;
}

export function bungkus(n: Nilai): Mentah {
  if (n === null) return { nullValue: null };
  if (typeof n === "boolean") return { booleanValue: n };
  if (typeof n === "string") return { stringValue: n };
  if (typeof n === "number") {
    return Number.isInteger(n)
      ? { integerValue: String(n) }
      : { doubleValue: n };
  }
  if (n instanceof Date) return { timestampValue: n.toISOString() };
  if (Array.isArray(n)) return { arrayValue: { values: n.map(bungkus) } };
  return { mapValue: { fields: bungkusSemua(n) } };
}

const bungkusSemua = (d: Data): Mentah =>
  Object.fromEntries(Object.entries(d).map(([k, v]) => [k, bungkus(v)]));

export function buka(m: Mentah): Nilai {
  if ("booleanValue" in m) return m.booleanValue as boolean;
  if ("stringValue" in m) return m.stringValue as string;
  if ("integerValue" in m) return Number(m.integerValue);
  if ("doubleValue" in m) return Number(m.doubleValue);
  if ("timestampValue" in m) return new Date(m.timestampValue as string);
  if ("arrayValue" in m) {
    return ((m.arrayValue as { values?: Mentah[] }).values ?? []).map(buka);
  }
  if ("mapValue" in m) {
    return bukaSemua((m.mapValue as { fields?: Mentah }).fields ?? {});
  }
  return null;
}

const bukaSemua = (f: Mentah): Data =>
  Object.fromEntries(Object.entries(f).map(([k, v]) => [k, buka(v as Mentah)]));

const akar = (env: Env) =>
  `projects/${env.FIREBASE_PROJECT_ID}/databases/(default)/documents`;

async function panggil(
  env: Env,
  jalur: string,
  opsi: RequestInit = {},
): Promise<Response> {
  return fetch(`https://firestore.googleapis.com/v1/${jalur}`, {
    ...opsi,
    headers: {
      Authorization: `Bearer ${await tokenGoogle(env)}`,
      "Content-Type": "application/json",
    },
  });
}

interface DokumenMentah {
  name: string;
  fields?: Mentah;
  updateTime: string;
}

const rapikan = (d: DokumenMentah): Dokumen => ({
  id: d.name.slice(d.name.lastIndexOf("/") + 1),
  data: bukaSemua(d.fields ?? {}),
  updateTime: d.updateTime,
});

export async function baca(env: Env, jalur: string): Promise<Dokumen | null> {
  const r = await panggil(env, `${akar(env)}/${jalur}`);
  if (r.status === 404) return null;
  if (!r.ok) throw new Error(`Baca ${jalur} gagal: ${r.status}`);
  return rapikan(await r.json<DokumenMentah>());
}

export async function daftar(env: Env, koleksi: string): Promise<Dokumen[]> {
  const r = await panggil(env, `${akar(env)}/${koleksi}?pageSize=20`);
  if (!r.ok) throw new Error(`Daftar ${koleksi} gagal: ${r.status}`);
  const isi = await r.json<{ documents?: DokumenMentah[] }>();
  return (isi.documents ?? []).map(rapikan);
}

export async function cari(
  env: Env,
  koleksi: string,
  kolom: string,
  nilai: Nilai,
  batas: number,
): Promise<Dokumen[]> {
  const r = await panggil(env, `${akar(env)}:runQuery`, {
    method: "POST",
    body: JSON.stringify({
      structuredQuery: {
        from: [{ collectionId: koleksi }],
        where: {
          fieldFilter: {
            field: { fieldPath: kolom },
            op: "EQUAL",
            value: bungkus(nilai),
          },
        },
        limit: batas,
      },
    }),
  });
  if (!r.ok) throw new Error(`Cari ${koleksi} gagal: ${r.status}`);
  const baris = await r.json<{ document?: DokumenMentah }[]>();
  return baris.flatMap((b) => (b.document ? [rapikan(b.document)] : []));
}

/**
 * Mengubah kolom yang disebut saja. Dengan `updateTime`, perubahan ditolak
 * (hasil `false`) kalau dokumennya sudah berubah sejak dibaca.
 */
export async function ubah(
  env: Env,
  jalur: string,
  data: Data,
  updateTime?: string,
): Promise<boolean> {
  const kueri = new URLSearchParams();
  for (const k of Object.keys(data)) kueri.append("updateMask.fieldPaths", k);
  if (updateTime) kueri.set("currentDocument.updateTime", updateTime);
  const r = await panggil(env, `${akar(env)}/${jalur}?${kueri}`, {
    method: "PATCH",
    body: JSON.stringify({ fields: bungkusSemua(data) }),
  });
  if (r.ok) return true;
  const isi = await r.json<{ error?: { status?: string } }>().catch(() => null);
  const kode = isi?.error?.status;
  if (kode === "FAILED_PRECONDITION" || kode === "ABORTED") return false;
  throw new Error(`Ubah ${jalur} gagal: ${r.status} ${kode ?? ""}`);
}

export async function hapus(env: Env, jalur: string): Promise<void> {
  const r = await panggil(env, `${akar(env)}/${jalur}`, { method: "DELETE" });
  if (!r.ok && r.status !== 404) {
    throw new Error(`Hapus ${jalur} gagal: ${r.status}`);
  }
}
