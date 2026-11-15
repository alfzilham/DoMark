# services

Akses ke dunia luar dan infrastruktur: platform channel Dart <-> Kotlin <->
Chaquopy (platform/), checkpoint_service, quota_guard, dan database_provider.

Aturan: services hanya mengimpor models. Tidak pernah mengimpor controllers
atau views. Lihat docs/ARCHITECTURE.md section 6.