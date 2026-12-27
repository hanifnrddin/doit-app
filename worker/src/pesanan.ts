import type { Data, Dokumen } from "./firestore";
import tarif from "./tarif.json";

export type Kategori = keyof typeof tarif;

export const biayaPasti = (d: Data) =>
  ["dikerjakan", "diserahkan", "selesai"].includes(d.status as string);

export function jumlahAkhir(d: Data): number {
  const k = d.koreksi as Data | null;
  return k?.status === "berlaku" ? (k.jumlah as number) : (d.jumlah as number);
}

/** Rumusnya harus sama dengan `hitungBiaya` di app. */
export function biayaAkhir(d: Data): number {
  // Pesanan lama belum menyimpan tarif dasarnya sendiri.
  const dasar =
    (d.tarifDasar as number | undefined) ??
    tarif[d.kategori as Kategori].tarifDasar;
  return (
    Math.round((dasar + (d.hargaSatuan as number) * jumlahAkhir(d)) / 100) * 100
  );
}

export function rincian(d: Data): string {
  const k = tarif[d.kategori as Kategori];
  const jumlah = jumlahAkhir(d).toLocaleString("id-ID");
  return `${k.nama}, ${jumlah} ${k.satuan}`;
}

const MENIT = 60_000;

/** Perubahan yang terjadi karena waktu, atau `null` kalau belum waktunya. */
export function perubahanWaktu(d: Data, kini: Date): Data | null {
  const pindah = (status: string, pada: Date, keterangan = ""): Data => ({
    status,
    berakhirPada: pada,
    riwayat: [
      ...(d.riwayat as Data[]),
      { jenis: status, pada, oleh: "sistem", keterangan },
    ],
  });
  if (d.status === "menunggu") {
    const jadwal = d.jadwal as Date | null;
    const batas = new Date((d.dibuatPada as Date).getTime() + 30 * MENIT);
    const akhir = jadwal && jadwal < batas ? jadwal : batas;
    return kini >= akhir ? pindah("kedaluwarsa", akhir) : null;
  }
  if (d.status === "diserahkan" && d.diserahkanPada) {
    const akhir = new Date(
      (d.diserahkanPada as Date).getTime() + 24 * 60 * MENIT,
    );
    return kini >= akhir
      ? pindah("selesai", akhir, "Otomatis setelah 24 jam")
      : null;
  }
  return null;
}

export const pihak = (p: Dokumen, uid: string) =>
  (p.data.pihak as string[]).includes(uid);
