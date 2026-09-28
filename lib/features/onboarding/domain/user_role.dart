// SPEC.md section 9 - role yang bisa dipilih saat onboarding.
//
// Empat role sesuai dokumen. Urutan enum ini = urutan tampil di dropdown,
// jadi jangan diacak ulang tanpa sengaja.

enum UserRole {
  mahasiswa('Mahasiswa', 'kuliah, tugas, makalah'),
  dosen('Dosen/Pengajar', 'materi, soal, riset'),
  profesional('Profesional/Pekerja', 'dokumen kerja, laporan'),
  lainnya('Lainnya', 'tulis sendiri role kamu');

  const UserRole(this.label, this.hint);

  /// Teks yang tampil di dropdown.
  final String label;

  /// Penjelasan singkat di bawah dropdown, supaya user paham konsekuensi
  /// memilih role ini.
  final String hint;

  /// Nama enum disimpan sebagai teks di database, bukan index, supaya
  /// urutan enum berubah tidak diam-diam mengubah data lama.
  String get storageKey => name;

  static UserRole fromStorageKey(String? key) {
    return UserRole.values.firstWhere(
      (r) => r.name == key,
      // Data rusak / versi lama tidak boleh membuat app crash; fallback ke
      // "lainnya" yang paling grieving karena field manual selalu bisa diisi.
      orElse: () => UserRole.lainnya,
    );
  }
}
