import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  collection,
  doc,
  getDoc,
  getDocs,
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
