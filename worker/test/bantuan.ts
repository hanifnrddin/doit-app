import { env } from "cloudflare:workers";
import { exportJWK, exportPKCS8, generateKeyPair, SignJWT } from "jose";
import { vi } from "vitest";
import { buka, bungkus, type Data } from "../src/firestore";

type Isi = Record<string, Data>;

let kunciUji: ReturnType<typeof generateKeyPair> | undefined;

/**
 * Meniru Google, Firestore, FCM, dan Midtrans di memori, supaya seluruh jalur
 * Worker bisa diuji tanpa jaringan.
 */
export class DuniaPalsu {
  isi: Isi = {};
  versi: Record<string, number> = {};
  notifikasi: Record<string, unknown>[] = [];
  snap: Record<string, unknown>[] = [];
  batal: string[] = [];
  statusMidtrans: Record<string, Record<string, string>> = {};
  /** Dipanggil sebelum tiap PATCH, untuk meniru perubahan bersamaan. */
  sebelumUbah?: () => void;

  private constructor(
    private readonly jwk: object,
    private readonly kunci: CryptoKey,
  ) {}

  static async buat(): Promise<DuniaPalsu> {
    // Sepasang kunci untuk semua tes, karena Worker menyimpan kunci publik.
    kunciUji ??= generateKeyPair("RS256", { extractable: true });
    const { publicKey, privateKey } = await kunciUji;
    (env as { FIREBASE_SERVICE_ACCOUNT: string }).FIREBASE_SERVICE_ACCOUNT =
      JSON.stringify({
        client_email: "uji@doit",
        private_key: await exportPKCS8(privateKey),
      });
    const jwk = { ...(await exportJWK(publicKey)), kid: "k1", alg: "RS256" };
    const dunia = new DuniaPalsu(jwk, privateKey);
    vi.stubGlobal("fetch", (a: RequestInfo | URL, b?: RequestInit) =>
      dunia.layani(new Request(a, b)),
    );
    return dunia;
  }

  token(uid: string, ubah: { aud?: string; exp?: string } = {}) {
    return new SignJWT({})
      .setProtectedHeader({ alg: "RS256", kid: "k1" })
      .setSubject(uid)
      .setAudience(ubah.aud ?? "doit-uji")
      .setIssuer("https://securetoken.google.com/doit-uji")
      .setIssuedAt()
      .setExpirationTime(ubah.exp ?? "1h")
      .sign(this.kunci);
  }

  taruh(jalur: string, data: Data) {
    this.isi[jalur] = data;
    this.versi[jalur] = (this.versi[jalur] ?? 0) + 1;
  }

  private dokumen(jalur: string) {
    const fields = (
      bungkus(this.isi[jalur]!) as { mapValue: { fields: object } }
    ).mapValue.fields;
    return {
      name: `projects/doit-uji/databases/(default)/documents/${jalur}`,
      fields,
      updateTime: `v${this.versi[jalur]}`,
    };
  }

  private async layani(r: Request): Promise<Response> {
    const u = new URL(r.url);
    if (u.pathname.endsWith("securetoken@system.gserviceaccount.com")) {
      return Response.json({ keys: [this.jwk] });
    }
    if (u.host === "oauth2.googleapis.com") {
      return Response.json({ access_token: "t", expires_in: 3600 });
    }
    if (u.host === "fcm.googleapis.com") {
      const { message } = await r.json<{ message: Record<string, unknown> }>();
      if (message.fid === "mati") return new Response(null, { status: 404 });
      this.notifikasi.push(message);
      return Response.json({});
    }
    if (u.host === "app.sandbox.midtrans.com") {
      this.snap.push(await r.json());
      return Response.json({ redirect_url: "https://bayar.uji/1" });
    }
    if (u.host === "api.sandbox.midtrans.com") {
      const [, , orderId, aksi] = u.pathname.split("/");
      if (aksi === "cancel") {
        this.batal.push(orderId!);
        return Response.json({});
      }
      const s = this.statusMidtrans[orderId!];
      return s
        ? Response.json({ order_id: orderId, ...s })
        : new Response(null, { status: 404 });
    }
    if (u.host === "firestore.googleapis.com") return this.firestore(r, u);
    throw new Error(`Tidak ditiru: ${r.url}`);
  }

  private async firestore(r: Request, u: URL): Promise<Response> {
    const jalur = decodeURIComponent(
      u.pathname.split("/documents")[1]!.replace(/^\//, ""),
    );
    if (jalur === ":runQuery") {
      const q = (await r.json<any>()).structuredQuery;
      const f = q.where.fieldFilter;
      const awal = `${q.from[0].collectionId}/`;
      return Response.json(
        Object.keys(this.isi)
          .filter(
            (k) =>
              k.startsWith(awal) &&
              this.isi[k]![f.field.fieldPath] === buka(f.value),
          )
          .map((k) => ({ document: this.dokumen(k) })),
      );
    }
    if (r.method === "PATCH") {
      this.sebelumUbah?.();
      const syarat = u.searchParams.get("currentDocument.updateTime");
      if (syarat && syarat !== `v${this.versi[jalur]}`) {
        return Response.json(
          { error: { status: "FAILED_PRECONDITION" } },
          { status: 400 },
        );
      }
      const { fields } = await r.json<{ fields: Record<string, any> }>();
      const baru = Object.fromEntries(
        Object.entries(fields).map(([k, v]) => [k, buka(v)]),
      );
      this.taruh(jalur, { ...this.isi[jalur], ...baru });
      return Response.json(this.dokumen(jalur));
    }
    if (r.method === "DELETE") {
      delete this.isi[jalur];
      return Response.json({});
    }
    if (jalur.split("/").length % 2 === 1) {
      return Response.json({
        documents: Object.keys(this.isi)
          .filter((k) => k.startsWith(`${jalur}/`))
          .map((k) => this.dokumen(k)),
      });
    }
    return this.isi[jalur]
      ? Response.json(this.dokumen(jalur))
      : new Response(null, { status: 404 });
  }
}

export const pesananUji = (ubah: Data = {}): Data => ({
  kode: "DO-UJI01",
  kategori: "laundry",
  pelangganId: "laras",
  pelangganNama: "Laras",
  penyediaId: "salsa",
  penyediaNama: "Salsa",
  pihak: ["laras", "salsa"],
  status: "dikerjakan",
  jumlah: 3,
  hargaSatuan: 6000,
  koreksi: { jumlah: 5, status: "berlaku" },
  jadwal: null,
  metode: null,
  lunasPada: null,
  dibuatPada: new Date("2026-12-24T03:00:00Z"),
  diserahkanPada: null,
  pesanTerakhir: null,
  riwayat: [
    {
      jenis: "dikerjakan",
      pada: new Date("2026-12-24T03:30:00Z"),
      oleh: "salsa",
      keterangan: "",
    },
  ],
  ...ubah,
});
