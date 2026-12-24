import { initializeTestEnvironment } from "@firebase/rules-unit-testing";
import { doc, setDoc, writeBatch } from "firebase/firestore";
import { readFileSync } from "node:fs";
import { test } from "node:test";

// Memutar ulang semua tulisan yang benar-benar dibuat kode Dart (direkam oleh
// test/data/kontrak_server_test.dart) terhadap Security Rules.
const baca = (n) => readFileSync(new URL(n, import.meta.url), "utf8");

test("Security Rules menerima semua tulisan dari app", async () => {
  const uji = await initializeTestEnvironment({
    projectId: "demo-doit-rekaman",
    firestore: { rules: baca("../firestore.rules") },
  });
  await uji.clearFirestore();
  await uji.withSecurityRulesDisabled((c) =>
    setDoc(doc(c.firestore(), "admin/admin"), { sejak: new Date() }),
  );
  const mulai = Date.now();
  const buka = (n) => {
    if (Array.isArray(n)) return n.map(buka);
    if (n === null || typeof n !== "object") return n;
    if ("$selisihMs" in n) return new Date(mulai + n.$selisihMs);
    return Object.fromEntries(Object.entries(n).map(([k, v]) => [k, buka(v)]));
  };
  const db = {};
  for (const [i, langkah] of JSON.parse(baca("./rekaman.json")).entries()) {
    const uid = langkah.sebagai;
    db[uid] ??= uji.authenticatedContext(uid).firestore();
    const b = writeBatch(db[uid]);
    for (const t of langkah.tulisan) {
      const d = doc(db[uid], t.jalur);
      if (t.aksi === "tulis") b.set(d, buka(t.data));
      if (t.aksi === "perbarui") b.update(d, buka(t.data));
      if (t.aksi === "hapus") b.delete(d);
    }
    try {
      await b.commit();
    } catch (e) {
      const isi = JSON.stringify(langkah.tulisan).slice(0, 600);
      throw new Error(`Langkah ${i} (${uid}) ditolak: ${isi}\n${e.message}`);
    }
  }
  await uji.cleanup();
});
