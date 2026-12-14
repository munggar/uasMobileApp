# Keamanan

Jangan commit API token. Gunakan `--dart-define` hanya untuk build lokal; nilai tetap dapat diekstrak dari binary mobile. Production harus memakai backend proxy dengan secret server-side, rate limit per pengguna, dan allowlist endpoint. Service menggunakan HTTPS, tidak mencatat token, dan tidak menyimpan payload di disk.
