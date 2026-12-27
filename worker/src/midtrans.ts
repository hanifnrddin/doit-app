import { baca, ubah, type Data } from "./firestore";
import { Galat } from "./galat";
import { kabari } from "./kabar";
import { biayaAkhir, biayaPasti, rincian } from "./pesanan";

const sandbox = (env: Env) => (env.MIDTRANS_MODE as string) !== "produksi";
const alamatSnap = (env: Env) =>
  `https://app.${sandbox(env) ? "sandbox." : ""}midtrans.com/snap/v1/transactions`;
const alamatApi = (env: Env) =>
  `https://api.${sandbox(env) ? "sandbox." : ""}midtrans.com/v2`;

const PILIHAN: Record<string, string[]> = {
  qris: ["gopay", "other_qris"],
  ewallet: ["gopay", "shopeepay"],
  transfer: ["bank_transfer", "other_va"],
};

const kepala = (env: Env) => ({
  Accept: "application/json",
  "Content-Type": "application/json",
  Authorization: `Basic ${btoa(`${env.MIDTRANS_SERVER_KEY}:`)}`,
});

export interface StatusMidtrans {
  order_id: string;
  status_code: string;
  gross_amount: string;
  signature_key?: string;
  transaction_status?: string;
  fraud_status?: string;
  payment_type?: string;
}

/** Membuat halaman pembayaran untuk satu pesanan. */
export async function mulaiBayar(
  env: Env,
  uid: string,
  pesananId: string,
  metode: string,
): Promise<{ alamat: string }> {
  const pilihan = PILIHAN[metode];
  if (!pilihan) throw new Galat(400, "Pilih cara bayar yang tersedia.");
  const p = await baca(env, `pesanan/${pesananId}`);
  if (!p || p.data.pelangganId !== uid) {
    throw new Galat(404, "Pesanan ini tidak ditemukan.");
  }
  if (p.data.lunasPada) throw new Galat(409, "Pesanan ini sudah lunas.");
  if (!biayaPasti(p.data)) {
    throw new Galat(409, "Pembayaran dibuka setelah pesanan dikerjakan.");
  }

  // Tagihan lama dibatalkan supaya satu pesanan tidak terbayar dua kali.
  if (await tutupTagihan(env, pesananId)) {
    throw new Galat(409, "Pesanan ini sudah lunas.");
  }

  const biaya = biayaAkhir(p.data);
  const orderId = `${pesananId}_${Date.now().toString(36)}`;
  const r = await fetch(alamatSnap(env), {
    method: "POST",
    headers: kepala(env),
    body: JSON.stringify({
      transaction_details: { order_id: orderId, gross_amount: biaya },
      item_details: [
        {
          id: p.data.kode,
          price: biaya,
          quantity: 1,
          name: rincian(p.data).slice(0, 50),
        },
      ],
      customer_details: { first_name: p.data.pelangganNama },
      enabled_payments: pilihan,
      expiry: { unit: "hours", duration: 24 },
    }),
  });
  if (!r.ok) {
    console.error(
      JSON.stringify({ pesan: "Snap gagal", status: r.status, pesananId }),
    );
    throw new Galat(502, "Midtrans sedang bermasalah. Coba lagi sebentar.");
  }
  const { redirect_url } = await r.json<{ redirect_url: string }>();
  await ubah(env, `transaksi/${pesananId}`, {
    orderId,
    biaya,
    metode,
    dibuatPada: new Date(),
  });
  return { alamat: redirect_url };
}

/**
 * Membatalkan tagihan yang masih terbuka. Mengembalikan `true` kalau ternyata
 * sudah dibayar; pesanannya sekalian ditandai lunas.
 */
export async function tutupTagihan(
  env: Env,
  pesananId: string,
): Promise<boolean> {
  const t = await baca(env, `transaksi/${pesananId}`);
  if (!t) return false;
  const orderId = t.data.orderId as string;
  if (await selesaikan(env, orderId)) return true;
  await fetch(`${alamatApi(env)}/${orderId}/cancel`, {
    method: "POST",
    headers: kepala(env),
  });
  return false;
}

/** Dipanggil app setelah pengguna kembali dari halaman pembayaran. */
export async function periksaBayar(
  env: Env,
  uid: string,
  pesananId: string,
): Promise<{ lunas: boolean }> {
  const p = await baca(env, `pesanan/${pesananId}`);
  if (!p || p.data.pelangganId !== uid) {
    throw new Galat(404, "Pesanan ini tidak ditemukan.");
  }
  if (p.data.lunasPada) return { lunas: true };
  const t = await baca(env, `transaksi/${pesananId}`);
  if (!t) return { lunas: false };
  return { lunas: await selesaikan(env, t.data.orderId as string) };
}

/**
 * SHA512(order_id + status_code + gross_amount + Signature Secret Key).
 * Sejak 28 Oktober 2026 Midtrans memakai Signature Secret Key, bukan
 * Server Key.
 */
export async function tandaTanganSah(
  n: StatusMidtrans,
  kunci: string,
): Promise<boolean> {
  const teks = new TextEncoder();
  const hitung = new Uint8Array(
    await crypto.subtle.digest(
      "SHA-512",
      teks.encode(n.order_id + n.status_code + n.gross_amount + kunci),
    ),
  );
  const heks = [...hitung].map((b) => b.toString(16).padStart(2, "0")).join("");
  const a = teks.encode(heks);
  const b = teks.encode(n.signature_key ?? "");
  return a.byteLength === b.byteLength && crypto.subtle.timingSafeEqual(a, b);
}

export async function terimaNotifikasi(
  env: Env,
  n: StatusMidtrans,
): Promise<void> {
  if (!(await tandaTanganSah(n, env.MIDTRANS_SIGNATURE_KEY))) {
    throw new Galat(403, "Tanda tangan tidak cocok.");
  }
  // Tombol "Tes notifikasi" di dashboard memakai order_id di luar pola kita.
  if (n.order_id.includes("_")) await selesaikan(env, n.order_id);
}

const metodeDari = (jenis: string | undefined, cadangan: string): string => {
  if (jenis === "qris") return "qris";
  if (jenis === "gopay" || jenis === "shopeepay") return "ewallet";
  if (jenis && /^(bank_transfer|echannel|permata)/.test(jenis)) {
    return "transfer";
  }
  return cadangan;
};

/**
 * Menanyakan status ke Midtrans lalu menandai pesanan Lunas. Aman dipanggil
 * berulang. Mengembalikan `true` kalau pesanannya lunas.
 */
export async function selesaikan(env: Env, orderId: string): Promise<boolean> {
  const r = await fetch(`${alamatApi(env)}/${encodeURIComponent(orderId)}/status`, {
    headers: kepala(env),
  });
  if (!r.ok) return false;
  const s = await r.json<StatusMidtrans>();
  const dibayar =
    s.transaction_status === "settlement" ||
    (s.transaction_status === "capture" && s.fraud_status === "accept");
  if (!dibayar || s.order_id !== orderId) return false;

  const pesananId = orderId.slice(0, orderId.lastIndexOf("_"));
  for (let coba = 0; coba < 3; coba++) {
    const p = await baca(env, `pesanan/${pesananId}`);
    if (!p) return false;
    if (p.data.lunasPada) return true;
    if (Number(s.gross_amount) !== biayaAkhir(p.data)) {
      console.error(
        JSON.stringify({
          pesan: "Jumlah bayar tidak cocok",
          pesananId,
          dibayar: s.gross_amount,
        }),
      );
      return false;
    }
    const kini = new Date();
    const metode = metodeDari(s.payment_type, (p.data.metode as string) ?? "qris");
    const berhasil = await ubah(
      env,
      `pesanan/${pesananId}`,
      {
        lunasPada: kini,
        metode,
        riwayat: [
          ...(p.data.riwayat as Data[]),
          { jenis: "lunas", pada: kini, oleh: "sistem", keterangan: "Midtrans" },
        ],
      },
      p.updateTime,
    );
    if (berhasil) {
      await kabari(env, p.data.penyediaId as string, {
        judul: "Pembayaran lunas",
        isi: `${p.data.pelangganNama as string} · ${rincian(p.data)}`,
        pesananId,
      });
      return true;
    }
  }
  throw new Error(`Pesanan ${pesananId} terus berubah saat dilunasi`);
}
