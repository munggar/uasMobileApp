import 'package:material_ui/material_ui.dart';

import '../../core/config/touchline_theme.dart';
import '../../features/arena/arena_models.dart';
import '../../features/arena/arena_repository.dart';
import '../../shared/widgets/app_toast.dart';
import '../../shared/widgets/team_logo.dart';
import 'account_controller.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.account,
    required this.mode,
    required this.onTheme,
    required this.onClearCache,
    required this.onAccount,
    required this.onOpenArena,
  });

  final AccountController account;
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onTheme;
  final Future<void> Function() onClearCache;
  final VoidCallback onAccount;
  final VoidCallback onOpenArena;

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final ArenaRepository _arena = ArenaRepository();

  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    final uid = widget.account.uid;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
      children: [
        const _SectionTitle(eyebrow: 'RUANG PRIBADI', title: 'Profil'),
        const SizedBox(height: 12),
        Card(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: widget.onAccount,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 30,
                    backgroundColor: tokens.surfaceRaised,
                    foregroundColor: tokens.accentSecondary,
                    child: const Icon(Icons.person_rounded, size: 32),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: AnimatedBuilder(
                      animation: widget.account,
                      builder: (context, _) => Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.account.email ??
                                (widget.account.isGuest
                                    ? 'Penggemar TOUCHLINE'
                                    : 'Akun TOUCHLINE'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.account.isGuest
                                ? 'Mode tamu · favorit tersimpan di perangkat'
                                : 'Akun terhubung',
                            style: TextStyle(color: tokens.contentSecondary),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        if (uid != null)
          StreamBuilder<ArenaProfile?>(
            stream: _arena.profile(uid),
            builder: (context, snapshot) {
              final profile = snapshot.data;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.emoji_events_outlined,
                            color: tokens.accent,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'TOUCHLINE ARENA',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                          ),
                          TextButton(
                            onPressed: widget.onOpenArena,
                            child: const Text('Buka Arena'),
                          ),
                        ],
                      ),
                      if (profile == null)
                        Text(
                          snapshot.hasError
                              ? 'Progress dan etalase Arena akan tampil setelah layanan Arena tersedia.'
                              : 'XP, tier, check-in, dan koleksi akan muncul di sini.',
                          style: TextStyle(color: tokens.contentSecondary),
                        )
                      else ...[
                        Text(
                          'Tier ${profile.tier} · ${profile.checkInStreak} hari beruntun',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Level ${profile.level} · ${profile.xp} XP · ${profile.points} poin',
                          style: TextStyle(color: tokens.contentSecondary),
                        ),
                        const SizedBox(height: 12),
                        _ProfileShowcase(
                          profile: profile,
                          arena: _arena,
                          uid: uid,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          )
        else
          Card(
            child: ListTile(
              leading: const Icon(Icons.emoji_events_outlined),
              title: const Text('Progress TOUCHLINE Arena'),
              subtitle: const Text(
                'Masuk atau lanjut sebagai tamu untuk membuka profil Arena.',
              ),
              onTap: widget.onAccount,
            ),
          ),
        const SizedBox(height: 22),
        const _SectionTitle(eyebrow: 'PREFERENSI', title: 'Pengaturan'),
        const SizedBox(height: 10),
        Text(
          'Tema',
          style: TextStyle(
            color: tokens.accentSecondary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) => SegmentedButton<ThemeMode>(
            direction: constraints.maxWidth < 380
                ? Axis.vertical
                : Axis.horizontal,
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                icon: Icon(Icons.brightness_auto),
                label: Text('Sistem'),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode),
                label: Text('Terang'),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: Icon(Icons.dark_mode),
                label: Text('Gelap'),
              ),
            ],
            selected: {widget.mode},
            onSelectionChanged: (value) => widget.onTheme(value.first),
          ),
        ),
        const SizedBox(height: 20),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.storage_outlined),
          title: const Text('Cache lokal'),
          subtitle: const Text(
            'Fixtures 15 menit · klasemen 45 menit · klub 24 jam',
          ),
          onTap: () async {
            try {
              await widget.onClearCache();
              if (context.mounted) {
                showAppToast(
                  context,
                  'Cache lokal dibersihkan.',
                  kind: AppToastKind.success,
                );
              }
            } catch (_) {
              if (context.mounted) {
                showAppToast(
                  context,
                  'Cache lokal gagal dibersihkan. Coba lagi.',
                  kind: AppToastKind.error,
                );
              }
            }
          },
        ),
        const Divider(height: 22),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.public_outlined),
          title: Text('Sumber data'),
          subtitle: Text('Data provided by football-data.org.'),
        ),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('TOUCHLINE'),
          subtitle: Text('Versi 1.0.0 · Sepak bola, lebih bermakna.'),
        ),
      ],
    );
  }
}

class _ProfileShowcase extends StatelessWidget {
  const _ProfileShowcase({
    required this.profile,
    required this.arena,
    required this.uid,
  });
  final ArenaProfile profile;
  final ArenaRepository arena;
  final String uid;

  @override
  Widget build(BuildContext context) {
    final ids = profile.showcaseItemIds.toSet();
    if (ids.isEmpty) {
      return Text(
        'Etalase masih kosong. Pilih kartu di Arena setelah mengoleksi item.',
        style: TextStyle(color: TouchlineTheme.of(context).contentSecondary),
      );
    }
    return StreamBuilder<List<ArenaReward>>(
      stream: arena.inventory(uid),
      builder: (context, snapshot) {
        final items = (snapshot.data ?? const <ArenaReward>[])
            .where((item) => ids.contains(item.id))
            .toList();
        if (items.isEmpty) return const SizedBox.shrink();
        return SizedBox(
          height: 124,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final item = items[index];
              return Container(
                width: 124,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: TouchlineTheme.of(context).surfaceRaised,
                  border: Border.all(color: TouchlineTheme.of(context).border),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TeamLogo(
                      teamName: item.team ?? item.name,
                      crestUrl: item.crest,
                      size: 34,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.eyebrow, required this.title});
  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        eyebrow,
        style: TextStyle(
          color: TouchlineTheme.of(context).accentSecondary,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
      Text(title, style: Theme.of(context).textTheme.headlineSmall),
    ],
  );
}
