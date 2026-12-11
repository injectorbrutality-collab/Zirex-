# Panduan Deploy ZIREX ke Cloudflare Workers + D1

Panduan ini untuk folder proyek `zirex/`. Gunakan komputer dengan Node.js LTS dan npm. Jangan mengirimkan `SESSION_SECRET`, `SETUP_TOKEN`, password admin, atau token Cloudflare kepada siapa pun.

## A. Siapkan akun dan perangkat

1. Buat/masuk ke akun Cloudflare.
2. Pasang Node.js versi LTS dari https://nodejs.org.
3. Ekstrak ZIP ini.
4. Buka terminal pada folder `zirex/` (folder yang berisi `package.json`).

## B. Pasang dependensi dan periksa kode

Jalankan satu per satu:

```bash
npm install
npm run check:frontend
npm run typecheck
```

Jika `npm run typecheck` gagal, jangan deploy dulu. Simpan pesan error lengkap untuk diperiksa.

## C. Buat database D1

Masuk ke Cloudflare melalui Wrangler:

```bash
npx wrangler login
npx wrangler d1 create zirex-db
```

Cloudflare akan menampilkan `database_id`. Salin ID tersebut, lalu buka `wrangler.toml`. Ganti:

```toml
database_id = "REPLACE_WITH_YOUR_D1_DATABASE_ID"
```

dengan ID database yang baru dibuat. Jangan mengubah `database_name`, `binding`, atau `migrations_dir`.

## D. Atur domain/origin

Di `wrangler.toml`, bagian `[vars]`, tambahkan baris berikut dengan alamat situs produksi yang tepat:

```toml
ALLOWED_ORIGIN = "https://nama-domain-anda.com"
```

Jika belum punya domain sendiri, deploy pertama dapat memakai alamat `workers.dev`. Setelah URL Worker diketahui, set `ALLOWED_ORIGIN` ke origin `https://NAMA-WORKER.NAMA-AKUN.workers.dev`, lalu deploy ulang. Nilainya harus sama persis dengan origin browser, tanpa path dan tanpa garis miring di akhir. Jangan gunakan `*`.

## E. Buat rahasia server

Buat dua nilai acak yang berbeda, masing-masing minimal 32 karakter. Contoh cara membuat nilai acak di terminal:

```bash
openssl rand -base64 48
```

Jalankan perintah berikut dan masukkan nilai acak ketika diminta:

```bash
npx wrangler secret put SESSION_SECRET
npx wrangler secret put SETUP_TOKEN
```

Jangan taruh kedua nilai ini di `wrangler.toml`, kode frontend, GitHub, atau pesan publik.

## F. Jalankan migrasi database

Untuk database lokal (pengujian):

```bash
npm run db:local
```

Untuk database Cloudflare produksi:

```bash
npm run db:remote
```

Pastikan ketiga file migrasi diterapkan berurutan: `0001_init.sql`, `0002_security_and_ledger.sql`, lalu `0003_search_indexes.sql`.

## G. Uji lokal dan deploy

```bash
npm run dev
```

Buka URL lokal yang diberikan Wrangler. Uji daftar akun, login, pembuatan transaksi, gabung transaksi, bukti pembayaran, notifikasi, dan panel admin. Untuk deploy:

```bash
npm run typecheck
npm run deploy
```

Catat URL Worker yang ditampilkan.

## H. Buat akun administrator pertama

Setelah migrasi dan secret sudah diatur, panggil endpoint setup satu kali. Ganti nilai contoh dengan data Anda sendiri dan gunakan `SETUP_TOKEN` yang Anda buat di langkah E.

Contoh menggunakan curl:

```bash
curl -X POST "https://NAMA-WORKER.NAMA-AKUN.workers.dev/api/setup" \
  -H "Content-Type: application/json" \
  -d '{"name":"Administrator","email":"admin@domain-anda.com","password":"Password-Unik-Minimal-10-Karakter","setup_token":"ISI_SETUP_TOKEN"}'
```

Ganti URL dengan URL Worker aktual. Jangan bagikan perintah yang berisi token/password. Endpoint setup hanya bisa berhasil ketika belum ada pengguna; setelah akun pertama dibuat, setup terkunci. Login melalui situs menggunakan email dan password admin tersebut.

## I. Pemeriksaan setelah deploy

- Buka `https://URL-WORKER/api/health`; endpoint ini seharusnya memberi respons sehat.
- Daftarkan akun pengguna uji.
- Buat transaksi uji dan gabung sebagai penjual dari akun berbeda.
- Uji seluruh alur pembayaran hanya dengan data uji.
- Periksa log Worker di Cloudflare jika ada error.
- Pastikan origin produksi `ALLOWED_ORIGIN` sudah benar.

## Batasan penting sebelum transaksi uang sungguhan

Versi ini mencatat instruksi QRIS/transfer manual, bukti pembayaran, keputusan admin, dan pencairan manual. Status `funds_held` hanyalah status di aplikasi, bukan bukti dana benar-benar ditahan oleh rekening escrow/trust berizin. Jangan menerima atau menahan dana pelanggan sebagai layanan escrow sebelum integrasi penyedia pembayaran/escrow berizin dan tinjauan hukum yang sesuai.

Bukti pembayaran saat ini disimpan sebagai base64 di D1. Untuk produksi, pindahkan file bukti ke private Cloudflare R2 dan sajikan hanya melalui endpoint unduhan terautentikasi. README juga mencatat pekerjaan penguatan produksi yang masih diperlukan: verifikasi email, reset password, MFA admin, backup, monitoring, kebijakan retensi data, perlindungan abuse tambahan, dan audit keamanan independen.

## Status pengujian paket

Pemeriksaan statis `node --check public/app.js` dan eksekusi ketiga migrasi SQL pada SQLite lokal berhasil. Instalasi dependensi, kompilasi TypeScript Cloudflare, pengujian browser end-to-end, integrasi D1 remote, dan deployment langsung memerlukan lingkungan serta akun Cloudflare Anda; hal-hal tersebut belum diklaim berhasil.
