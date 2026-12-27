import { lanjutkanAdmin } from "./admin";
import { hapusFoto, muatFoto, simpanFoto } from "./foto";
import { Galat } from "./galat";
import { uidDariPermintaan } from "./google";
import { kabariLawan } from "./kabar";
import {
  mulaiBayar,
  periksaBayar,
  terimaNotifikasi,
  type StatusMidtrans,
} from "./midtrans";
import { rapikanPesanan } from "./terjadwal";

const ID = /^[A-Za-z0-9-]{1,64}$/;

async function badan(permintaan: Request): Promise<Record<string, unknown>> {
  if (Number(permintaan.headers.get("Content-Length") ?? 0) > 20_000) {
    throw new Galat(413, "Permintaan terlalu besar.");
  }
  const isi: unknown = await permintaan.json().catch(() => null);
  if (typeof isi !== "object" || isi === null) {
    throw new Galat(400, "Permintaan tidak terbaca.");
  }
  return isi as Record<string, unknown>;
}

function idPesanan(isi: Record<string, unknown>): string {
  const id = isi.pesananId;
  if (typeof id !== "string" || !ID.test(id)) {
    throw new Galat(400, "Pesanan tidak dikenal.");
  }
  return id;
}

async function layani(permintaan: Request, env: Env): Promise<Response> {
  const { pathname } = new URL(permintaan.url);
  const rute = `${permintaan.method} ${pathname}`;

  if (rute === "GET /") return Response.json({ layanan: "DoIt" });
  if (rute === "POST /midtrans/notifikasi") {
    const n = await badan(permintaan);
    for (const k of ["order_id", "status_code", "gross_amount"]) {
      if (typeof n[k] !== "string") throw new Galat(400, "Notifikasi tidak utuh.");
    }
    await terimaNotifikasi(env, n as unknown as StatusMidtrans);
    return Response.json({ ok: true });
  }

  const uid = await uidDariPermintaan(permintaan, env);
  if (rute === "POST /bayar") {
    const isi = await badan(permintaan);
    return Response.json(
      await mulaiBayar(env, uid, idPesanan(isi), String(isi.metode)),
    );
  }
  if (rute === "POST /bayar/periksa") {
    return Response.json(
      await periksaBayar(env, uid, idPesanan(await badan(permintaan))),
    );
  }
  if (rute === "POST /kabar") {
    const isi = await badan(permintaan);
    const id = idPesanan(isi);
    const chat = isi.chat === true;
    if (chat || !(await lanjutkanAdmin(env, uid, id))) {
      await kabariLawan(env, uid, id, chat);
    }
    return Response.json({ ok: true });
  }
  const foto = /^\/foto\/([A-Za-z0-9-]{1,64})$/.exec(pathname)?.[1];
  if (foto) {
    switch (permintaan.method) {
      case "POST":
        return simpanFoto(env, uid, foto, permintaan);
      case "GET":
        return muatFoto(env, uid, foto);
      case "DELETE":
        return hapusFoto(env, uid, foto);
    }
  }
  throw new Galat(404, "Alamat tidak ditemukan.");
}

export default {
  async fetch(permintaan, env): Promise<Response> {
    try {
      return await layani(permintaan, env);
    } catch (e) {
      if (e instanceof Galat) {
        return Response.json({ galat: e.message }, { status: e.status });
      }
      console.error(
        JSON.stringify({
          pesan: "Permintaan gagal",
          jalur: new URL(permintaan.url).pathname,
          galat: e instanceof Error ? e.message : String(e),
        }),
      );
      return Response.json(
        { galat: "Server sedang bermasalah. Coba lagi sebentar." },
        { status: 500 },
      );
    }
  },
  async scheduled(_, env): Promise<void> {
    const berubah = await rapikanPesanan(env, new Date());
    if (berubah) console.log(JSON.stringify({ pesan: "Dirapikan", berubah }));
  },
} satisfies ExportedHandler<Env>;
