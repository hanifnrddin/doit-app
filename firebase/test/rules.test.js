import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  orderBy,
  query,
  setDoc,
  updateDoc,
  where,
  writeBatch,
} from "firebase/firestore";
import { readFileSync } from "node:fs";
import { after, before, beforeEach, describe, it } from "node:test";

let uji;
const kini = () => new Date();
const lalu = (menit) => new Date(Date.now() - menit * 60_000);
const kos = { lat: -7.77, lng: 110.37, label: "Kos Melati", detail: "" };
const catat = (jenis, oleh, pada = kini()) => ({
  jenis,
  oleh,
  pada,
  keterangan: "",
});

const penyedia = (ubah = {}) => ({
  nama: "Salsa",
  kampus: "",
  bio: "",
  kos,
  harga: { laundry: 6000 },
  siap: true,
  jumlahBintang: 0,
  jumlahUlasan: 0,
  fotoId: null,
  ...ubah,
});
const pesanan = (ubah = {}) => ({
  kode: "DO-UJI01",
  kategori: "laundry",
  pelangganId: "laras",
  pelangganNama: "Laras",
  penyediaId: "salsa",
  penyediaNama: "Salsa",
  pihak: ["laras", "salsa"],
  status: "menunggu",
  jumlah: 3,
  tarifDasar: 3000,
  hargaSatuan: 6000,
  lokasi: kos,
  tujuan: null,
  jadwal: null,
  catatan: "",
  waPelanggan: "",
  waPenyedia: "",
  koreksi: null,
  metode: null,
  lunasPada: null,
  dibuatPada: kini(),
  diserahkanPada: null,
  berakhirPada: null,
  alasan: "",
  diulas: false,
  pesanTerakhir: null,
  riwayat: [catat("dibuat", "laras")],
  ...ubah,
});

// Satu batch harus memakai sambungan yang sama.
const sambungan = new Map();
const db = (uid) => {
  if (!sambungan.has(uid)) {
    sambungan.set(uid, uji.authenticatedContext(uid).firestore());
  }
  return sambungan.get(uid);
};
const p1 = (uid) => doc(db(uid), "pesanan/p1");
const isi = (jalur, data) =>
  uji.withSecurityRulesDisabled((c) => setDoc(doc(c.firestore(), jalur), data));

/** Menaruh pesanan lalu mencoba mengubahnya sebagai `uid`. */
async function coba(uid, awal, ubah) {
  const p = pesanan(awal);
  await isi("pesanan/p1", p);
  const { catatan, ...data } = ubah;
  return updateDoc(p1(uid), {
    ...data,
    ...(catatan ? { riwayat: [...p.riwayat, catatan] } : {}),
  });
}

before(async () => {
  uji = await initializeTestEnvironment({
    projectId: "demo-doit",
    firestore: { rules: readFileSync("firestore.rules", "utf8") },
  });
});
beforeEach(async () => {
  await uji.clearFirestore();
  await isi("penyedia/salsa", penyedia());
});
after(() => uji.cleanup());

describe("akun", () => {
  const data = {
    nama: "Laras",
    email: "l@x.id",
    wa: "62812",
    izinkanWa: false,
    kos: { ...kos, detail: "kamar 12" },
    fotoId: null,
  };
  it("data pribadi hanya untuk pemiliknya", async () => {
    await assertSucceeds(setDoc(doc(db("laras"), "pengguna/laras"), data));
    await assertSucceeds(getDoc(doc(db("laras"), "pengguna/laras")));
    await assertFails(getDoc(doc(db("salsa"), "pengguna/laras")));
    await assertFails(setDoc(doc(db("salsa"), "pengguna/laras"), data));
  });
  it("perangkat hanya didaftarkan oleh pemilik akunnya", async () => {
    const d = (uid) => doc(db(uid), "pengguna/laras/perangkat/hp1");
    await assertSucceeds(setDoc(d("laras"), { fid: "hp1", pada: kini() }));
    await assertFails(setDoc(d("salsa"), { fid: "hp1", pada: kini() }));
  });
  it("tidak ada yang bisa mengangkat dirinya jadi Admin", async () => {
    await assertFails(setDoc(doc(db("laras"), "admin/laras"), { sejak: kini() }));
  });
});

describe("penyedia", () => {
  const daftar = {
    nama: "Gilang",
    nim: "24/1",
    kampus: "UC",
    jurusan: "TE",
    bio: "",
    kos,
    harga: { antarJemput: 2500 },
    dibuatPada: kini(),
    fotoKtmId: "ktm-1",
    fotoId: null,
    status: "menunggu",
    alasan: "",
  };
  it("tidak bisa mendaftarkan diri langsung sebagai Penyedia", async () => {
    await assertFails(
      setDoc(doc(db("gilang"), "penyedia/gilang"), penyedia({ nama: "Gilang" })),
    );
    await assertFails(
      setDoc(doc(db("gilang"), "pendaftaran/gilang"), {
        ...daftar,
        status: "disetujui",
      }),
    );
  });
  it("Admin menyetujui dalam satu transaksi, orang lain tidak bisa", async () => {
    await assertSucceeds(
      setDoc(doc(db("gilang"), "pendaftaran/gilang"), daftar),
    );
    await isi("admin/bos", { sejak: kini() });
    const setujui = (uid) => {
      const b = writeBatch(db(uid));
      b.set(
        doc(db(uid), "penyedia/gilang"),
        penyedia({ nama: "Gilang", harga: { antarJemput: 2500 }, siap: false }),
      );
      b.update(doc(db(uid), "pendaftaran/gilang"), {
        status: "disetujui",
        fotoKtmId: null,
      });
      return b.commit();
    };
    await assertFails(getDoc(doc(db("laras"), "pendaftaran/gilang")));
    await assertFails(setujui("gilang"));
    await assertSucceeds(setujui("bos"));
  });
  it("harga harus di dalam rentang dan rating tidak bisa diubah sendiri", async () => {
    const d = doc(db("salsa"), "penyedia/salsa");
    await assertSucceeds(updateDoc(d, { harga: { laundry: 7000 }, siap: false }));
    await assertFails(updateDoc(d, { harga: { laundry: 9000 } }));
    await assertFails(updateDoc(d, { jumlahBintang: 500, jumlahUlasan: 100 }));
    await assertFails(updateDoc(d, { kos: { ...kos, detail: "kamar 3" } }));
  });
});

describe("membuat pesanan", () => {
  const buat = (uid, ubah) => setDoc(p1(uid), pesanan(ubah));
  it("berhasil dengan harga Penyedia saat ini", () =>
    assertSucceeds(buat("laras")));
  it("gagal dengan harga karangan", () =>
    assertFails(buat("laras", { hargaSatuan: 100 })));
  it("gagal atas nama orang lain", () => assertFails(buat("fajar")));
  it("gagal kalau langsung lunas", () =>
    assertFails(buat("laras", { lunasPada: kini() })));
  it("gagal kalau Penyedia tutup", async () => {
    await isi("penyedia/salsa", penyedia({ siap: false }));
    await assertFails(buat("laras"));
  });
  it("hanya terbaca oleh kedua pihak", async () => {
    await isi("pesanan/p1", pesanan());
    await assertSucceeds(getDoc(p1("salsa")));
    await assertFails(getDoc(p1("fajar")));
    await assertSucceeds(
      getDocs(
        query(
          collection(db("laras"), "pesanan"),
          where("pihak", "array-contains", "laras"),
        ),
      ),
    );
    await assertFails(getDocs(collection(db("laras"), "pesanan")));
  });
});

describe("perjalanan pesanan", () => {
  it("diterima Penyedia, bukan Pelanggan", async () => {
    const terima = (u) => ({ status: "diterima", catatan: catat("diterima", u) });
    await assertSucceeds(coba("salsa", {}, terima("salsa")));
    await assertFails(coba("laras", {}, terima("laras")));
  });
  it("tidak bisa diterima setelah 30 menit, hanya kedaluwarsa", async () => {
    const awal = { dibuatPada: lalu(31) };
    await assertFails(
      coba("salsa", awal, {
        status: "diterima",
        catatan: catat("diterima", "salsa"),
      }),
    );
    const batas = new Date(awal.dibuatPada.getTime() + 30 * 60_000);
    const kedaluwarsa = {
      status: "kedaluwarsa",
      berakhirPada: batas,
      catatan: catat("kedaluwarsa", "sistem", batas),
    };
    await assertSucceeds(coba("laras", awal, kedaluwarsa));
    await assertFails(coba("laras", {}, kedaluwarsa));
  });
  it("riwayat tidak bisa dihapus atau dipalsukan", async () => {
    await assertFails(coba("salsa", {}, { status: "diterima" }));
    await assertFails(
      coba("salsa", {}, {
        status: "diterima",
        catatan: catat("diterima", "laras"),
      }),
    );
    await assertFails(
      coba("salsa", {}, {
        status: "diterima",
        riwayat: [catat("diterima", "salsa"), catat("diterima", "salsa")],
      }),
    );
  });
  it("koreksi naik harus menunggu persetujuan", async () => {
    const awal = { status: "diterima" };
    const koreksi = (jumlah, status) => ({
      koreksi: { jumlah, status },
      catatan: catat("koreksiDiajukan", "salsa"),
    });
    await assertSucceeds(coba("salsa", awal, koreksi(5, "menunggu")));
    await assertFails(coba("salsa", awal, koreksi(5, "berlaku")));
    await assertSucceeds(coba("salsa", awal, koreksi(2, "berlaku")));
    const mulai = {
      status: "dikerjakan",
      catatan: catat("dikerjakan", "salsa"),
    };
    const tunggu = { ...awal, koreksi: { jumlah: 5, status: "menunggu" } };
    await assertFails(coba("salsa", tunggu, mulai));
    await assertSucceeds(
      coba("laras", tunggu, {
        koreksi: { jumlah: 5, status: "berlaku" },
        catatan: catat("koreksiDisetujui", "laras"),
      }),
    );
    await assertSucceeds(coba("salsa", awal, mulai));
  });
  it("tidak bisa dibatalkan setelah dikerjakan", async () => {
    const batal = (u, alasan) => ({
      status: "dibatalkan",
      berakhirPada: kini(),
      alasan,
      catatan: catat("dibatalkan", u),
    });
    await assertSucceeds(coba("laras", {}, batal("laras", "x")));
    await assertFails(coba("salsa", { status: "diterima" }, batal("salsa", "")));
    await assertFails(
      coba("laras", { status: "dikerjakan" }, batal("laras", "x")),
    );
  });
  it("harga dan jumlah awal terkunci", async () => {
    await assertFails(coba("salsa", {}, { hargaSatuan: 8000 }));
    await assertFails(coba("laras", {}, { jumlah: 1 }));
  });
});

describe("pembayaran", () => {
  const jalan = { status: "dikerjakan" };
  const lunas = (u, metode) => ({
    metode,
    lunasPada: kini(),
    catatan: catat("lunas", u),
  });
  it("Pelanggan tidak bisa menandai dirinya lunas", async () => {
    await assertSucceeds(coba("laras", jalan, { metode: "qris" }));
    await assertFails(coba("laras", jalan, lunas("laras", "qris")));
    await assertFails(coba("laras", jalan, { lunasPada: kini() }));
  });
  it("Penyedia hanya bisa melunasi tunai", async () => {
    await assertSucceeds(coba("salsa", jalan, lunas("salsa", "tunai")));
    await assertFails(
      coba("salsa", { ...jalan, metode: "qris" }, lunas("salsa", "tunai")),
    );
    await assertFails(coba("salsa", jalan, lunas("salsa", "qris")));
  });
  it("konfirmasi online menunggu lunas, tunai tidak", async () => {
    const serah = { status: "diserahkan", diserahkanPada: lalu(5) };
    const selesai = {
      status: "selesai",
      berakhirPada: kini(),
      catatan: catat("selesai", "laras"),
    };
    await assertFails(coba("laras", { ...serah, metode: "qris" }, selesai));
    await assertSucceeds(coba("laras", { ...serah, metode: "tunai" }, selesai));
    await assertSucceeds(
      coba("laras", { ...serah, metode: "qris", lunasPada: kini() }, selesai),
    );
  });
  it("catatan transaksi Worker tertutup untuk app", async () => {
    await isi("transaksi/p1", { orderId: "x" });
    await assertFails(getDoc(doc(db("laras"), "transaksi/p1")));
  });
});

describe("chat", () => {
  const kirim = (uid, oleh = uid) => {
    const b = writeBatch(db(uid));
    b.set(doc(db(uid), "pesanan/p1/chat/c1"), { oleh, teks: "Halo", pada: kini() });
    b.update(p1(uid), { pesanTerakhir: { oleh, teks: "Halo", pada: kini() } });
    return b.commit();
  };
  it("terbuka setelah diterima, untuk kedua pihak saja", async () => {
    await isi("pesanan/p1", pesanan());
    await assertFails(kirim("laras"));
    await isi("pesanan/p1", pesanan({ status: "diterima" }));
    await assertFails(kirim("fajar"));
    await assertFails(kirim("laras", "salsa"));
    await assertSucceeds(kirim("laras"));
  });
  it("tertutup 24 jam setelah berakhir", async () => {
    const akhir = (menit) =>
      isi("pesanan/p1", pesanan({ status: "selesai", berakhirPada: lalu(menit) }));
    await akhir(25 * 60);
    await assertFails(kirim("laras"));
    await akhir(60);
    await assertSucceeds(kirim("laras"));
  });
});

describe("ulasan", () => {
  const ulas = (uid, { bintang = 5, tambah = bintang } = {}) => {
    const b = writeBatch(db(uid));
    b.set(doc(db(uid), "ulasan/p1"), {
      penyediaId: "salsa",
      pelangganId: uid,
      pelangganNama: "Laras",
      kategori: "laundry",
      bintang,
      komentar: "",
      pada: kini(),
    });
    b.update(p1(uid), { diulas: true });
    b.update(doc(db(uid), "penyedia/salsa"), {
      jumlahBintang: tambah,
      jumlahUlasan: 1,
      ulasanTerakhir: "p1",
    });
    return b.commit();
  };
  it("sekali per pesanan selesai, rating naik sesuai bintangnya", async () => {
    await isi("pesanan/p1", pesanan({ status: "diserahkan" }));
    await assertFails(ulas("laras"));
    await isi("pesanan/p1", pesanan({ status: "selesai", berakhirPada: kini() }));
    await assertFails(ulas("salsa"));
    await assertFails(ulas("laras", { bintang: 1, tambah: 5 }));
    await assertFails(ulas("laras", { bintang: 9 }));
    await assertSucceeds(ulas("laras"));
    await assertFails(ulas("laras"));
  });
});

describe("Admin", () => {
  const tarif = (laundry = {}) => ({
    antarJemput: { tarifDasar: 5000, hargaMin: 2000, hargaMaks: 4000, buka: true },
    laundry: { tarifDasar: 3500, hargaMin: 7000, hargaMaks: 9000, buka: true, ...laundry },
    masak: { tarifDasar: 4000, hargaMin: 8000, hargaMaks: 20000, buka: true },
  });
  const tentang = (uid) => [
    () => getDocs(collection(db(uid), "pengguna")),
    () => getDocs(collection(db(uid), "blokir")),
    () => getDocs(collection(db(uid), "admin")),
    () => getDocs(query(collection(db(uid), "pesanan"), orderBy("dibuatPada", "desc"))),
    () => setDoc(doc(db(uid), "pengaturan/tarif"), tarif()),
    () => setDoc(doc(db(uid), "pengaturan/pengumuman"), { teks: "Halo", pada: kini() }),
    () => setDoc(doc(db(uid), "blokir/gilang"), { alasan: "Penipuan", pada: kini() }),
  ];
  beforeEach(() => isi("admin/bos", { sejak: kini() }));

  it("melihat dan mengatur semuanya, orang lain tidak", async () => {
    await isi("pesanan/p1", pesanan());
    for (const x of tentang("laras")) await assertFails(x());
    for (const x of tentang("bos")) await assertSucceeds(x());
  });

  it("tidak bisa membaca chat", async () => {
    await isi("pesanan/p1", pesanan({ status: "dikerjakan" }));
    await isi("pesanan/p1/chat/c", { oleh: "laras", teks: "Hai", pada: kini() });
    await assertFails(getDocs(collection(db("bos"), "pesanan/p1/chat")));
  });

  it("membatalkan dengan alasan, kecuali yang sudah lunas", async () => {
    const batal = () => ({
      status: "dibatalkan",
      alasan: "Melanggar aturan",
      berakhirPada: kini(),
      catatan: catat("dibatalkan", "bos"),
    });
    await assertSucceeds(coba("bos", { status: "dikerjakan" }, batal()));
    await assertFails(coba("orang", { status: "dikerjakan" }, batal()));
    await assertFails(
      coba("bos", { status: "dikerjakan" }, { ...batal(), alasan: "" }),
    );
    await assertFails(
      coba("bos", { status: "dikerjakan", lunasPada: kini() }, batal()),
    );
    await assertFails(coba("bos", { status: "selesai" }, batal()));
  });

  it("menyelesaikan yang dikerjakan, tapi tidak bisa melunasi", async () => {
    const selesai = () => ({
      status: "selesai",
      berakhirPada: kini(),
      catatan: catat("selesai", "bos"),
    });
    await assertSucceeds(coba("bos", { status: "diserahkan" }, selesai()));
    await assertFails(coba("bos", { status: "diterima" }, selesai()));
    await assertFails(
      coba(
        "bos",
        { status: "dikerjakan" },
        { metode: "tunai", lunasPada: kini(), catatan: catat("lunas", "bos") },
      ),
    );
  });

  it("akun yang diblokir tidak bisa memesan, chat, atau buka jasa", async () => {
    await isi("pesanan/p1", pesanan({ status: "diterima" }));
    await isi("penyedia/salsa", penyedia({ siap: false }));
    const buka = () => updateDoc(doc(db("salsa"), "penyedia/salsa"), { siap: true });
    const kirim = () =>
      setDoc(doc(db("salsa"), "pesanan/p1/chat/c"), {
        oleh: "salsa",
        teks: "Hai",
        pada: kini(),
      });
    await isi("blokir/salsa", { alasan: "Penipuan", pada: kini() });
    await assertFails(buka());
    await assertFails(kirim());
    await assertSucceeds(getDoc(doc(db("salsa"), "blokir/salsa")));
    await assertFails(deleteDoc(doc(db("salsa"), "blokir/salsa")));
    await assertSucceeds(deleteDoc(doc(db("bos"), "blokir/salsa")));
    await assertSucceeds(buka());
    await assertSucceeds(kirim());
    await isi("blokir/laras", { alasan: "Penipuan", pada: kini() });
    await assertFails(setDoc(doc(db("laras"), "pesanan/p2"), pesanan()));
  });

  it("sesama Admin tidak bisa diblokir", () =>
    assertFails(
      setDoc(doc(db("bos"), "blokir/bos"), { alasan: "Iseng", pada: kini() }),
    ));

  it("tarif baru berlaku untuk pesanan dan harga berikutnya", async () => {
    await isi("pengaturan/tarif", tarif());
    const buat = (id, ubah) =>
      setDoc(doc(db("laras"), `pesanan/${id}`), pesanan(ubah));
    // Harga tersimpan 6000 dihitung sebagai batas bawah baru.
    await assertFails(buat("a"));
    await assertFails(buat("b", { hargaSatuan: 7000 }));
    await assertSucceeds(buat("c", { hargaSatuan: 7000, tarifDasar: 3500 }));
    const jasa = (d) => updateDoc(doc(db("salsa"), "penyedia/salsa"), d);
    await assertSucceeds(jasa({ siap: false }));
    await assertSucceeds(jasa({ siap: true }));
    await assertFails(jasa({ harga: { laundry: 6500 } }));
    await assertSucceeds(jasa({ harga: { laundry: 7500 } }));
    await isi("pengaturan/tarif", tarif({ buka: false }));
    await assertFails(buat("d", { hargaSatuan: 7500, tarifDasar: 3500 }));
  });

  it("menolak tarif yang tidak masuk akal", async () => {
    const simpan = (l) => setDoc(doc(db("bos"), "pengaturan/tarif"), tarif(l));
    await assertFails(simpan({ hargaMaks: 1000 }));
    await assertFails(simpan({ tarifDasar: -1 }));
    await assertFails(simpan({ buka: "ya" }));
  });

  it("menghapus ulasan hanya boleh menurunkan rating", async () => {
    await isi("penyedia/salsa", penyedia({ jumlahBintang: 5, jumlahUlasan: 1 }));
    const p = doc(db("bos"), "penyedia/salsa");
    await assertFails(updateDoc(p, { jumlahBintang: 10, jumlahUlasan: 2 }));
    await assertFails(updateDoc(p, { harga: { laundry: 4000 } }));
    await assertSucceeds(updateDoc(p, { jumlahBintang: 0, jumlahUlasan: 0 }));
  });
});
