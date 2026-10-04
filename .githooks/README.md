# Gatewa commit

`pre-commit` di folder ini dijalankan otomatis oleh git. Foldernya
dipilih lewat `core.hooksPath`, bukan `.git/hooks`, karena `.git/hooks`
tidak ikut ter-clone - everybody akan punya gatewa yang berbeda, dan
itulah yang membuat audit ini tidak pernah menangkap apa pun sebelumnya.

## Aktivasi (sekali, setelah clone)

```sh
git config core.hooksPath .githooks
```

## Yang dijalankan

| Langkah | Berkas | Menolak commit kalau |
|---|---|---|
| Audit seluruh repo | `tools/check_text_encoding.py` | ada karakter non-Latin |
| Self-test audit | `tools/tests/test_text_encoding_audit.py` | audit tidak bisa lagi gagal |

Langkah kedua bukan formalitas. Audit yang tidak menemukan apa pun dan
audit yang tidak pernah dijalankan menghasilkan keadaan yang sama, dan
perbedaannya tidak kelihatan dari luar. Self-test itulah yang membuat
keduanya bisa dibedakan.

## Kontrol sabotase: manual, bukan di hook

```sh
python tools/tests/test_text_encoding_audit_sabotage.py
```

Kontrol ini mengubah berkas di dalam repo untuk melihat apakah audit
menangkapnya. Menjalankannya di tengah commit berisiko meninggalkan
berkas dalam keadaan rusak, jadi ia sengaja tidak masuk ke hook.
Jalankan sendiri setiap kali mengubah `check_text_encoding.py`,
allowlist-nya, atau cakupannya.

## Kalau commit tertolak

Ubah `tools/check_text_encoding.py`, jangan mematikan hook. Allowlist
memang bisa salah, dan memperbaiki allowlist adalah cara yang benar.
Melewati gatewa dengan `--no-verify` hanya menghasilkan temuan yang
sama minggu depan dengan nama berkas yang lebih sulit ditebak.
