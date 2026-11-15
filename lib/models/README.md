# models

Data murni dan aturan tanpa efek samping: database Drift + SQLCipher
(database/, termasuk encryption_key.dart yang dibuka langsung oleh
app_database.dart), validator hasil konversi (validators/), dan entitas
onboarding (onboarding/).

Aturan: models tidak mengimpor layer lain. Lihat docs/ARCHITECTURE.md section 6.