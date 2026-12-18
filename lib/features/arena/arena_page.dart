import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/config/competitions.dart';
import '../../core/config/touchline_theme.dart';
import '../../core/time/touchline_time.dart';
import '../../data/models/competition_matches.dart';
import '../../data/models/football.dart';
import '../../data/services/football_api.dart';
import '../../features/account/account_controller.dart';
import '../../features/favorites/favorite_store.dart';
import '../../shared/widgets/loading_skeleton.dart';
import '../../shared/widgets/app_toast.dart';
import '../../shared/widgets/team_logo.dart';
import 'arena_models.dart';
import 'arena_practice_store.dart';
import 'arena_repository.dart';

class ArenaPage extends StatefulWidget {
  const ArenaPage({
    super.key,
    required this.api,
    required this.account,
    required this.favorites,
    required this.onAccount,
    required this.onOpenFavorites,
  });

  final FootballApi api;
  final AccountController account;
  final FavoriteStore favorites;
  final VoidCallback onAccount;
  final VoidCallback onOpenFavorites;

  @override
  State<ArenaPage> createState() => _ArenaPageState();
}

class _ArenaPageState extends State<ArenaPage> {
  late final ArenaRepository _repository = ArenaRepository();
  Future<ArenaProfile>? _profileRequest;
  String? _observedUid;

  @override
  void initState() {
    super.initState();
    _observedUid = widget.account.uid;
    widget.account.addListener(_accountChanged);
    _prepareProfile();
  }

  void _accountChanged() {
    if (_observedUid == widget.account.uid) return;
    _observedUid = widget.account.uid;
    _prepareProfile();
  }

  void _prepareProfile() {
    final uid = widget.account.uid;
    setState(() {
      _profileRequest = widget.account.isConfigured && uid != null
          ? _repository.ensureProfile()
          : null;
    });
  }

  @override
  void dispose() {
    widget.account.removeListener(_accountChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('TOUCHLINE ARENA')),
    body: AnimatedBuilder(
      animation: widget.account,
      builder: (context, _) {
        final uid = widget.account.uid;
        if (!widget.account.isConfigured || uid == null) {
          return _ArenaAccountGate(
            configured: widget.account.isConfigured,
            onAccount: widget.onAccount,
          );
        }
        final request = _profileRequest ??= _repository.ensureProfile();
        return FutureBuilder<ArenaProfile>(
          future: request,
          builder: (context, state) {
            if (state.hasError) {
              return _ArenaContent(
                uid: uid,
                api: widget.api,
                favorites: widget.favorites,
                repository: _repository,
                backendMessage: _messageOf(state.error),
                onOpenFavorites: widget.onOpenFavorites,
                onRetryBackend: () => setState(
                  () => _profileRequest = _repository.ensureProfile(),
                ),
              );
            }
            if (!state.hasData) {
              return const FootballSkeleton(type: FootballSkeletonType.detail);
            }
            return _ArenaContent(
              uid: uid,
              api: widget.api,
              favorites: widget.favorites,
              repository: _repository,
              onOpenFavorites: widget.onOpenFavorites,
            );
          },
        );
      },
    ),
  );
}

class _ArenaContent extends StatelessWidget {
  const _ArenaContent({
    required this.uid,
    required this.api,
    required this.favorites,
    required this.repository,
    required this.onOpenFavorites,
    this.backendMessage,
    this.onRetryBackend,
  });
  final String uid;
  final FootballApi api;
  final FavoriteStore favorites;
  final ArenaRepository repository;
  final VoidCallback onOpenFavorites;
  final String? backendMessage;
  final VoidCallback? onRetryBackend;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 5,
    child: StreamBuilder<ArenaProfile?>(
      stream: repository.profile(uid),
      builder: (context, snapshot) {
        final profile = snapshot.data;
        final resolvedBackendMessage =
            backendMessage ??
            (snapshot.hasError ? _messageOf(snapshot.error) : null);
        final backendAvailable = resolvedBackendMessage == null;
        return Column(
          children: [
            if (profile != null)
              _ArenaProfileStrip(
                profile: profile,
                repository: repository,
                uid: uid,
              ),
            if (resolvedBackendMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.tertiary
                          .withValues(alpha: .22),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.cloud_off_outlined,
                        color: Theme.of(context).colorScheme.tertiary,
                        size: 19,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          '$resolvedBackendMessage Mode latihan tanpa poin tetap tersedia bila data API tersedia. Check-in, poin, toko, dan penyimpanan cloud memerlukan backend Arena aktif.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      TextButton(
                        onPressed: onRetryBackend,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
            const TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                Tab(text: 'Permainan'),
                Tab(text: 'Toko'),
                Tab(text: 'Etalase'),
                Tab(text: 'Papan skor'),
                Tab(text: 'Riwayat'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _GamesTab(
                    uid: uid,
                    api: api,
                    favorites: favorites,
                    repository: repository,
                    backendAvailable: backendAvailable,
                    onOpenFavorites: onOpenFavorites,
                  ),
                  _RewardStoreTab(uid: uid, api: api, repository: repository),
                  _ShowcaseTab(uid: uid, repository: repository),
                  _LeaderboardTab(repository: repository),
                  _HistoryTab(uid: uid, repository: repository),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );
}

class _ArenaProfileStrip extends StatelessWidget {
  const _ArenaProfileStrip({
    required this.profile,
    required this.repository,
    required this.uid,
  });
  final ArenaProfile profile;
  final ArenaRepository repository;
  final String uid;

  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _frameColor(profile.equippedFrameId),
                        width: 3,
                      ),
                      color: tokens.surfaceRaised,
                    ),
                    child: Icon(
                      Icons.person_outline_rounded,
                      color: tokens.accent,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile.nickname,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        Text(
                          'Tier ${profile.tier} · ${profile.checkInStreak} hari beruntun · Level ${profile.level} · ${profile.xp} XP',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: _levelProgress(profile),
                            minHeight: 5,
                            backgroundColor: tokens.border,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    children: [
                      Icon(
                        Icons.stars_rounded,
                        color: tokens.warning,
                        size: 22,
                      ),
                      Text(
                        '${profile.points}',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      Text(
                        'poin',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed:
                      profile.lastCheckInDate ==
                          TouchlineTime.datePart(TouchlineTime.todayInJakarta())
                      ? null
                      : () async {
                          try {
                            final result = await repository.checkIn();
                            if (!context.mounted) return;
                            final message = result['duplicate'] == true
                                ? 'Check-in hari ini sudah tercatat.'
                                : 'Check-in berhasil · ${result['streak']} hari beruntun · +${result['points']} poin dan +${result['xp']} XP${result['bonus'] == true ? ' termasuk bonus 7 hari' : ''}.';
                            _showNotice(context, message);
                          } catch (error) {
                            if (context.mounted) {
                              _showNotice(
                                context,
                                _messageOf(error),
                                error: true,
                              );
                            }
                          }
                        },
                  icon: const Icon(Icons.event_available_outlined),
                  label: Text(
                    profile.lastCheckInDate ==
                            TouchlineTime.datePart(
                              TouchlineTime.todayInJakarta(),
                            )
                        ? 'Check-in hari ini selesai'
                        : 'Check-in hari ini · +10 poin',
                  ),
                ),
              ),
              if (profile.achievements.isNotEmpty) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: profile.achievements.map((achievement) {
                      final label = switch (achievement) {
                        'first_game' => 'Pemain pertama',
                        'ten_games' => '10 permainan',
                        'exact_prediction' => 'Prediksi akurat',
                        _ => achievement.replaceAll('_', ' '),
                      };
                      return Chip(
                        avatar: const Icon(
                          Icons.emoji_events_outlined,
                          size: 16,
                        ),
                        label: Text(label),
                        visualDensity: VisualDensity.compact,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

Color _frameColor(String? frameId) => switch (frameId) {
  'frame:midnight' => const Color(0xFF79A8FF),
  'frame:champion' => const Color(0xFFE4B94F),
  'frame:touchline' => const Color(0xFF48CFA0),
  _ => Colors.transparent,
};

double _levelProgress(ArenaProfile profile) {
  final previous = profile.level <= 1
      ? 0
      : (profile.level - 1) * (profile.level - 1) * 100;
  final span = profile.nextLevelXp - previous;
  if (span <= 0) return 0;
  return ((profile.xp - previous) / span).clamp(0.0, 1.0);
}

class _GamesTab extends StatefulWidget {
  const _GamesTab({
    required this.uid,
    required this.api,
    required this.favorites,
    required this.repository,
    required this.backendAvailable,
    required this.onOpenFavorites,
  });
  final String uid;
  final FootballApi api;
  final FavoriteStore favorites;
  final ArenaRepository repository;
  final bool backendAvailable;
  final VoidCallback onOpenFavorites;
  @override
  State<_GamesTab> createState() => _GamesTabState();
}

class _GamesTabState extends State<_GamesTab> {
  late Future<List<CompetitionMatches>> _fixtures;
  Match? _selectedMatch;
  int _homeGoals = 1, _awayGoals = 1;
  bool _saving = false;
  String? _questionId;
  String? _questionText;
  String? _quizError;
  String _quizCategory = '';
  List<String> _quizOptions = const [];
  int? _quizChoice;
  Map<String, dynamic>? _quizResult;
  bool _quizBusy = false;
  final ArenaPracticeStore _practiceStore = ArenaPracticeStore();
  List<Map<String, dynamic>> _practicePredictions = const [];
  String? _localQuizCorrectOption;
  bool _localPracticeQuiz = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPracticePredictions());
    final start = TouchlineTime.todayInJakarta();
    _fixtures = widget.api.hasApiKey
        ? widget.api.matchesForCompetitions(
            competitions.map((item) => item.code),
            date: start,
          )
        : Future.error(widget.api.missingApiKeyFailure);
  }

  Future<void> _loadPracticePredictions() async {
    final saved = await _practiceStore.predictions();
    if (mounted) setState(() => _practicePredictions = saved);
  }

  List<Match> get _upcoming =>
      _fixturesValue
          .expand((group) => group.matches)
          .where(
            (match) =>
                (match.status == 'SCHEDULED' || match.status == 'TIMED') &&
                TouchlineTime.isCalendarDate(
                  match.utcDate,
                  TouchlineTime.todayInJakarta(),
                ) &&
                match.utcDate.isAfter(DateTime.now().toUtc()),
          )
          .toList()
        ..sort((a, b) => a.utcDate.compareTo(b.utcDate));

  List<CompetitionMatches> _fixturesValue = const [];

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      _sectionIntro(context, 'PREDIKSI SKOR', 'Tebak skor sebelum kick-off'),
      FutureBuilder<List<CompetitionMatches>>(
        future: _fixtures,
        builder: (context, state) {
          if (state.hasError) {
            return _ArenaMessage(
              icon: Icons.sports_soccer,
              message: _messageOf(state.error),
              action: 'Muat ulang',
              onAction: _reloadFixtures,
            );
          }
          if (!state.hasData) {
            return const FootballSkeleton(
              type: FootballSkeletonType.matches,
              lines: 3,
            );
          }
          _fixturesValue = state.data!;
          final fixtures = _upcoming;
          if (fixtures.isEmpty) {
            return const _ArenaMessage(
              icon: Icons.event_busy_outlined,
              message: 'Tidak ada laga yang belum dimulai hari ini (00.00–23.59 WIB). Prediksi untuk laga yang sudah kick-off otomatis ditutup.',
            );
          }
          _selectedMatch ??= fixtures.first;
          if (!fixtures.any((match) => match.id == _selectedMatch!.id)) {
            _selectedMatch = fixtures.first;
          }
          final selected = _selectedMatch!;
          final kickoff = selected.utcDate.toLocal();
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<int>(
                    initialValue: selected.id,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Pertandingan',
                    ),
                    items: fixtures
                        .map(
                          (match) => DropdownMenuItem(
                            value: match.id,
                            child: Text(
                              '${match.home} vs ${match.away}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (id) => setState(
                      () => _selectedMatch = fixtures.firstWhere(
                        (match) => match.id == id,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _ScorePicker(
                          label: selected.home,
                          value: _homeGoals,
                          onChanged: (value) =>
                              setState(() => _homeGoals = value),
                        ),
                      ),
                      Text('—', style: Theme.of(context).textTheme.titleLarge),
                      Expanded(
                        child: _ScorePicker(
                          label: selected.away,
                          value: _awayGoals,
                          onChanged: (value) =>
                              setState(() => _awayGoals = value),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    '${kickoff.day.toString().padLeft(2, '0')}.${kickoff.month.toString().padLeft(2, '0')}.${kickoff.year} · ${kickoff.hour.toString().padLeft(2, '0')}:${kickoff.minute.toString().padLeft(2, '0')} ${kickoff.timeZoneName}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _saving
                        ? null
                        : () => _placePrediction(selected),
                    icon: _saving
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.lock_clock_outlined),
                    label: Text(
                      widget.backendAvailable
                          ? 'Kunci prediksi'
                          : 'Simpan latihan di perangkat',
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.backendAvailable
                        ? 'Tepat: 100 poin · hasil menang/imbang/kalah: 30 poin · hasil lain: 0 poin. Hasil divalidasi server.'
                        : 'Mode latihan lokal: prediksi disimpan di perangkat tanpa poin atau XP sampai backend Arena aktif.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          );
        },
      ),
      const SizedBox(height: 24),
      _sectionIntro(context, 'KUIS SEPAK BOLA', 'Kuis dari data sepak bola'),
      _quizCard(context),
      const SizedBox(height: 24),
      _sectionIntro(
        context,
        'PREDIKSI TERSIMPAN',
        'Periksa hasil saat laga berakhir',
      ),
      if (!widget.backendAvailable) ...[
        _localPredictionHistory(context),
      ] else
        StreamBuilder<List<ArenaPrediction>>(
          stream: widget.repository.predictions(widget.uid),
          builder: (context, state) {
            if (state.hasError) {
              return _ArenaMessage(
                icon: Icons.cloud_off_outlined,
                message: _messageOf(state.error),
              );
            }
            if (!state.hasData) return const LinearProgressIndicator();
            final predictions = state.data!;
            if (predictions.isEmpty) {
              return const _ArenaMessage(
                icon: Icons.sports_soccer_outlined,
                message: 'Prediksi tersimpan akan muncul di sini.',
              );
            }
            return Column(
              children: predictions
                  .take(5)
                  .map(
                    (prediction) => _PredictionTile(
                      prediction: prediction,
                      onSettle:
                          prediction.status == 'PENDING' &&
                              (prediction.kickoff?.isBefore(DateTime.now()) ??
                                  false)
                          ? () => _settlePrediction(prediction)
                          : null,
                    ),
                  )
                  .toList(),
            );
          },
        ),
    ],
  );

  Widget _localPredictionHistory(BuildContext context) {
    if (_practicePredictions.isEmpty) {
      return const _ArenaMessage(
        icon: Icons.sports_soccer_outlined,
        message: 'Latihan tersimpan di perangkat akan muncul di sini. Mode ini tidak memberi poin atau XP.',
      );
    }
    return Column(
      children: _practicePredictions.take(5).map((prediction) {
        final home = prediction['home'] as String? ?? 'Tuan rumah';
        final away = prediction['away'] as String? ?? 'Tim tamu';
        final date = DateTime.tryParse(prediction['kickoff'] as String? ?? '');
        return Card(
          child: ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(
              '$home ${prediction['homeGoals']}–${prediction['awayGoals']} $away',
            ),
            subtitle: Text(
              date == null
                  ? 'Latihan lokal'
                  : 'Latihan lokal · ${date.toLocal()}',
            ),
            trailing: const Text('TANPA POIN'),
          ),
        );
      }).toList(),
    );
  }

  Widget _quizCard(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_quizError != null) ...[
            _ArenaMessage(
              icon: Icons.cloud_off_outlined,
              message: _quizError!,
              action: 'Coba lagi',
              onAction: _quizBusy ? null : _startFavoriteQuiz,
            ),
            const SizedBox(height: 10),
          ],
          AnimatedBuilder(
            animation: widget.favorites,
            builder: (context, _) {
              final teams = widget.favorites.teams;
              if (!widget.favorites.ready) {
                return const LinearProgressIndicator();
              }
              if (teams.isEmpty) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Pilih minimal satu klub favorit untuk membuka kuis klub. Pertanyaan akan dibuat dari hasil pertandingan klub yang tersedia di API.',
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: widget.onOpenFavorites,
                      icon: const Icon(Icons.favorite_outline),
                      label: const Text('Pilih klub favorit'),
                    ),
                  ],
                );
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<int>(
                    key: ValueKey(_selectedQuizTeamId ?? teams.first.id),
                    initialValue:
                        teams.any((team) => team.id == _selectedQuizTeamId)
                        ? _selectedQuizTeamId
                        : teams.first.id,
                    decoration: const InputDecoration(
                      labelText: 'Klub favorit',
                    ),
                    items: teams
                        .map(
                          (team) => DropdownMenuItem(
                            value: team.id,
                            child: Text(team.name),
                          ),
                        )
                        .toList(),
                    onChanged: (id) => setState(() {
                      _selectedQuizTeamId = id;
                      _questionId = null;
                      _questionText = null;
                      _quizResult = null;
                      _quizError = null;
                    }),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _quizBusy ? null : _startFavoriteQuiz,
                        icon: const Icon(Icons.shield_outlined),
                        label: const Text('Kuis klub'),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          if (_questionText != null) ...[
            const Divider(height: 24),
            Text(
              _quizCategory.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: TouchlineTheme.of(context).accentSecondary),
            ),
            const SizedBox(height: 6),
            Text(
              _questionText!,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (var i = 0; i < _quizOptions.length; i++)
                  ChoiceChip(
                    label: Text(_quizOptions[i]),
                    selected: _quizChoice == i,
                    onSelected: _quizResult != null
                        ? null
                        : (selected) =>
                              setState(() => _quizChoice = selected ? i : null),
                  ),
              ],
            ),
            if (_quizResult != null)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  _quizResult!['correct'] == true
                      ? Icons.check_circle
                      : Icons.info_outline,
                  color: _quizResult!['correct'] == true
                      ? TouchlineTheme.of(context).success
                      : TouchlineTheme.of(context).warning,
                ),
                title: Text(
                  _localPracticeQuiz
                      ? (_quizResult!['correct'] == true
                            ? 'Jawaban benar · latihan lokal'
                            : 'Kuis selesai · latihan lokal')
                      : _quizResult!['correct'] == true
                      ? 'Jawaban benar · +20 poin · +30 XP'
                      : 'Jawaban tersimpan · +5 XP',
                ),
                subtitle: Text(
                  _localPracticeQuiz
                      ? 'Pertanyaan memakai hasil Football-Data.org. Mode lokal tidak memberi poin atau XP.'
                      : 'Jawaban diperiksa Cloud Function; satu sesi hanya dapat digunakan sekali.',
                ),
              ),
            if (_quizResult == null)
              FilledButton(
                onPressed: _quizBusy || _quizChoice == null
                    ? null
                    : _submitQuiz,
                child: Text(_quizBusy ? 'Memeriksa…' : 'Kirim jawaban'),
              ),
          ],
        ],
      ),
    ),
  );

  int? _selectedQuizTeamId;

  Future<void> _startFavoriteQuiz() async {
    final teams = widget.favorites.teams;
    if (teams.isEmpty) return;
    final teamId = teams.any((team) => team.id == _selectedQuizTeamId)
        ? _selectedQuizTeamId!
        : teams.first.id;
    await _startQuiz(teamId);
  }

  Future<void> _startQuiz(int teamId) async {
    setState(() {
      _quizBusy = true;
      _quizResult = null;
      _quizChoice = null;
      _questionText = null;
      _quizError = null;
    });
    if (!widget.backendAvailable) {
      await _startPracticeQuiz(teamId);
      if (mounted) setState(() => _quizBusy = false);
      return;
    }
    try {
      await widget.repository.syncFavoriteTeams(
        widget.favorites.teams.map((team) => team.id).toList(),
      );
      final result = await widget.repository.getQuiz(teamId: teamId);
      if (!mounted) return;
      setState(() {
        _questionId = result['sessionId'] as String?;
        _questionText = result['question'] as String?;
        _quizOptions = (result['options'] as List<dynamic>? ?? [])
            .whereType<String>()
            .toList();
        _quizCategory = result['category'] as String? ?? 'Sepak bola umum';
        _localPracticeQuiz = false;
        _localQuizCorrectOption = null;
      });
    } catch (error) {
      if (mounted) {
        await _startPracticeQuiz(teamId, backendError: _messageOf(error));
      }
    } finally {
      if (mounted) setState(() => _quizBusy = false);
    }
  }

  Future<void> _startPracticeQuiz(int teamId, {String? backendError}) async {
    try {
      final today = TouchlineTime.todayInJakarta();
      final recentMatches = await widget.api.teamMatches(
        teamId,
        dateFrom: today.subtract(const Duration(days: 90)),
        dateTo: today.subtract(const Duration(days: 1)),
      );
      final scored = recentMatches
          .where((match) => match.homeScore != null && match.awayScore != null)
          .toList();
      final options = scored
          .map((match) => '${match.homeScore}–${match.awayScore}')
          .toSet()
          .take(4)
          .toList();
      if (scored.isEmpty || options.length < 2) {
        throw const ApiFailure(
          'Belum ada cukup hasil pertandingan API terbaru untuk membuat kuis klub ini.',
        );
      }
      final match = scored.first;
      final correct = '${match.homeScore}–${match.awayScore}';
      options.shuffle(math.Random());
      if (!mounted) return;
      setState(() {
        _questionId = null;
        _questionText = 'Berapa skor akhir ${match.home} vs ${match.away}?';
        _quizOptions = options;
        _quizCategory = 'HASIL API · ${match.competition ?? 'Kompetisi'}';
        _localQuizCorrectOption = correct;
        _localPracticeQuiz = true;
        _quizChoice = null;
        _quizResult = null;
        _quizError = backendError == null ? null : 'Kuis cloud gagal; mode latihan lokal memakai hasil API tanpa poin.';
      });
    } catch (error) {
      if (mounted) {
        setState(() {
          _quizError = _messageOf(error);
          _questionText = null;
          _localQuizCorrectOption = null;
          _localPracticeQuiz = false;
        });
      }
    }
  }

  Future<void> _submitQuiz() async {
    final sessionId = _questionId;
    final choice = _quizChoice;
    if (choice == null) return;
    if (_localPracticeQuiz && _localQuizCorrectOption != null) {
      final correct = _quizOptions[choice] == _localQuizCorrectOption;
      setState(() => _quizResult = {'correct': correct, 'practice': true});
      _showNotice(
        context,
        correct
            ? 'Jawaban benar · latihan tanpa poin.'
            : 'Kuis selesai · latihan tanpa poin.',
      );
      return;
    }
    if (sessionId == null) return;
    setState(() => _quizBusy = true);
    try {
      final result = await widget.repository.submitQuiz(
        sessionId: sessionId,
        answer: choice,
      );
      if (!mounted) return;
      setState(() => _quizResult = result);
      _showNotice(
        context,
        result['correct'] == true
            ? 'Jawaban benar! XP dan poin tersimpan.'
            : 'Kuis selesai. XP tersimpan.',
      );
    } catch (error) {
      if (mounted) _showNotice(context, _messageOf(error), error: true);
    } finally {
      if (mounted) setState(() => _quizBusy = false);
    }
  }

  Future<void> _placePrediction(Match match) async {
    setState(() => _saving = true);
    if (!widget.backendAvailable) {
      final prediction = {
        'matchId': match.id,
        'home': match.home,
        'away': match.away,
        'homeGoals': _homeGoals,
        'awayGoals': _awayGoals,
        'kickoff': match.utcDate.toIso8601String(),
        'competition': match.competition,
        'savedAt': DateTime.now().toIso8601String(),
      };
      try {
        await _practiceStore.savePrediction(prediction);
        final saved = await _practiceStore.predictions();
        if (mounted) {
          setState(() => _practicePredictions = saved);
          _showNotice(
            context,
            'Prediksi latihan disimpan di perangkat tanpa poin/XP.',
          );
        }
      } catch (_) {
        if (mounted) {
          _showNotice(
            context,
            'Prediksi latihan gagal disimpan di perangkat.',
            error: true,
          );
        }
      } finally {
        if (mounted) setState(() => _saving = false);
      }
      return;
    }
    try {
      final result = await widget.repository.placePrediction(
        matchId: match.id,
        homeGoals: _homeGoals,
        awayGoals: _awayGoals,
      );
      if (mounted) {
        _showNotice(
          context,
          result['message'] as String? ?? 'Prediksi berhasil dikunci.',
        );
      }
    } catch (error) {
      if (mounted) _showNotice(context, _messageOf(error), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _settlePrediction(ArenaPrediction prediction) async {
    try {
      final result = await widget.repository.placePrediction(
        matchId: prediction.matchId,
        homeGoals: prediction.homeGoals,
        awayGoals: prediction.awayGoals,
      );
      if (mounted) {
        _showNotice(
          context,
          result['status'] == 'SETTLED'
              ? 'Hasil prediksi diverifikasi dan poin diperbarui.'
              : 'Pertandingan belum selesai menurut API.',
        );
      }
    } catch (error) {
      if (mounted) _showNotice(context, _messageOf(error), error: true);
    }
  }

  void _reloadFixtures() {
    final start = TouchlineTime.todayInJakarta();
    setState(
      () => _fixtures = widget.api.matchesForCompetitions(
        competitions.map((item) => item.code),
        date: start,
      ),
    );
  }
}

class _ScorePicker extends StatelessWidget {
  const _ScorePicker({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      DropdownButton<int>(
        value: value,
        items: List.generate(
          8,
          (index) => DropdownMenuItem(value: index, child: Text('$index')),
        ),
        onChanged: (score) {
          if (score != null) onChanged(score);
        },
      ),
    ],
  );
}

class _PredictionTile extends StatelessWidget {
  const _PredictionTile({required this.prediction, this.onSettle});
  final ArenaPrediction prediction;
  final VoidCallback? onSettle;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(
        prediction.status == 'SETTLED'
            ? Icons.task_alt
            : Icons.lock_clock_outlined,
        color: TouchlineTheme.of(context).accentSecondary,
      ),
      title: Text(
        '${prediction.home} ${prediction.homeGoals}–${prediction.awayGoals} ${prediction.away}',
        maxLines: 2,
      ),
      subtitle: Text(
        '${prediction.competition ?? 'Pertandingan'} · ${prediction.status == 'SETTLED' ? 'Hasil ${prediction.actualHome}–${prediction.actualAway} · ${prediction.outcome}' : 'Menunggu hasil API'}',
      ),
      trailing: onSettle == null
          ? null
          : IconButton(
              tooltip: 'Periksa hasil pertandingan',
              onPressed: onSettle,
              icon: const Icon(Icons.sync_rounded),
            ),
    ),
  );
}

class _RewardStoreTab extends StatefulWidget {
  const _RewardStoreTab({
    required this.uid,
    required this.api,
    required this.repository,
  });
  final String uid;
  final FootballApi api;
  final ArenaRepository repository;
  @override
  State<_RewardStoreTab> createState() => _RewardStoreTabState();
}

class _RewardStoreTabState extends State<_RewardStoreTab> {
  String _competitionCode = 'PL';
  late Future<Map<String, dynamic>> _catalog = _loadCatalog(_competitionCode);

  Future<Map<String, dynamic>> _loadCatalog(String code) async {
    try {
      return {
        ...await widget.repository.rewardCatalog(code),
        'backendAvailable': true,
        'purchasesEnabled': false,
      };
    } catch (error) {
      const frames = [
        {
          'id': 'frame:touchline',
          'type': 'frame',
          'name': 'Touchline Classic',
          'cost': 100,
          'color': '#48CFA0',
        },
        {
          'id': 'frame:midnight',
          'type': 'frame',
          'name': 'Midnight Edge',
          'cost': 180,
          'color': '#79A8FF',
        },
        {
          'id': 'frame:champion',
          'type': 'frame',
          'name': 'Champion Gold',
          'cost': 300,
          'color': '#E4B94F',
        },
      ];
      var cards = <Map<String, dynamic>>[];
      String warning = _messageOf(error);
      if (widget.api.hasApiKey) {
        try {
          final scorers = await widget.api.scorers(code);
          cards = scorers
              .take(12)
              .toList()
              .asMap()
              .entries
              .map(
                (entry) => {
                  'id': 'preview:$code:${entry.key}',
                  'type': 'card',
                  'name': entry.value.name,
                  'team': entry.value.team,
                  'crest': entry.value.crest,
                  'goals': entry.value.goals,
                  'assists': entry.value.assists,
                  'cost': 250,
                  'competition': code,
                },
              )
              .toList();
          warning = 'Katalog memakai pencetak gol dari API dan dapat dilihat, tetapi pembelian dan penyimpanan item menunggu backend Arena.';
        } catch (apiError) {
          warning =
              '$warning Katalog kartu belum dapat dimuat: ${_messageOf(apiError)}';
        }
      } else {
        warning = '$warning Kunci API diperlukan untuk memuat kartu pemain.';
      }
      return {
        'frames': frames,
        'cards': cards,
        'competitionCode': code,
        'warning': warning,
        'backendAvailable': false,
      };
    }
  }

  @override
  Widget build(BuildContext context) => StreamBuilder<List<ArenaReward>>(
    stream: widget.repository.inventory(widget.uid),
    builder: (context, inventoryState) {
      final owned = inventoryState.data ?? const <ArenaReward>[];
      final ownedIds = owned.map((item) => item.id).toSet();
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionIntro(
            context,
            'REWARD STORE',
            'Tukar poin untuk item virtual',
          ),
          const Text(
            'Frame avatar tersedia sebagai item TOUCHLINE. Kartu pemain hanya muncul dari data pencetak gol API untuk kompetisi yang dipilih.',
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _competitionCode,
            decoration: const InputDecoration(
              labelText: 'Sumber koleksi kartu',
            ),
            items: competitions
                .map(
                  (competition) => DropdownMenuItem(
                    value: competition.code,
                    child: Text(competition.displayName),
                  ),
                )
                .toList(),
            onChanged: (code) {
              if (code != null) {
                setState(() {
                  _competitionCode = code;
                  _catalog = _loadCatalog(code);
                });
              }
            },
          ),
          const SizedBox(height: 12),
          FutureBuilder<Map<String, dynamic>>(
            future: _catalog,
            builder: (context, state) {
              if (state.hasError) {
                return _ArenaMessage(
                  icon: Icons.cloud_off_outlined,
                  message: _messageOf(state.error),
                  action: 'Coba lagi',
                  onAction: () =>
                      setState(() => _catalog = _loadCatalog(_competitionCode)),
                );
              }
              if (!state.hasData) {
                return const FootballSkeleton(
                  type: FootballSkeletonType.list,
                  lines: 2,
                );
              }
              final data = state.data!;
              final frames = (data['frames'] as List<dynamic>? ?? [])
                  .whereType<Map<String, dynamic>>()
                  .map(ArenaReward.fromJson)
                  .toList();
              final cards = (data['cards'] as List<dynamic>? ?? [])
                  .whereType<Map<String, dynamic>>()
                  .map(ArenaReward.fromJson)
                  .toList();
              final warning = data['warning'] as String?;
              final purchasesEnabled = data['purchasesEnabled'] == true;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (warning != null)
                    _ArenaMessage(icon: Icons.info_outline, message: warning),
                  Text(
                    'Frame avatar',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  for (final item in frames)
                    _RewardTile(
                      item: item,
                      owned: ownedIds.contains(item.id),
                      onBuy: purchasesEnabled ? () => _buy(item) : null,
                    ),
                  const SizedBox(height: 16),
                  Text(
                    'Kartu pemain · ${data['competitionCode']}',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  if (cards.isEmpty && warning == null)
                    const _ArenaMessage(
                      icon: Icons.style_outlined,
                      message: 'API tidak mengembalikan daftar pencetak gol untuk kompetisi ini.',
                    ),
                  for (final item in cards)
                    _RewardTile(
                      item: item,
                      owned: ownedIds.contains(item.id),
                      onBuy: purchasesEnabled ? () => _buy(item) : null,
                    ),
                ],
              );
            },
          ),
        ],
      );
    },
  );

  Future<void> _buy(ArenaReward item) async {
    try {
      final result = await widget.repository.redeem(item.id);
      if (mounted) {
        _showNotice(
          context,
          '${item.name} ditambahkan ke koleksi. Sisa poin ${result['points']}.',
        );
      }
    } catch (error) {
      if (mounted) _showNotice(context, _messageOf(error), error: true);
    }
  }
}

class _RewardTile extends StatelessWidget {
  const _RewardTile({
    required this.item,
    required this.owned,
    required this.onBuy,
  });
  final ArenaReward item;
  final bool owned;
  final VoidCallback? onBuy;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: item.type == 'card'
          ? TeamLogo(teamName: item.team ?? '', crestUrl: item.crest, size: 40)
          : Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _frameColor(item.id), width: 3),
              ),
              child: const Icon(Icons.person_outline, size: 18),
            ),
      title: Text(item.name),
      subtitle: Text(
        item.type == 'card'
            ? '${item.team} · ${item.goals} gol · ${item.competition}'
            : 'Frame avatar TOUCHLINE',
      ),
      trailing: owned
          ? const Icon(Icons.check_circle_outline)
          : onBuy == null
          ? const Text('Tertunda')
          : TextButton.icon(
              onPressed: onBuy,
              icon: const Icon(Icons.stars_rounded, size: 18),
              label: Text('${item.cost}'),
            ),
    ),
  );
}

class _ShowcaseTab extends StatefulWidget {
  const _ShowcaseTab({required this.uid, required this.repository});
  final String uid;
  final ArenaRepository repository;
  @override
  State<_ShowcaseTab> createState() => _ShowcaseTabState();
}

class _ShowcaseTabState extends State<_ShowcaseTab> {
  String? _frameId;
  final Set<String> _cardIds = {};
  bool _initialized = false;

  @override
  Widget build(BuildContext context) => StreamBuilder<ArenaProfile?>(
    stream: widget.repository.profile(widget.uid),
    builder: (context, profileState) => StreamBuilder<List<ArenaReward>>(
      stream: widget.repository.inventory(widget.uid),
      builder: (context, inventoryState) {
        final profile = profileState.data;
        final inventory = inventoryState.data ?? const <ArenaReward>[];
        if (profile != null && !_initialized) {
          _frameId = profile.equippedFrameId;
          _cardIds.addAll(profile.showcaseItemIds);
          _initialized = true;
        }
        final frames = inventory.where((item) => item.type == 'frame').toList();
        final cards = inventory.where((item) => item.type == 'card').toList();
        final featured = cards
            .where((item) => _cardIds.contains(item.id))
            .toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _sectionIntro(
              context,
              'ETALASE PROFIL',
              'Pilih koleksi yang ingin dipajang',
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: TouchlineTheme.of(context).surfaceRaised,
                        border: Border.all(
                          color: _frameColor(_frameId),
                          width: 5,
                        ),
                      ),
                      child: Icon(
                        Icons.person_rounded,
                        size: 40,
                        color: TouchlineTheme.of(context).accent,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Koleksi pilihan',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    if (featured.isEmpty)
                      const Text(
                        'Pilih kartu dari koleksi untuk ditampilkan di sini.',
                      ),
                    if (featured.isNotEmpty)
                      SizedBox(
                        height: 156,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: featured.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (context, index) =>
                              _PlayerCard(reward: featured[index]),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              initialValue: _frameId,
              decoration: const InputDecoration(labelText: 'Frame avatar'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Tanpa frame'),
                ),
                ...frames.map(
                  (item) => DropdownMenuItem<String?>(
                    value: item.id,
                    child: Text(item.name),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _frameId = value),
            ),
            const SizedBox(height: 16),
            Text(
              'Kartu yang dipajang · maksimal 3',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (cards.isEmpty)
              const _ArenaMessage(
                icon: Icons.style_outlined,
                message: 'Koleksi kartu masih kosong. Tukarkan poin di Reward Store.',
              ),
            for (final item in cards)
              CheckboxListTile(
                value: _cardIds.contains(item.id),
                title: Text(item.name),
                subtitle: Text(item.team ?? ''),
                secondary: TeamLogo(
                  teamName: item.team ?? '',
                  crestUrl: item.crest,
                  size: 34,
                ),
                onChanged: (checked) => setState(() {
                  if (checked == true && _cardIds.length < 3) {
                    _cardIds.add(item.id);
                  }
                  if (checked != true) _cardIds.remove(item.id);
                }),
              ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: () => _save(),
              icon: const Icon(Icons.save_outlined),
              label: const Text('Simpan etalase'),
            ),
          ],
        );
      },
    ),
  );

  Future<void> _save() async {
    try {
      await widget.repository.updateShowcase(
        frameId: _frameId,
        cardIds: _cardIds.toList(),
      );
      if (mounted) _showNotice(context, 'Etalase profil berhasil diperbarui.');
    } catch (error) {
      if (mounted) _showNotice(context, _messageOf(error), error: true);
    }
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({required this.reward});
  final ArenaReward reward;
  @override
  Widget build(BuildContext context) => Container(
    width: 118,
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: TouchlineTheme.of(context).surfaceRaised,
      border: Border.all(color: TouchlineTheme.of(context).border),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TeamLogo(teamName: reward.team ?? '', crestUrl: reward.crest, size: 36),
        const SizedBox(height: 6),
        Text(
          reward.name,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        Text(
          '${reward.goals ?? 0} gol',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

class _LeaderboardTab extends StatelessWidget {
  const _LeaderboardTab({required this.repository});
  final ArenaRepository repository;
  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<List<ArenaLeaderboardEntry>>(
    stream: repository.leaderboard(),
    builder: (context, state) {
      if (state.hasError) {
        return _ArenaMessage(
          icon: Icons.cloud_off_outlined,
          message: _messageOf(state.error),
        );
      }
      if (!state.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (state.data!.isEmpty) {
        return const _ArenaMessage(
          icon: Icons.leaderboard_outlined,
          message:
              'Leaderboard akan terisi setelah pemain menyelesaikan permainan.',
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.data!.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final entry = state.data![index];
          return Card(
            child: ListTile(
              leading: CircleAvatar(child: Text('${index + 1}')),
              title: Text(entry.nickname),
              subtitle: Text(
                'Tier ${entry.tier} · Level ${entry.level} · ${entry.xp} XP',
              ),
              trailing: Text(
                '${entry.points} pt',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          );
        },
      );
    },
  );
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({required this.uid, required this.repository});
  final String uid;
  final ArenaRepository repository;
  @override
  Widget build(BuildContext context) => StreamBuilder<List<ArenaHistoryEvent>>(
    stream: repository.history(uid),
    builder: (context, state) {
      if (state.hasError) {
        return _ArenaMessage(
          icon: Icons.cloud_off_outlined,
          message: _messageOf(state.error),
        );
      }
      if (!state.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (state.data!.isEmpty) {
        return const _ArenaMessage(
          icon: Icons.history_rounded,
          message: 'Riwayat permainan dan pencapaian akan tersimpan di sini.',
        );
      }
      return ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.data!.length,
        separatorBuilder: (_, _) => const SizedBox(height: 6),
        itemBuilder: (context, index) {
          final event = state.data![index];
          final title = switch (event.type) {
            'CHECK_IN' =>
              'Check-in · ${event.detail['streak'] ?? 1} hari beruntun',
            'PREDICTION' =>
              event.detail['fixture'] as String? ?? 'Score Predictor',
            'QUIZ' =>
              event.detail['team'] == null
                  ? 'Football Quiz'
                  : 'Kuis ${event.detail['team']}',
            'REDEEM' => 'Penukaran ${event.detail['name'] ?? 'reward'}',
            _ => 'Pencapaian',
          };
          return Card(
            child: ListTile(
              leading: Icon(
                event.type == 'REDEEM'
                    ? Icons.card_giftcard_outlined
                    : Icons.sports_soccer_outlined,
              ),
              title: Text(title),
              subtitle: Text(
                '${event.outcome ?? event.type} · ${_historyDate(event.createdAt)}',
              ),
              trailing: event.type == 'REDEEM'
                  ? Text('${event.points} pt')
                  : Text(
                      '+${event.xp} XP\n${event.points >= 0 ? '+' : ''}${event.points} pt',
                      textAlign: TextAlign.right,
                    ),
            ),
          );
        },
      );
    },
  );
}

String _historyDate(DateTime? date) {
  if (date == null) return 'Baru saja';
  final local = date.toLocal();
  return '${local.day.toString().padLeft(2, '0')}.${local.month.toString().padLeft(2, '0')}.${local.year}';
}

class _ArenaAccountGate extends StatelessWidget {
  const _ArenaAccountGate({required this.configured, required this.onAccount});
  final bool configured;
  final VoidCallback onAccount;
  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 440),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.stadium_outlined,
              size: 54,
              color: TouchlineTheme.of(context).accent,
            ),
            const SizedBox(height: 16),
            Text(
              'Main sepak bola, kumpulkan XP',
              style: Theme.of(context).textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              configured
                  ? 'Masuk atau lanjut sebagai tamu untuk menyimpan poin dan mengakses leaderboard global.'
                  : 'Firebase Authentication dan Cloud Functions perlu dikonfigurasi sebelum Arena dapat menyimpan progres secara aman.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: onAccount,
              icon: const Icon(Icons.account_circle_outlined),
              label: Text(configured ? 'Masuk / akun tamu' : 'Pengaturan akun'),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ArenaMessage extends StatelessWidget {
  const _ArenaMessage({
    required this.icon,
    required this.message,
    this.action,
    this.onAction,
  });
  final IconData icon;
  final String message;
  final String? action;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16),
    child: Column(
      children: [
        Icon(
          icon,
          size: 34,
          color: TouchlineTheme.of(context).contentSecondary,
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: TouchlineTheme.of(context).contentSecondary),
        ),
        if (action != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(action!)),
      ],
    ),
  );
}

Widget _sectionIntro(BuildContext context, String eyebrow, String title) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            eyebrow,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: TouchlineTheme.of(context).accentSecondary,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 3),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
        ],
      ),
    );

String _messageOf(Object? error) => error is ArenaException
    ? error.message
    : error is ApiFailure
    ? error.message
    : error?.toString() ?? 'Terjadi kesalahan. Coba lagi.';

void _showNotice(BuildContext context, String message, {bool error = false}) {
  showAppToast(
    context,
    message,
    kind: error ? AppToastKind.error : AppToastKind.success,
  );
}
