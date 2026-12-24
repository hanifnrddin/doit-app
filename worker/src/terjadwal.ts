import { cari, ubah } from "./firestore";
import { kabari } from "./kabar";
import { perubahanWaktu, rincian } from "./pesanan";

/** Paket gratis membatasi 50 permintaan keluar per jalan. */
const MAKS_PERUBAHAN = 8;

export async function rapikanPesanan(env: Env, kini: Date): Promise<number> {
  const calon = (
    await Promise.all([
      cari(env, "pesanan", "status", "menunggu", 100),
      cari(env, "pesanan", "status", "diserahkan", 100),
    ])
  ).flat();
  let berubah = 0;
  for (const p of calon) {
    if (berubah >= MAKS_PERUBAHAN) break;
    const perubahan = perubahanWaktu(p.data, kini);
    if (!perubahan) continue;
    // Gagal berarti pesanannya baru saja diubah orang; coba lagi nanti.
    if (!(await ubah(env, `pesanan/${p.id}`, perubahan, p.updateTime))) continue;
    berubah++;
    const kedaluwarsa = perubahan.status === "kedaluwarsa";
    await kabari(
      env,
      (kedaluwarsa ? p.data.pelangganId : p.data.penyediaId) as string,
      {
        judul: kedaluwarsa ? "Pesananmu kedaluwarsa" : "Pesanan selesai",
        isi: kedaluwarsa
          ? "Belum sempat dijawab. Coba kirim ke Penyedia lain."
          : rincian(p.data),
        pesananId: p.id,
      },
    );
  }
  return berubah;
}
