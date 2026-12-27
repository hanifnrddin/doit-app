import { baca, daftar, hapus, type Data, type Dokumen } from "./firestore";
import { Galat } from "./galat";
import { tokenGoogle } from "./google";
import { pihak, rincian } from "./pesanan";

export interface Kabar {
  judul: string;
  isi: string;
  pesananId: string;
  chat?: boolean;
}

const JUDUL: Record<string, string> = {
  dibuat: "Ada pesanan baru",
  diterima: "Pesananmu diterima",
  koreksiDiajukan: "Jumlah pesanan dikoreksi",
  koreksiDisetujui: "Koreksi disetujui",
  dikerjakan: "Pesananmu mulai dikerjakan",
  diserahkan: "Pesananmu sudah diserahkan",
  lunas: "Pembayaran lunas",
  selesai: "Pesanan selesai",
  ditolak: "Pesananmu ditolak",
  dibatalkan: "Pesanan dibatalkan",
  kedaluwarsa: "Pesananmu kedaluwarsa",
};

/** Mengirim notifikasi ke semua perangkat seorang pengguna. */
export async function kabari(env: Env, uid: string, k: Kabar): Promise<void> {
  const perangkat = await daftar(env, `pengguna/${uid}/perangkat`);
  const token = await tokenGoogle(env);
  await Promise.all(
    perangkat.map(async ({ id, data }) => {
      const r = await fetch(
        `https://fcm.googleapis.com/v1/projects/${env.FIREBASE_PROJECT_ID}/messages:send`,
        {
          method: "POST",
          headers: {
            Authorization: `Bearer ${token}`,
            "Content-Type": "application/json",
          },
          body: JSON.stringify({
            message: {
              fid: data.fid,
              notification: { title: k.judul, body: k.isi },
              data: {
                rute: `/${k.chat ? "obrolan" : "detail"}/${k.pesananId}`,
              },
              android: { priority: "HIGH" },
            },
          }),
        },
      );
      if (r.status === 404) {
        // App sudah dihapus dari perangkat ini.
        await hapus(env, `pengguna/${uid}/perangkat/${id}`);
      } else if (!r.ok) {
        console.error(JSON.stringify({ pesan: "FCM gagal", status: r.status }));
      }
    }),
  );
}

/** Mengabari kedua pihak bahwa Admin baru saja mengubah pesanan mereka. */
export async function kabariDariAdmin(
  env: Env,
  uid: string,
  p: Dokumen,
  pesananId: string,
): Promise<void> {
  const d = p.data;
  const akhir = (d.riwayat as Data[]).at(-1);
  if (akhir?.oleh !== uid) return;
  const batal = akhir.jenis === "dibatalkan";
  await Promise.all(
    (d.pihak as string[]).map((tujuan) =>
      kabari(env, tujuan, {
        judul: batal ? "Dibatalkan Admin DoIt" : "Diselesaikan Admin DoIt",
        isi: batal ? `${rincian(d)} · ${d.alasan as string}` : rincian(d),
        pesananId,
      }),
    ),
  );
}

/** Mengabari lawan pesanan tentang aksi terakhir `uid`. */
export async function kabariLawan(
  env: Env,
  uid: string,
  pesananId: string,
  chat: boolean,
): Promise<void> {
  const p = await baca(env, `pesanan/${pesananId}`);
  if (!p || !pihak(p, uid)) {
    throw new Galat(404, "Pesanan ini tidak ditemukan.");
  }
  const d = p.data;
  const pelanggan = uid === d.pelangganId;
  const lawan = (pelanggan ? d.penyediaId : d.pelangganId) as string;
  const nama = (pelanggan ? d.pelangganNama : d.penyediaNama) as string;
  if (chat) {
    const akhir = d.pesanTerakhir as Data | null;
    if (akhir?.oleh !== uid) return;
    await kabari(env, lawan, {
      judul: nama,
      isi: akhir.teks as string,
      pesananId,
      chat,
    });
    return;
  }
  const akhir = (d.riwayat as Data[]).at(-1);
  const judul = JUDUL[akhir?.jenis as string];
  if (akhir?.oleh !== uid || !judul) return;
  await kabari(env, lawan, {
    judul,
    isi: `${nama} · ${rincian(d)}`,
    pesananId,
  });
}
