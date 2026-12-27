import { createScheduledController } from "cloudflare:test";
import { env } from "cloudflare:workers";
import { beforeEach, describe, expect, it } from "vitest";
import worker from "../src/index";
import { biayaAkhir, perubahanWaktu } from "../src/pesanan";
import { DuniaPalsu, pesananUji } from "./bantuan";

let dunia: DuniaPalsu;
beforeEach(async () => {
  dunia = await DuniaPalsu.buat();
  dunia.taruh("pesanan/p1", pesananUji());
  dunia.taruh("pengguna/salsa/perangkat/hp", { fid: "hp-salsa" });
  dunia.taruh("pengguna/laras/perangkat/hp", { fid: "hp-laras" });
});

async function minta(
  metode: string,
  jalur: string,
  opsi: { uid?: string; token?: string; isi?: BodyInit } = {},
) {
  const isi =
    typeof opsi.isi === "string" ? new TextEncoder().encode(opsi.isi) : opsi.isi;
  const token = opsi.token ?? (opsi.uid && (await dunia.token(opsi.uid)));
  const kepala: Record<string, string> = {};
  if (token) kepala.Authorization = `Bearer ${token}`;
  if (isi instanceof Uint8Array) {
    kepala["Content-Length"] = String(isi.byteLength);
  }
  return worker.fetch(
    new Request(`https://doit.uji${jalur}`, {
      method: metode,
      headers: kepala,
      body: isi,
    }) as Request<unknown, IncomingRequestCfProperties>,
    env,
  );
}
const json = (o: unknown) => JSON.stringify(o);

async function tandaTangan(n: Record<string, string>, kunci: string) {
  const h = await crypto.subtle.digest(
    "SHA-512",
    new TextEncoder().encode(
      n.order_id! + n.status_code! + n.gross_amount! + kunci,
    ),
  );
  return [...new Uint8Array(h)]
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

describe("masuk", () => {
  it("menolak tanpa token, token proyek lain, dan token kedaluwarsa", async () => {
    const isi = json({ pesananId: "p1" });
    expect((await minta("POST", "/kabar", { isi })).status).toBe(401);
    const lain = await dunia.token("laras", { aud: "proyek-lain" });
    expect((await minta("POST", "/kabar", { token: lain, isi })).status).toBe(401);
    const lama = await dunia.token("laras", { exp: "-1h" });
    expect((await minta("POST", "/kabar", { token: lama, isi })).status).toBe(401);
  });
});

describe("pembayaran", () => {
  const bayar = (uid: string, metode = "qris") =>
    minta("POST", "/bayar", { uid, isi: json({ pesananId: "p1", metode }) });
  const lunasi = (jumlah = "33000.00") => {
    const orderId = dunia.isi["transaksi/p1"]!.orderId as string;
    dunia.statusMidtrans[orderId] = {
      status_code: "200",
      gross_amount: jumlah,
      transaction_status: "settlement",
      payment_type: "qris",
    };
    return orderId;
  };

  it("memakai biaya dari server, bukan dari app", async () => {
    const r = await bayar("laras");
    expect(await r.json()).toEqual({ alamat: "https://bayar.uji/1" });
    expect(dunia.snap[0]!.transaction_details).toMatchObject({
      gross_amount: 33000,
    });
  });

  it("memakai tarif dasar yang terkunci di pesanan", async () => {
    dunia.taruh("pesanan/p1", { ...pesananUji({}), tarifDasar: 5000 });
    await bayar("laras");
    expect(dunia.snap[0]!.transaction_details).toMatchObject({
      gross_amount: 35000,
    });
  });

  it("hanya untuk Pelanggan pesanan itu, setelah dikerjakan", async () => {
    expect((await bayar("salsa")).status).toBe(404);
    expect((await bayar("laras", "pulsa")).status).toBe(400);
    dunia.taruh("pesanan/p1", pesananUji({ status: "diterima" }));
    expect((await bayar("laras")).status).toBe(409);
  });

  it("membatalkan tagihan lama saat metode diganti", async () => {
    await bayar("laras");
    const lama = dunia.isi["transaksi/p1"]!.orderId as string;
    await bayar("laras", "transfer");
    expect(dunia.batal).toEqual([lama]);
  });

  it("menandai lunas sekali saja walaupun diperiksa berulang", async () => {
    await bayar("laras");
    lunasi();
    const periksa = () =>
      minta("POST", "/bayar/periksa", {
        uid: "laras",
        isi: json({ pesananId: "p1" }),
      });
    expect(await (await periksa()).json()).toEqual({ lunas: true });
    expect(await (await periksa()).json()).toEqual({ lunas: true });
    const p = dunia.isi["pesanan/p1"]!;
    expect(p.metode).toBe("qris");
    expect((p.riwayat as unknown[]).length).toBe(2);
    expect(dunia.notifikasi).toHaveLength(1);
    expect((await bayar("laras")).status).toBe(409);
  });

  it("tidak melunasi kalau jumlahnya berbeda", async () => {
    await bayar("laras");
    lunasi("21000.00");
    const r = await minta("POST", "/bayar/periksa", {
      uid: "laras",
      isi: json({ pesananId: "p1" }),
    });
    expect(await r.json()).toEqual({ lunas: false });
    expect(dunia.isi["pesanan/p1"]!.lunasPada).toBeNull();
  });

  it("mengulang kalau pesanannya berubah di saat yang sama", async () => {
    await bayar("laras");
    lunasi();
    dunia.sebelumUbah = () => {
      dunia.sebelumUbah = undefined;
      dunia.taruh("pesanan/p1", {
        ...dunia.isi["pesanan/p1"]!,
        status: "diserahkan",
      });
    };
    await minta("POST", "/bayar/periksa", {
      uid: "laras",
      isi: json({ pesananId: "p1" }),
    });
    const p = dunia.isi["pesanan/p1"]!;
    expect(p.status).toBe("diserahkan");
    expect(p.lunasPada).toBeInstanceOf(Date);
  });

  it("notifikasi Midtrans harus bertanda tangan Signature Secret Key", async () => {
    await bayar("laras");
    const n = {
      order_id: lunasi(),
      status_code: "200",
      gross_amount: "33000.00",
    };
    const kirim = async (kunci: string) =>
      minta("POST", "/midtrans/notifikasi", {
        isi: json({ ...n, signature_key: await tandaTangan(n, kunci) }),
      });
    expect((await kirim("kunci-server-uji")).status).toBe(403);
    expect(dunia.isi["pesanan/p1"]!.lunasPada).toBeNull();
    expect((await kirim("kunci-tanda-tangan-uji")).status).toBe(200);
    expect(dunia.isi["pesanan/p1"]!.lunasPada).toBeInstanceOf(Date);
  });
});

describe("notifikasi", () => {
  const kabar = (uid: string, chat = false) =>
    minta("POST", "/kabar", { uid, isi: json({ pesananId: "p1", chat }) });

  it("dikirim ke lawan pelaku aksi terakhir", async () => {
    await kabar("salsa");
    expect(dunia.notifikasi[0]).toMatchObject({
      fid: "hp-laras",
      notification: {
        title: "Pesananmu mulai dikerjakan",
        body: "Salsa · Laundry, 5 kg",
      },
      data: { rute: "/detail/p1" },
    });
  });

  it("tidak bisa dipakai orang luar atau mengaku sebagai lawan", async () => {
    expect((await kabar("orang")).status).toBe(404);
    await kabar("laras");
    await kabar("laras", true);
    expect(dunia.notifikasi).toHaveLength(0);
  });

  it("Admin mengabari kedua pihak dan menutup tagihan", async () => {
    await minta("POST", "/bayar", {
      uid: "laras",
      isi: json({ pesananId: "p1", metode: "qris" }),
    });
    const tagihan = dunia.isi["transaksi/p1"]!.orderId as string;
    dunia.taruh("pengguna/salsa/perangkat/hp", { fid: "hp-salsa" });
    dunia.taruh("admin/bos", { sejak: new Date() });
    dunia.taruh(
      "pesanan/p1",
      pesananUji({
        status: "dibatalkan",
        alasan: "Penipuan",
        riwayat: [
          { jenis: "dibatalkan", pada: new Date(), oleh: "bos", keterangan: "" },
        ],
      }),
    );
    expect((await kabar("bos")).status).toBe(200);
    expect(dunia.notifikasi.map((n) => n.fid).sort()).toEqual([
      "hp-laras",
      "hp-salsa",
    ]);
    expect(dunia.notifikasi[0]!.notification).toEqual({
      title: "Dibatalkan Admin DoIt",
      body: "Laundry, 5 kg · Penipuan",
    });
    expect(dunia.batal).toEqual([tagihan]);
    expect((await kabar("bos", true)).status).toBe(404);
  });

  it("menghapus perangkat yang sudah mencopot app", async () => {
    dunia.taruh("pengguna/laras/perangkat/hp", { fid: "mati" });
    await kabar("salsa");
    expect(dunia.isi["pengguna/laras/perangkat/hp"]).toBeUndefined();
  });
});

describe("foto", () => {
  const jpeg = new Uint8Array([0xff, 0xd8, 0xff, 0xe0, 1, 2, 3]);
  const unggah = async (uid: string, jenis: string, isi: Uint8Array = jpeg) => {
    const r = await minta("POST", `/foto/${jenis}`, { uid, isi });
    return { status: r.status, id: (await r.json<{ id: string }>()).id };
  };

  it("KTM hanya bisa dilihat pemilik dan Admin", async () => {
    const { id } = await unggah("gilang", "ktm");
    dunia.taruh("admin/bos", { sejak: new Date() });
    const lihat = async (uid: string) => {
      const r = await minta("GET", `/foto/${id}`, { uid });
      await r.arrayBuffer();
      return r.status;
    };
    expect(await lihat("gilang")).toBe(200);
    expect(await lihat("bos")).toBe(200);
    expect(await lihat("laras")).toBe(404);
  });

  it("KTM punya batas umur di penyimpanan", async () => {
    const { id } = await unggah("gilang", "ktm");
    const { keys } = await env.FOTO.list({ prefix: id });
    const sisa = keys[0]!.expiration! - Date.now() / 1000;
    expect(sisa).toBeGreaterThan(29 * 86400);
    expect(sisa).toBeLessThanOrEqual(30 * 86400 + 5);
  });

  it("foto profil bisa dilihat semua yang masuk, dihapus pemiliknya", async () => {
    const { id } = await unggah("salsa", "profil");
    const r = await minta("GET", `/foto/${id}`, { uid: "laras" });
    expect(new Uint8Array(await r.arrayBuffer())).toEqual(jpeg);
    const hapus = (uid: string) => minta("DELETE", `/foto/${id}`, { uid });
    expect((await hapus("laras")).status).toBe(404);
    expect((await hapus("salsa")).status).toBe(204);
  });

  it("menolak yang bukan JPEG atau terlalu besar", async () => {
    expect((await unggah("a", "ktm", new Uint8Array([1, 2, 3]))).status).toBe(415);
    const besar = new Uint8Array(1_600_000);
    besar.set(jpeg);
    expect((await unggah("a", "ktm", besar)).status).toBe(413);
  });
});

describe("perubahan karena waktu", () => {
  const pada = (iso: string) => new Date(iso);

  it("sama dengan aturan di app", () => {
    const menunggu = pesananUji({ status: "menunggu" });
    expect(perubahanWaktu(menunggu, pada("2026-12-24T03:29:59Z"))).toBeNull();
    expect(perubahanWaktu(menunggu, pada("2026-12-24T03:30:00Z"))).toMatchObject({
      status: "kedaluwarsa",
      berakhirPada: pada("2026-12-24T03:30:00Z"),
    });
    const terjadwal = { ...menunggu, jadwal: pada("2026-12-24T03:10:00Z") };
    expect(
      perubahanWaktu(terjadwal, pada("2026-12-24T03:10:00Z"))?.status,
    ).toBe("kedaluwarsa");
    const serah = pesananUji({
      status: "diserahkan",
      diserahkanPada: pada("2026-12-24T04:00:00Z"),
    });
    expect(perubahanWaktu(serah, pada("2026-12-25T03:59:59Z"))).toBeNull();
    expect(perubahanWaktu(serah, pada("2026-12-25T04:00:00Z"))?.status).toBe(
      "selesai",
    );
  });

  it("dijalankan terjadwal dan mengabari yang bersangkutan", async () => {
    dunia.taruh(
      "pesanan/p1",
      pesananUji({ status: "menunggu", dibuatPada: new Date(Date.now() - 31 * 60_000) }),
    );
    await worker.scheduled(createScheduledController(), env);
    expect(dunia.isi["pesanan/p1"]!.status).toBe("kedaluwarsa");
    expect(dunia.notifikasi[0]).toMatchObject({ fid: "hp-laras" });
  });
});

it("rumus biaya sama dengan contoh di app", () => {
  expect(biayaAkhir(pesananUji())).toBe(33000);
  expect(biayaAkhir(pesananUji({ koreksi: null }))).toBe(21000);
  expect(
    biayaAkhir(pesananUji({ koreksi: { jumlah: 5, status: "menunggu" } })),
  ).toBe(21000);
});
