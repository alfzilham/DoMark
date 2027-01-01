/** Strings for the account, pricing, PayPal return and theme pages. */
import type { Locale } from './index';

const id = {
  theme: { label: 'Tema', light: 'Terang', dark: 'Gelap', system: 'Ikuti sistem' },
  footer: { pricing: 'Harga', refund: 'Pengembalian dana', deletion: 'Hapus akun' },
  pricing: {
    title: 'Harga', description: 'Paket DoMark: Gratis, Plus, dan Pro.',
    intro: 'Konversi selalu berjalan di perangkat Anda. Paket hanya mengubah jumlah file per hari dan ukuran file.',
    month: 'per bulan', free: 'Gratis', perDay: 'file per hari', unlimited: 'File tanpa batas harian', maxSize: 'Maksimal {mb} MB per file',
    guest: 'Tanpa akun: 1 konversi, lalu perlu masuk.', soon: 'Paket berbayar belum dijual.',
    how: 'Berlangganan dan membatalkan dilakukan di aplikasi. Pembayaran diproses PayPal dalam USD, bulanan, tanpa masa coba.',
  },
  deletion: {
    title: 'Hapus akun', description: 'Cara menghapus akun DoMark dan datanya.',
    inApp: 'Di aplikasi: Pengaturan, Akun, Hapus akun.',
    web: 'Atau hapus di sini dengan email dan kata sandi akun.',
    google: 'Daftar lewat Google atau lupa kata sandi? Hapus dengan kode yang kami kirim ke email akun.',
    sendCode: 'Kirim kode', code: 'Kode 6 angka', codeSent: 'Kalau email itu punya akun, kode sudah dikirim.', wrongCode: 'Kode salah atau kedaluwarsa.',
    what: 'Yang dihapus: akun, sesi, angka aktivitas tersinkron, dan catatan langganan di DoMark. Langganan aktif dibatalkan lebih dulu. File dan riwayat di ponsel tidak tersentuh. Catatan pembayaran tetap disimpan PayPal sesuai kebijakannya.',
    email: 'Email', password: 'Kata sandi', submit: 'Hapus akun saya', ask: 'Hapus akun secara permanen?', yes: 'Ya, hapus', no: 'Batal',
    done: 'Akun dan datanya sudah dihapus.', working: 'Sedang menghapus...', wrong: 'Email atau kata sandi salah.', failed: 'Belum bisa dihapus. Coba lagi nanti atau kirim email ke kami.',
    noscript: 'Formulir ini membutuhkan JavaScript. Anda juga bisa menghapus akun dari aplikasi atau lewat email.', help: 'Tidak bisa masuk? Kirim email ke',
  },
  paypal: {
    successTitle: 'Kembali ke DoMark', successText: 'PayPal sudah menerima persetujuan Anda. Buka aplikasi; paket aktif setelah server menerima konfirmasi dari PayPal.',
    cancelTitle: 'Pembayaran dibatalkan', cancelText: 'Anda tidak ditagih.', open: 'Buka DoMark', description: 'Halaman kembali dari PayPal.',
  },
};

const en: typeof id = {
  theme: { label: 'Theme', light: 'Light', dark: 'Dark', system: 'Follow system' },
  footer: { pricing: 'Pricing', refund: 'Refunds', deletion: 'Delete account' },
  pricing: {
    title: 'Pricing', description: 'DoMark plans: Free, Plus and Pro.',
    intro: 'Conversion always runs on your device. A plan only changes how many files per day and how large a file can be.',
    month: 'per month', free: 'Free', perDay: 'files per day', unlimited: 'No daily file limit', maxSize: 'Up to {mb} MB per file',
    guest: 'Without an account: 1 conversion, then sign in.', soon: 'Paid plans are not on sale yet.',
    how: 'You subscribe and cancel in the app. PayPal processes payments in USD, monthly, with no trial.',
  },
  deletion: {
    title: 'Delete account', description: 'How to delete a DoMark account and its data.',
    inApp: 'In the app: Settings, Account, Delete account.',
    web: 'Or delete it here with the account email and password.',
    google: 'Signed up with Google, or forgot your password? Delete it with a code we email to the account.',
    sendCode: 'Send code', code: '6-digit code', codeSent: 'If that email has an account, a code is on its way.', wrongCode: 'Wrong or expired code.',
    what: 'What is removed: the account, its sessions, synced activity numbers and the subscription records in DoMark. An active subscription is cancelled first. Files and history on your phone are not touched. PayPal keeps its own payment records under its policy.',
    email: 'Email', password: 'Password', submit: 'Delete my account', ask: 'Delete the account permanently?', yes: 'Yes, delete', no: 'Cancel',
    done: 'The account and its data have been deleted.', working: 'Deleting...', wrong: 'Wrong email or password.', failed: 'It could not be deleted. Try again later or email us.',
    noscript: 'This form needs JavaScript. You can also delete the account in the app or by email.', help: 'Cannot sign in? Email',
  },
  paypal: {
    successTitle: 'Back to DoMark', successText: 'PayPal has your approval. Open the app; the plan starts once our server receives PayPal\'s confirmation.',
    cancelTitle: 'Payment canceled', cancelText: 'You were not charged.', open: 'Open DoMark', description: 'Return page from PayPal.',
  },
};

export const account = (lang: Locale) => (lang === 'en' ? en : id);
