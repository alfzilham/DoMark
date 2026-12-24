# ARCHITECTURE.md - DoMark Web

**Status:** Draft untuk review
**Tanggal:** 2026-10-29 (diperbarui 2026-11-01: hasil spike Fumadocs, metadata ikon, logo per tema)
**Melengkapi:** SPEC.md (halaman & kontrak), DESIGN.md (visual)
**Induk:** `ARCHITECTURE.md` DoMark Mobile. Prinsip reliability di sana berlaku juga di sini.

Dokumen ini mencakup **keputusan arsitektur teknis situs web**: stack, struktur repo, sinkronisasi changelog, i18n, mesin dokumentasi, deploy, keamanan, dan pengujian. Detail granular per komponen ditentukan di implementation plan.

---

## 1. Prinsip Arsitektur

1. **Reliability di atas kemudahan development**, sama seperti mobile. Kegagalan yang paling dihindari adalah yang **senyap**: terjemahan hilang tapi tidak ketahuan, dokumentasi menjelaskan fitur yang belum ada, changelog basi tanpa ada yang tahu.
2. **Gagal keras saat build, bukan diam-diam saat dijalankan.** Pemeriksaan konten (paritas bahasa, frontmatter, gerbang status, tautan) dijalankan sebelum build selesai.
3. **Sumber kebenaran tunggal.** Changelog dari GitHub, nilai produk dari satu berkas konfigurasi. Salinan hanya boleh turunan, tidak boleh menjadi sumber kedua.
4. **Situs statis sedapat mungkin.** Kode server: route webhook, pengambilan rilis dengan cache, dan satu cron sinkronisasi rating/ulasan Google Play (section 11).
5. **Tanpa data pengunjung.** Tidak ada database pengunjung, sesi, analytics, atau skrip pelacak. Satu-satunya data yang disimpan adalah snapshot ulasan dan rating publik Google Play (section 11).
6. **Performa adalah fitur.** Komponen animasi berat (Gradient ASCII, Particle Text) dipertahankan, tetapi dibatasi: tanpa interaksi kursor, dimuat lazy, punya anggaran dan fallback (section 12).

---

## 2. ADR-001: Next.js di Subfolder `web/`, Deploy ke Vercel

**Status:** Accepted (keputusan user)

### Context
Situs pendamping DoMark Mobile perlu landing page, dokumentasi, changelog sinkron GitHub Releases, dan halaman legal. User memutuskan memakai Next.js fullstack, tanpa login, ditempatkan di dalam repo DoMark Mobile, dan di-deploy ke Vercel.

### Decision
Aplikasi Next.js (App Router, TypeScript) berada di `web/` pada repo `alfzilham/DoMark-Mobile`. Vercel diarahkan ke Root Directory `web/`.

### Options Considered

| Dimensi | Repo terpisah | Subfolder `web/` di repo mobile (dipilih) |
|---|---|---|
| Sumber changelog | Webhook dari repo lain, atau konfigurasi lintas repo | Release dan webhook ada di repo yang sama |
| Dokumen berubah bersama kode | Dua PR terpisah | Satu PR bisa mengubah fitur dan dokumentasinya |
| Pemisahan toolchain | Bersih | Perlu disiplin (`node_modules`, build, CI) |
| Pemicu deploy | Hanya perubahan web | Commit mobile bisa ikut memicu deploy kalau tidak diatur |

### Consequences
- Folder `web/` mandiri: `package.json`, lockfile, dan konfigurasi sendiri; tidak membaca file di luar `web/`.
- Commit yang hanya menyentuh kode mobile **tidak boleh** memicu deploy web. Gunakan Ignored Build Step di Vercel (section 8).
- Rilis aplikasi baru **tidak membutuhkan** deploy web: changelog diperbarui lewat revalidasi (section 3).
- `.gitignore` dan CI mobile tidak boleh terganggu berkas web (dan sebaliknya).
- Ketentuan Vercel Hobby (non-komersial) perlu diverifikasi sebelum go-live (PRD section 9).

---

## 3. ADR-002: Sinkronisasi Changelog

**Status:** Accepted

### Context
Changelog di halaman About aplikasi membuka halaman web. Isinya harus otomatis mengikuti GitHub Releases di `alfzilham/DoMark-Mobile` tanpa publikasi manual dua kali.

### Decision
**GitHub API adalah sumber kebenaran. Webhook hanya pemicu.**

1. Server mengambil daftar rilis dari GitHub Releases API dan men-cache hasilnya dengan **tag cache** `releases` dan **kedaluwarsa waktu 1 jam**.
2. Saat rilis dipublikasikan, GitHub mengirim webhook ke `/api/github-webhook`. Route memverifikasi tanda tangan, lalu membatalkan cache tag `releases`. Request berikutnya mengambil data segar dari API.
3. Isi payload webhook **tidak pernah** dipakai untuk merender halaman. Payload hanya mengatakan "ada yang berubah"; apa yang berubah dibaca ulang dari API.

### Kenapa bukan mengisi halaman dari payload webhook
Payload adalah satu peristiwa, bukan keadaan. Webhook yang terlewat, datang dobel, atau datang tidak berurutan akan membuat halaman menyimpang dari GitHub. Dengan menjadikan webhook sebagai pemicu saja, semua kegagalan webhook turun menjadi "halaman sedikit terlambat" (maksimal sampai kedaluwarsa waktu), bukan "halaman salah". Ini prinsip yang sama dengan checkpoint di mobile: indeks cepat boleh basi, sumber kebenaran tidak.

### Kontrak Webhook

| Aspek | Aturan |
|---|---|
| Endpoint | `POST /api/github-webhook`, runtime Node.js |
| Konfigurasi di GitHub | Settings → Webhooks → Add webhook. Payload URL `https://<domain>/api/github-webhook`, Content type `application/json`, Secret = `GITHUB_WEBHOOK_SECRET`, event: hanya **Releases** |
| Verifikasi | HMAC-SHA256 atas **raw body** dengan secret, dibandingkan ke header `X-Hub-Signature-256` secara constant-time |
| Secret tidak terset | **Gagal keras (500)**, bukan menerima semua request |
| Header/tanda tangan salah | 401, tidak ada revalidasi |
| `ping` | 200 |
| `release` | Revalidasi cache `releases`, 200 |
| Event lain | 200, diabaikan |
| Idempotensi | Revalidasi berulang aman; tidak ada efek samping lain |

```ts
// src/app/api/github-webhook/route.ts
import { createHmac, timingSafeEqual } from "node:crypto";
import { revalidateReleases } from "@/lib/releases/revalidate";

export const runtime = "nodejs";

function isValidSignature(rawBody: string, header: string | null, secret: string): boolean {
  if (!header?.startsWith("sha256=")) return false;
  const expected = Buffer.from(
    "sha256=" + createHmac("sha256", secret).update(rawBody).digest("hex"),
  );
  const received = Buffer.from(header);
  return received.length === expected.length && timingSafeEqual(received, expected);
}

export async function POST(request: Request) {
  const secret = process.env.GITHUB_WEBHOOK_SECRET;
  if (!secret) return new Response("Server misconfigured", { status: 500 });

  const rawBody = await request.text(); // wajib raw, sebelum JSON.parse
  if (!isValidSignature(rawBody, request.headers.get("x-hub-signature-256"), secret)) {
    return new Response("Invalid signature", { status: 401 });
  }

  if (request.headers.get("x-github-event") === "release") {
    await revalidateReleases();
  }
  return new Response("ok", { status: 200 });
}
```

### Pengambilan Rilis
- `GET https://api.github.com/repos/alfzilham/DoMark-Mobile/releases?per_page=30`, header `Accept: application/vnd.github+json` dan `X-GitHub-Api-Version`.
- `Authorization: Bearer <GITHUB_TOKEN>` hanya bila token terset. Opsional untuk repo publik (menaikkan batas rate), wajib untuk repo privat.
- Rilis `draft: true` dibuang. Rilis `prerelease: true` ditampilkan dengan badge.
- Release body (Markdown) dirender dengan pipeline remark/rehype dan **rehype-sanitize**. Konvensi bagian `## English` dan `## Bahasa Indonesia` diurai oleh fungsi murni `parseReleaseSections(body, locale)` yang punya tes sendiri; kalau konvensi tidak ada, body ditampilkan utuh.
- **Pemanggilan API cache Next.js yang spesifik versi (mis. `revalidateTag` dan profil cache di Next 16) dibungkus satu fungsi `revalidateReleases()`.** Tidak ada tempat lain yang memanggilnya. Pemutakhiran versi Next hanya menyentuh satu berkas.

### Kegagalan dan Perilaku
| Kegagalan | Perilaku |
|---|---|
| Webhook terlewat | Halaman basi paling lama sampai kedaluwarsa waktu (1 jam) |
| GitHub API gagal, cache ada | Sajikan cache terakhir |
| GitHub API gagal, cache kosong | Keadaan error dengan tautan ke halaman Releases di GitHub; build/halaman tidak crash |
| Rate limit | Tertangani oleh cache; token server-side bila perlu |

---

## 4. ADR-003: Internasionalisasi dan Routing

**Status:** Accepted, dengan satu default yang bisa diubah

### Decision
- `next-intl` dengan segmen route `[locale]`, locale `en` dan `id`, prefiks selalu ada (`/en/...`, `/id/...`).
- `/` diarahkan berdasarkan `Accept-Language`; fallback ke locale default.
- **Locale default: `id`.** Alasan: audiens primer adalah mahasiswa Indonesia dan harga dalam Rupiah. Mudah diubah di satu berkas konfigurasi.
- Pesan UI di `messages/{en,id}.json`. Konten panjang (docs, legal) di MDX per bahasa, bukan di JSON.
- Slug identik antar bahasa. `hreflang` dan language switcher dibangun dari kesamaan slug.
- Interseptor request (di Next 16 bernama `proxy`, sebelumnya `middleware`) hanya menangani penentuan locale; nama berkas mengikuti versi Next terpasang.

### Konsekuensi
- Setiap string yang tampil ke pengunjung (termasuk `aria-label` Theme Toggler dan language switcher) berasal dari pesan i18n.
- Paritas bahasa dijaga di build (section 5.3), bukan oleh disiplin manual.

---

## 5. Konten dan Konfigurasi

### 5.1 Konfigurasi Produk: Sumber Tunggal

Nilai yang dipakai di banyak tempat hidup di `src/config/product.ts`, dan halaman MDX membacanya lewat komponen (mis. `<Limit name="freeDailyConversions" />`), tidak diketik ulang:

```ts
export const product = {
  name: "DoMark",
  repo: "alfzilham/DoMark-Mobile",
  formats: ["docx", "pptx", "xlsx", "xls", "pdf"],
  limits: {
    free: { dailyConversions: 2, maxFileMB: 10, filesPerRun: 1 },
    premium: { maxFileMB: 50 },
  },
  quotaResetUtc: "00:00",
  // Ditetapkan user 2026-10-31. BERBEDA dari dokumen mobile (12.500 / 6.500).
  // Periode penagihan dan masa berlaku diskon belum ditentukan: jangan dikarang.
  pricing: { regularIdr: 34999, discountIdr: 13999, period: null },
  contact: {
    email: "alfizilham@gmail.com",
    whatsapp: "0878-2206-5257",
    github: "github.com/alfzilham",
  },
  // Butir fitur untuk kartu Free vs Premium. Status default "planned" sampai
  // diverifikasi ke aplikasi, mis. { id: "merge", tier: "premium", status: "planned" }.
} as const;
```

Nilai di atas (kecuali `pricing` dan `contact`, yang ditetapkan user pada 2026-10-31) disalin dari `SPEC.md` mobile section 4 dan 5 dan **bukan** sumber kebenaran produk; `SPEC.md` mobile tetap sumbernya. Konsekuensi: mengubah batas atau harga di mobile berarti mengubah berkas ini juga (dicatat di `CONTEXT.md`). Hanya satu salinan di sisi web, jadi tidak ada penyimpangan di dalam web.

### 5.2 ADR-004: Mesin Dokumentasi

**Status:** Accepted setelah spike implementasi awal pada 2026-11-01

Kebutuhan: sidebar, daftar isi halaman, pencarian per bahasa, tautan sebelumnya/berikutnya, MDX dengan komponen kustom, tampilan responsif desktop/tablet/mobile.

| Opsi | Kelebihan | Risiko |
|---|---|---|
| **Fumadocs** (`fumadocs-core`, `fumadocs-ui`, `fumadocs-mdx`) | Sidebar, TOC, pencarian, prev/next, dukungan i18n | Punya sistem i18n sendiri yang harus berdampingan dengan `next-intl`; kecocokan versi Next; kustomisasi tema ke token DoMark |
| Pipeline MDX sendiri (MDX + generator sidebar/TOC + pencarian statis) | Kontrol penuh, satu sistem i18n, gerbang status dan paritas natural | Lebih banyak kode untuk dirawat solo developer |

**Keputusan:** Fumadocs dipakai untuk implementasi awal. Pemeriksaan spike pada kode web menunjukkan:
1. Route docs berada di segmen `[locale]`, memakai konfigurasi `next-intl`, dan build produksi EN/ID berhasil.
2. Loader menghapus halaman `planned` dari storage saat produksi; route, page tree, dan pencarian menggunakan storage yang sama. Smoke check halaman resume planned menghasilkan 404.
3. Tampilan docs memakai stylesheet Fumadocs bersama token CSS DoMark dan selector tema `.dark`; build berhasil dengan dua peringatan selector `::highlight(fd-search)` dari CSS dependensi.
4. Build memakai Next.js dan Tailwind yang terkunci di project dan berhasil setelah cache native SWC dapat diakses.

Pipeline MDX sendiri tetap opsi fallback, tetapi belum dibuat sebagai implementasi kedua. Opsi itu perlu membangun dan memelihara sendiri generator sidebar, daftar isi, prev/next, search index per bahasa, dan sinkronisasi status. Fumadocs memenuhi gerbang fungsional spike sehingga biaya pemeliharaan tersebut belum diperlukan. Layout tiga kolom dan perilaku responsif di `DESIGN.md` section 5 tidak bergantung pada pilihan ini.

### 5.3 Validasi Konten Saat Build

Skrip `scripts/validate-content.ts` berjalan di `prebuild` dan di CI. **Build gagal** bila:

1. Frontmatter tidak lengkap atau tidak sesuai skema (`SPEC.md` section 4.2)
2. Ada halaman di satu bahasa tanpa padanan di bahasa lain (docs dan legal)
3. Halaman `released` menautkan halaman `planned`
4. Tautan internal mengarah ke halaman yang tidak ada
5. `released` tanpa `since` dan `verifiedAgainst`
6. Slug berbeda antar bahasa untuk padanan yang sama

Skrip ini punya tes sendiri dengan fixture yang sengaja rusak (tes yang tidak pernah gagal tidak membuktikan apa-apa).

---

## 6. Tema

- `next-themes` dengan `attribute="class"`, `defaultTheme="system"`, `enableSystem`. `<html>` memakai `suppressHydrationWarning`.
- Dark mode berbasis class (kompatibel dengan Tailwind dan dengan cara Theme Toggler menukar class `dark` saat transisi).
- **Theme Toggler** dari Animate UI (`@animate-ui/react`, bergantung pada `motion`) berbasis View Transitions API. Komponen menerima `theme`, `resolvedTheme`, `setTheme`, `direction` dari state tema pihak ketiga dan menyediakan render-prop `{ effective, toggleTheme }`. Perilaku bawaan yang dimanfaatkan: tanpa animasi bila browser tidak mendukung View Transitions atau pengguna memilih reduced motion, dan saat render server/hidrasi `effective` bernilai `'system'`.

```tsx
"use client";
import {
  ThemeToggler,
  type Resolved,
  type ThemeSelection,
} from "@animate-ui/react/primitives/effects/theme-toggler";
import { Monitor, Moon, Sun } from "lucide-react";
import { useTheme } from "next-themes";

const NEXT: Record<ThemeSelection, ThemeSelection> = {
  light: "system",
  system: "dark",
  dark: "light",
};
const ICONS = { light: Sun, dark: Moon, system: Monitor };

export function ThemeToggle() {
  const { theme, resolvedTheme, setTheme } = useTheme();
  return (
    <ThemeToggler
      theme={(theme ?? "system") as ThemeSelection}
      resolvedTheme={(resolvedTheme ?? "light") as Resolved}
      setTheme={setTheme}
    >
      {({ effective, toggleTheme }) => {
        const Icon = ICONS[effective];
        return (
          <button
            type="button"
            className="theme-toggle"
            // label dari pesan i18n, bukan string literal
            aria-label={`Theme: ${effective}. Switch to ${NEXT[effective]}`}
            onClick={() => toggleTheme(NEXT[effective])}
          >
            <Icon aria-hidden />
          </button>
        );
      }}
    </ThemeToggler>
  );
}
```

Siklus mode: light, system, dark, kembali ke light. Ikon mengikuti mode terpilih (bukan hanya tema yang berlaku), supaya mode "system" terlihat berbeda dari terang atau gelap. Gaya tombol ada di `DESIGN.md` section 6.

---

## 7. Struktur Project (Level Tinggi)

```
web/
├── docs/reactbits/                   # rujukan komponen React Bits (md) untuk Codex CLI; bukan bagian build
├── content/
│   ├── docs/{en,id}/<grup>/<halaman>.mdx
│   └── legal/{en,id}/{privacy,terms}.mdx
├── messages/{en,id}.json
├── public/                           # brand/ (mark per tema), favicon dan gambar Open Graph
├── scripts/validate-content.ts
├── src/
│   ├── app/
│   │   ├── [locale]/
│   │   │   ├── layout.tsx
│   │   │   ├── page.tsx                  # landing
│   │   │   ├── docs/[[...slug]]/page.tsx
│   │   │   ├── changelog/page.tsx
│   │   │   ├── privacy/page.tsx
│   │   │   ├── terms/page.tsx
│   │   │   ├── getting-started/convert-a-file/page.tsx   # placeholder "Coming Soon"
│   │   │   └── not-found.tsx
│   │   ├── api/github-webhook/route.ts
│   │   ├── api/cron/play-feedback/route.ts
│   │   ├── sitemap.ts
│   │   └── robots.ts
│   ├── components/                       # layout, landing, docs, changelog, ui
│   ├── config/product.ts                 # sumber tunggal nilai produk
│   ├── i18n/                             # routing, request config
│   ├── lib/
│   │   ├── releases/                     # fetch, parseReleaseSections, revalidate
│   │   ├── play-feedback/                # snapshot ulasan, laporan rating, selectTestimonials
│   │   └── content/                      # loader dan skema frontmatter
│   └── styles/tokens.css                 # design tokens (DESIGN.md section 2)
├── tests/
├── next.config.ts
└── package.json
```

Dokumen proyek web (`PRD.md`, `SPEC.md`, `ARCHITECTURE.md`, `DESIGN.md`, `CONTEXT.md`) berada di root `web/`. Detail isi tiap folder ditentukan di implementation plan.

---

## 8. Deploy dan Environment

### 8.1 Vercel
- Root Directory: `web/`.
- **Ignored Build Step:** commit yang tidak mengubah `web/` tidak memicu build. Usulan perintah: `git diff --quiet HEAD^ HEAD -- .` (exit 0 berarti lewati build). Perlu diverifikasi di dashboard karena perilaku bergantung pada setelan monorepo Vercel.
- Preview deployment memakai `VERCEL_ENV !== "production"` untuk menyertakan halaman `planned` (`SPEC.md` section 4.3).
- Cron: `vercel.json` memuat satu entri cron harian untuk `/api/cron/play-feedback`. Di Hobby cron hanya boleh sekali sehari dengan presisi per jam (dapat meleset hingga 59 menit); frekuensi lebih tinggi butuh Pro (section 11).

### 8.2 Variabel Lingkungan

| Variabel | Wajib | Keterangan |
|---|---|---|
| `GITHUB_WEBHOOK_SECRET` | ya (produksi) | Rahasia HMAC webhook. Server-side saja |
| `GITHUB_TOKEN` | repo privat: ya; publik: opsional | Token baca Releases. Server-side saja, hak akses minimum |
| `NEXT_PUBLIC_SITE_URL` | ya | Domain situs (belum ditentukan) |
| `NEXT_PUBLIC_PLAY_STORE_URL` | tidak sampai listing ada | Kosong berarti tombol hero dalam keadaan "segera hadir" (`SPEC.md` section 14) |
| `CRON_SECRET` | ya (produksi, bila sinkron Play aktif) | Rahasia Bearer untuk endpoint cron. Server-side saja |
| `GOOGLE_SERVICE_ACCOUNT_JSON` | ya bila sinkron Play aktif | Kredensial service account. Server-side saja; jangan di-commit |
| `PLAY_PACKAGE_NAME` | ya bila sinkron Play aktif | Nama paket Android (belum ada; jangan dikarang) |
| `PLAY_REPORTS_BUCKET` | ya bila sinkron Play aktif | Bucket Cloud Storage laporan Play Console (ID dari Play Console > Download reports) |
| Token penyimpanan snapshot | ya bila sinkron Play aktif | Mis. `BLOB_READ_WRITE_TOKEN` bila memakai Vercel Blob |

Rahasia tidak pernah di-commit. Variabel `NEXT_PUBLIC_*` terlihat oleh klien, jadi hanya berisi nilai yang memang publik.

---

## 9. Keamanan

- Webhook: verifikasi HMAC constant-time atas raw body, gagal keras bila secret tidak ada, tidak mempercayai isi payload.
- Konten eksternal (release body) selalu disanitasi sebelum dirender; tautan eksternal memakai `rel="noopener noreferrer"`.
- Tanpa skrip pihak ketiga; font dihosting lewat `next/font`.
- Header keamanan dasar (`Content-Security-Policy` yang disesuaikan, `X-Content-Type-Options`, `Referrer-Policy`, `Permissions-Policy`), dikonfigurasi di `next.config.ts`. Aturan CSP final ditentukan setelah mesin docs dikunci.
- Tidak ada penyimpanan data pengunjung. Snapshot ulasan Google Play berisi data publik (nama tampilan, peringkat, teks) dan tetap diperlakukan hati-hati: dirender sebagai teks (di-escape), bukan HTML.
- Endpoint cron hanya menerima `Authorization: Bearer <CRON_SECRET>` (perbandingan constant-time). Tanpa secret terkonfigurasi, respons 500, bukan terbuka.
- Service account Google: izin seminimal mungkin (baca info aplikasi dan baca bucket laporan). Kredensial hanya sebagai variabel lingkungan server; tidak dikirim ke klien dan tidak di-log.
- Kontak publik (email, WhatsApp) tampil atas keputusan user; tidak ada formulir yang mengumpulkan data pengunjung.

---

## 10. Pengujian

| Tes | Yang dikunci |
|---|---|
| Unit: verifikasi tanda tangan webhook | Valid, tanda tangan salah, header hilang, panjang berbeda, body dimodifikasi satu karakter, secret tidak ada |
| Unit: `parseReleaseSections` | Dua bahasa lengkap, salah satu hilang, tidak ada konvensi, kapitalisasi heading |
| Unit: kontras token | Menghitung rasio WCAG nyata dari token di `tokens.css` dan gagal bila turun di bawah ambang (padanan `design_contrast_test.dart` di mobile) |
| Unit: `validate-content` | Tiap aturan di section 5.3 gagal pada fixture yang sengaja rusak |
| Unit: `product.ts` | Bentuk dan nilai masuk akal (mis. batas premium lebih besar dari gratis) |
| E2E ringan (Playwright) | Layout docs di lebar desktop, tablet, mobile; siklus Theme Toggler dan persistensinya; footer rata kiri/kanan; pergantian bahasa mempertahankan halaman |
| Build | `next build` lolos dengan `validate-content` |
| Lighthouse (CI atau manual) | Target di PRD section 8 |
| Lighthouse CI + anggaran bundel | Target section 12 dan PRD section 8; bundel splash/ASCII tidak masuk halaman docs |
| Unit: `selectTestimonials` | Maks 10, hanya bertulisan dan 4-5 bintang, tanpa email/telepon, terbaru dulu; snapshot kosong menghasilkan daftar kosong (section disembunyikan) |
| Unit: merge snapshot | Idempoten menurut `reviewId`, pembatasan N, urutan |
| Unit: parser CSV rating | Kolom hilang, encoding tak terduga, baris kosong, bulan tanpa data: harus menolak, bukan menebak |
| Unit: auth cron | Secret benar, salah, hilang, dan secret tidak terkonfigurasi |
| Unit: `nextNavbarState` | Sembunyi saat gulir bawah, muncul saat gulir atas, tetap tampil di dekat puncak, tidak sembunyi saat terbuka atau fokus di dalam |
| Unit: format harga | Rp34.999 dicoret dan Rp13.999 tampil; tanpa `discountIdr` tampil satu harga; `period: null` tidak menulis label periode |
| E2E: kartu Free vs Premium | Efek hover/fokus aktif hanya di perangkat hover tanpa reduced motion |
| E2E: splash | Hanya di landing; tidak muncul di docs; dilewati saat reduced motion; tidak menahan halaman bila chunk gagal |
| E2E: tanpa data Play | Navbar tanpa bintang dan tanpa section Testimonial |

Tes yang menyatakan "tidak ada masalah" harus dibuktikan bisa gagal: tiap tes validasi punya kasus rusak yang sengaja dibuat.

---

## 11. ADR-005: Sinkronisasi Rating dan Ulasan Google Play

**Status:** Proposed. Arah diputuskan user 2026-10-31 (otomatis penuh); detail teknis perlu validasi setelah listing Play ada.

### Context
Navbar menampilkan rating rata-rata Google Play dan section Testimonial menampilkan ulasan nyata dari Google Play (maksimal 10 kartu), keduanya sinkron otomatis. Bila belum ada data, keduanya disembunyikan (`SPEC.md` section 6.1 dan 6.10).

### Fakta yang Membatasi Desain
- Play Developer API `reviews.list` hanya mengembalikan ulasan **dari satu minggu terakhir** dan tidak punya method rata-rata rating. Ini dari dokumentasi API yang dibaca saat perencanaan; verifikasi dengan dokumentasi resmi terbaru saat implementasi.
- Satu-satunya sumber resmi rating rata-rata yang ditemukan: laporan statistik "ratings" di Cloud Storage Play Console (pola berkas `stats/ratings/ratings_<package>_YYYYMM_overview.csv`). Isi kolom, encoding, dan ada tidaknya nilai rata-rata **belum terverifikasi**.
- Vercel Hobby: cron hanya sekali sehari dengan presisi per jam (dapat meleset hingga 59 menit); sekali per menit butuh Pro.
- Akun Play Console dan listing belum ada, jadi seluruh jalur ini belum bisa diuji dengan data nyata.

### Decision
1. **Cron harian** (`vercel.json`) memanggil `GET /api/cron/play-feedback` dengan header `Authorization: Bearer <CRON_SECRET>`.
2. Handler mengambil (a) ulasan terbaru lewat Play Developer API (`androidpublisher`, service account) dan (b) rating rata-rata dari laporan statistik di Cloud Storage.
3. Ulasan **digabung ke snapshot** menurut `reviewId` (idempoten). Ini perlu karena API hanya melihat satu minggu ke belakang: tanpa snapshot, ulasan lama hilang dari situs. Snapshot menyimpan paling banyak N ulasan terbaru (usulan N = 50) agar tetap kecil.
4. Snapshot disimpan di penyimpanan server (usulan: Vercel Blob berisi satu berkas JSON; alternatif: Redis lewat Marketplace) dan dibaca server-side dengan cache bertag `play-feedback`. Setelah penulisan berhasil, cron membatalkan tag tersebut.
5. Halaman memilih kartu dari snapshot dengan fungsi murni `selectTestimonials(snapshot)` (aturan di `SPEC.md` section 6.10, maksimal 10).
6. **Hanya data publik** yang disimpan. Tidak ada data pengunjung. Balasan developer tidak disimpan.
7. Tidak ada data berarti tidak ada tampilan: navbar tanpa bintang, section Testimonial tidak dirender.

```ts
type PlayReview = {
  reviewId: string;
  authorName: string;
  rating: 1 | 2 | 3 | 4 | 5;
  text: string;
  language: string;
  lastModified: string; // ISO 8601
};

type PlayFeedbackSnapshot = {
  updatedAt: string;
  averageRating: number | null; // satu desimal saat tampil
  reviews: PlayReview[];        // maksimal N, terbaru dulu
};
```

### Options Considered

| Opsi | Kelebihan | Risiko |
|---|---|---|
| Semi-otomatis: user menyalin ulasan terpilih ke berkas konten | Tanpa kredensial dan penyimpanan; kontrol penuh | Tidak "sinkron"; tidak dipilih user |
| **Otomatis penuh: cron + snapshot (dipilih)** | Sinkron tanpa kerja manual | Butuh service account, penyimpanan, dan verifikasi API |
| Scraping halaman Play Store | Tanpa kredensial | Rapuh dan bertentangan dengan ketentuan; tidak dipakai |
| Menghitung rating dari ulasan yang tersimpan | Tanpa akses bucket | Tidak akurat: hanya subset ulasan, tidak mewakili semua rating |

### Consequences
- Pernyataan "tanpa database" diperjelas: tanpa database **pengunjung**; ada satu snapshot data publik.
- Prasyarat: project Google Cloud + service account yang diundang di Play Console (izin minimum untuk melihat info aplikasi; perlu diverifikasi), akses baca ke bucket laporan, nama paket Android, dan penyimpanan snapshot.
- Kesegaran: hingga sekitar 24 jam ditambah penyimpangan jadwal Hobby (hingga 59 menit). Cukup untuk testimonial dan rating, bukan data real-time.
- Seluruh akses Google dibungkus di satu modul (`src/lib/play-feedback/`: `fetchPlayReviews`, `readPlayRatingReport`, `mergeSnapshot`, `selectTestimonials`) sehingga perubahan API tidak menyebar.

### Kegagalan dan Perilaku

| Kegagalan | Perilaku |
|---|---|
| Kredensial atau bucket belum dikonfigurasi | Cron berhenti tanpa menulis; situs menyembunyikan rating dan testimonial; tidak ada error ke pengunjung |
| Play API gagal | Snapshot lama dipertahankan; kegagalan dicatat |
| Laporan rating belum ada untuk bulan berjalan | Pakai rating dari snapshot terakhir; bila belum ada, sembunyikan |
| Format CSV tak terduga | Tolak data baru, pertahankan snapshot lama, catat; jangan menebak kolom |
| Penyimpanan gagal | Pertahankan snapshot lama; tag tidak dibatalkan |

---

## 12. Performa dan Pemuatan Komponen Animasi

**Status:** Accepted (arah). Angka perlu diukur saat implementasi.

### Context
Landing page memakai komponen berat: splash Particle Text, background Gradient ASCII, tiga animasi teks (Tech, Fold, Split), marquee testimonial, dan komponen Animate UI. Keputusan user (2026-10-31): komponen **tidak dihapus**; performa dijaga dengan **meniadakan interaksi kursor** dan hanya memakai animasi entrance dan exit.

### Aturan Wajib
1. **Tanpa interaksi pointer.** Tidak ada listener `mousemove`/`pointermove` atau efek hover pada komponen React Bits; bagian kode atau props yang menyalakannya dibuang saat komponen disalin.
2. **Lazy dan terpisah.** Komponen berat dimuat sebagai chunk terpisah (`dynamic import`, `ssr: false` bila memakai canvas/WebGL), setelah konten kritis (navbar, teks hero). Pustaka grafis tidak boleh masuk bundel awal halaman lain (docs, changelog, legal).
3. **Konten dulu, hiasan kemudian.** H1, deskripsi, dan CTA ada di HTML awal. Animasi teks hanya memengaruhi `transform` dan `opacity` dan tidak menyembunyikan teks LCP lama. Teks akhir juga ada di pohon aksesibilitas.
4. **Properti animasi:** hanya `transform` dan `opacity`; tidak menganimasikan `width`, `height`, `top`, atau `left`. Pengecualian terbatas: `filter: blur` pada kartu Free vs Premium yang tidak di-hover (nilai kecil, hanya saat hover) dan `clip-path` milik Theme Toggler.
5. **Jeda saat tak terlihat.** Gradient ASCII dan marquee berhenti saat di luar viewport (IntersectionObserver) atau tab tidak aktif. Batas fps (usulan ≤ 30) bila komponen menyediakannya atau dapat dimodifikasi.
6. **Anggaran render.** `devicePixelRatio` canvas dibatasi (usulan ≤ 1,5) dan resolusi grid ASCII diturunkan di layar kecil. Komponen tetap tampil, bukan dihapus.
7. **Fallback bukan penghapusan.** Tanpa WebGL/canvas, saat `prefers-reduced-motion`, atau saat penghemat data: Gradient ASCII diganti latar statis dari token, splash dilewati, animasi teks dimatikan (teks langsung tampil). Pada kondisi normal semua komponen tampil di semua ukuran layar.
8. **Gambar dan font.** Logo berupa PNG mark per tema. Gambar lain lewat `next/image` dengan dimensi eksplisit (CLS). Font lewat `next/font`.
9. **Tanpa skrip pihak ketiga runtime.** Animate UI dan React Bits menjadi kode/paket build-time, bukan CDN runtime.
10. **Halaman lain tidak membayar biaya landing.** Splash, ASCII, dan animasi teks hanya dimuat di landing (dan Gradient ASCII di halaman "Coming Soon").

### Target (selaras dengan PRD section 8)

| Metrik | Landing | Docs / Changelog / Legal |
|---|---|---|
| LCP (p75, mobile) | ≤ 2,5 detik | ≤ 2,5 detik |
| INP | ≤ 200 ms | ≤ 200 ms |
| CLS | ≤ 0,1 | ≤ 0,1 |
| Lighthouse Performance (mobile) | ≥ 80 | ≥ 90 |
| Lighthouse Accessibility, SEO, Best Practices | ≥ 95 | ≥ 95 |
| JS awal (gzip) | Anggaran ditetapkan setelah baseline diukur | Idem, lebih ketat |

Angka 80 untuk landing adalah **usulan** karena Gradient ASCII dan Particle Text berat. Bila setelah diukur belum tercapai, langkah pertama adalah menurunkan resolusi dan fps, **bukan** menghapus komponen, kecuali user memutuskan lain.

### Pengukuran
- Lighthouse CI pada build produksi (profil mobile dan desktop) untuk `/id`, `/en`, satu halaman docs, dan changelog.
- Uji di perangkat nyata kelas bawah (Galaxy A07 sudah dipakai di proyek mobile).
- Anggaran ukuran bundel di CI; build gagal bila terlampaui.
- Tes bahwa bundel splash dan ASCII tidak ikut ke halaman docs.

### Pola Pemuatan Splash
1. HTML awal memuat overlay splash statis ringan (CSS saja): latar `background` dan wordmark "DoMark", tanpa JavaScript.
2. Chunk Particle Text dimuat lazy. Siap dalam batas waktu: animasi entrance, lalu exit, lalu overlay dilepas. Tidak siap: overlay dilepas tanpa animasi.
3. Pengaman CSS: overlay selalu hilang sendiri setelah batas maksimum (animasi CSS dengan `animation-fill-mode: forwards`) meski JavaScript gagal, sehingga halaman tidak pernah tertahan.
4. Konten di bawah overlay tidak disembunyikan dengan `display: none`, dan urutan fokus tidak diubah.

---

## 13. Komponen UI Pihak Ketiga dan Pola Klien

### 13.1 React Bits
- **Sumber:** berkas markdown di `web/docs/reactbits/`, disiapkan user agar Codex CLI dapat mengambil dan menerapkan komponen. Isi saat dokumen ini ditulis: `backgrounds/gradient-ascii.md` dan `text-animations/{fold-text,particle-text,split-text,tech-text}.md`; folder `animations`, `components`, dan `micro` masih kosong.
- Berkas ini **rujukan**: bukan route, bukan bagian build, tidak diimpor. Komponen yang diterapkan hidup di `src/components/` (mis. `src/components/react-bits/`), bukan di `docs/`.
- Pemakaian: Gradient ASCII (background hero dan halaman "Coming Soon"), Particle Text (splash), Tech Text (teks besar hero), Fold Text (teks semi-besar), Split Text (deskripsi).
- **Dependensi tiap komponen belum diketahui.** Halaman web React Bits tidak menampilkannya saat dibaca pada perencanaan. Verifikasi dari berkas `.md` sebelum memasang dan catat di implementation plan.
- Lisensi React Bits perlu diperiksa pada repo sumbernya untuk memastikan pemakaian di situs ini diizinkan.

### 13.2 Animate UI
- Dipakai: Select (dropdown bahasa, varian Base UI), Theme Toggler (section 6), Counting Number (rating), Accordion (FAQ, varian Base UI).
- Paket: `@animate-ui/react` dan `motion`; komponen varian Base UI bergantung pada pustaka Base UI. Versi dikunci dan diverifikasi kompatibel dengan versi Next dan React.
- **Counting Number:** prop `number`, `decimalPlaces={1}` untuk rating seperti 4.8. Transisi pegas bawaan lambat di ujung (dokumentasi menyebut sekitar 4,5 detik untuk angka besar), jadi atur transisi agar selesai cepat (usulan sekitar 1 detik atau kurang). Di bawah reduced motion angka langsung tampil. Dokumentasi tidak menjelaskan perilaku SSR; komponen diperlakukan client-only dengan lebar tetap (`tabular-nums`) untuk mencegah CLS.

### 13.3 Navbar Auto-hide
- Client component dengan satu listener `scroll` pasif yang dibatasi `requestAnimationFrame`; menyimpan `lastY`, membandingkan arah, menyetel `data-hidden`; animasi `transform: translateY(-100%)`.
- Logika keputusan dipisah sebagai fungsi murni `nextNavbarState({ y, lastY, isPinned, isOpen, hasFocusWithin })` agar bisa dites unit.
- Tidak bersembunyi saat dropdown/drawer terbuka atau fokus di dalam navbar; selalu tampil di dekat puncak halaman.
- Anchor memakai `scroll-margin-top` setara tinggi navbar. Sub-bar dan sidebar sticky di halaman docs mengikuti posisi navbar lewat variabel CSS `--navbar-offset`.

### 13.4 Marquee Testimonial
- CSS keyframes `translateX`, dua baris, arah berlawanan (atas ke kanan, bawah ke kiri). Konten digandakan dengan `aria-hidden` untuk loop mulus.
- `animation-play-state: paused` saat hover, fokus, atau tombol Pause; `animation: none` saat reduced motion.

### 13.5 Kartu Free vs Premium
- CSS saja: aturan seperti `.pricing:has(.card:hover) .card:not(:hover) { transform: scale(...); filter: blur(...); }` dan padanan `:focus-within`, dibungkus `@media (hover: hover) and (prefers-reduced-motion: no-preference)`. Tanpa JavaScript dan tanpa state React.
- Browser tanpa dukungan `:has()` mengabaikan efek (kartu tetap normal).

---

## 14. Celah Terbuka untuk Implementation Plan

- Hasil spike mesin docs (section 5.2)
- Versi Next.js, React, dan Tailwind yang dikunci; API cache dan nama berkas pencegat request mengikuti versi itu
- Mesin pencarian docs per bahasa
- Pembuatan gambar Open Graph (statis atau dinamis)
- Aturan CSP final
- Perintah Ignored Build Step yang terverifikasi di Vercel
- Paket Vercel (PRD section 9)
- Apakah perlu tes yang membandingkan `product.ts` dengan nilai di `SPEC.md` mobile (otomatis) atau cukup daftar periksa di `CONTEXT.md`
- Skrip CI (GitHub Actions) untuk `validate-content`, tes, dan Lighthouse
- Hasil verifikasi API Play: sumber rating rata-rata, kolom dan encoding laporan, izin minimum service account, ketentuan menampilkan ulasan (section 11)
- Pilihan penyimpanan snapshot (Vercel Blob atau Redis) dan batas retensi N
- Dependensi dan lisensi tiap komponen React Bits (dari berkas di `web/docs/reactbits/`)
- Baseline anggaran JS dan hasil Lighthouse pada landing (section 12)
- Kecocokan Animate UI Select dan Accordion (Base UI) dengan versi React yang dikunci
- Konfirmasi interpretasi "tanpa interaksi kursor" untuk animasi ambient (`SPEC.md` section 14)

---

## 15. Referensi Silang

- `PRD.md`: masalah, tujuan, metrik, risiko
- `SPEC.md`: halaman, kontrak URL, struktur docs, changelog, error handling
- `DESIGN.md`: token, layout responsif, komponen, Theme Toggler
- `CONTEXT.md`: status dan jebakan untuk sesi AI baru
