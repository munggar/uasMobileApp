# TOUCHLINE Stage 3 animation report

- **Page changes:** AnimatedSwitcher fade 220 ms; zero duration when `MediaQuery.disableAnimations` aktif.
- **Match rows:** entrance opacity/translation singkat, delay berurutan pada Match Center, dan InkWell press-scale yang dapat dibatalkan saat gesture berakhir.
- **Scores:** AnimatedSwitcher hanya berjalan ketika nilai dari model berubah; tidak ada polling atau skor sintetis.
- **Favorites:** AnimatedSwitcher/scale pada ikon, dengan state dari FavoriteStore.
- **Date selector:** AnimatedContainer untuk active-date marker; zero duration pada Reduce Motion.
- **Loading/empty:** placeholder bar menggunakan entrance fade singkat; empty state muncul tanpa gerakan wajib.
- **Navigation/detail:** Material NavigationBar dan route transition; Hero melanjutkan featured match ke detail.
- **Theme:** MaterialApp theme interpolation 240 ms.

Widget test memverifikasi semantic tap target, aktivasi press, serta entrance langsung pada Reduce Motion. Durasi frame/60 FPS belum diukur karena emulator tidak tersedia; semua motion finite dan tidak memakai ticker terus-menerus.
