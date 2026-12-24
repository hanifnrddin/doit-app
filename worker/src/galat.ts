/** Kesalahan yang pesannya aman ditampilkan ke pengguna. */
export class Galat extends Error {
  constructor(
    readonly status: number,
    pesan: string,
  ) {
    super(pesan);
  }
}
