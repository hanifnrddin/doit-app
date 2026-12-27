import { baca } from "./firestore";
import { kabariDariAdmin } from "./kabar";
import { tutupTagihan } from "./midtrans";
import { pihak } from "./pesanan";

/**
 * Tindak lanjut setelah Admin mengubah pesanan orang lain. Mengembalikan
 * `false` kalau `uid` bukan Admin atau pesanannya miliknya sendiri.
 */
export async function lanjutkanAdmin(
  env: Env,
  uid: string,
  pesananId: string,
): Promise<boolean> {
  const p = await baca(env, `pesanan/${pesananId}`);
  if (!p || pihak(p, uid) || !(await baca(env, `admin/${uid}`))) return false;
  // Tagihan pesanan yang dibatalkan tidak boleh masih bisa dibayar.
  if (p.data.status === "dibatalkan") await tutupTagihan(env, pesananId);
  await kabariDariAdmin(env, uid, p, pesananId);
  return true;
}
