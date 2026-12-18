import 'package:material_ui/material_ui.dart';

import '../../core/config/competitions.dart';
import '../../core/config/touchline_theme.dart';
import '../../core/time/touchline_time.dart';
import '../../data/models/football.dart';
import '../../data/services/football_api.dart';
import '../../shared/widgets/loading_skeleton.dart';
import '../../shared/widgets/app_toast.dart';
import '../../shared/widgets/team_logo.dart';

enum _SearchScope { clubs, competitions, matches }

class _SearchResult {
  const _SearchResult({
    required this.title,
    required this.subtitle,
    required this.code,
    required this.value,
    this.snapshot,
  });

  final String title;
  final String subtitle;
  final String code;
  final Object value;
  final CacheSnapshot? snapshot;
}

class SearchPage extends StatefulWidget {
  const SearchPage({
    super.key,
    required this.api,
    required this.onOpenCompetition,
    required this.onOpenMatch,
    required this.onOpenTeam,
  });

  final FootballApi api;
  final ValueChanged<String> onOpenCompetition;
  final ValueChanged<int> onOpenMatch;
  final ValueChanged<Team> onOpenTeam;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _query = TextEditingController();
  _SearchScope _scope = _SearchScope.clubs;
  DateTime _matchDate = TouchlineTime.todayInJakarta();
  List<_SearchResult> _results = const [];
  bool _loading = false;
  bool _searched = false;
  String? _error;
  String? _partialWarning;
  int _generation = 0;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final generation = ++_generation;
    final query = _query.text.trim().toLowerCase();
    if (query.length < 2) {
      const message = 'Masukkan minimal dua karakter untuk mencari.';
      setState(() {
        _searched = true;
        _results = const [];
        _error = message;
        _partialWarning = null;
      });
      showAppToast(context, message, kind: AppToastKind.warning);
      return;
    }
    if (!widget.api.hasApiKey) {
      final message = widget.api.missingApiKeyFailure.message;
      setState(() {
        _searched = true;
        _results = const [];
        _error = message;
        _partialWarning = null;
      });
      showAppToast(context, message, kind: AppToastKind.error);
      return;
    }

    setState(() {
      _loading = true;
      _searched = true;
      _error = null;
      _partialWarning = null;
      _results = const [];
    });
    try {
      final results = await _loadResults(query, generation: generation);
      if (mounted && generation == _generation) {
        setState(() {
          _results = results.items;
          _partialWarning = results.warning;
        });
        if (results.warning != null) {
          showAppToast(context, results.warning!, kind: AppToastKind.warning);
        } else if (results.items.isEmpty) {
          showAppToast(
            context,
            'Tidak ada hasil yang cocok.',
            kind: AppToastKind.info,
          );
        } else {
          showAppToast(
            context,
            '${results.items.length} hasil ditemukan.',
            kind: AppToastKind.success,
          );
        }
      }
    } on Object catch (error) {
      if (mounted && generation == _generation) {
        final message = _searchMessage(error);
        setState(() => _error = message);
        showAppToast(context, message, kind: AppToastKind.error);
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<({List<_SearchResult> items, String? warning})> _loadResults(
    String query, {
    required int generation,
  }) async {
    switch (_scope) {
      case _SearchScope.competitions:
        final entries = await widget.api.competitions();
        final items = entries
            .where(
              (entry) =>
                  entry.name.toLowerCase().contains(query) ||
                  entry.code.toLowerCase().contains(query) ||
                  (entry.area?.toLowerCase().contains(query) ?? false),
            )
            .map(
              (entry) => _SearchResult(
                title: entry.name,
                subtitle: [entry.area, entry.code]
                    .whereType<String>()
                    .where((value) => value.isNotEmpty)
                    .join(' · '),
                code: entry.code,
                value: entry,
                snapshot: widget.api.snapshotFor('competitions'),
              ),
            )
            .toList();
        return (items: items, warning: null);
      case _SearchScope.clubs:
        final items = <_SearchResult>[];
        final errors = <Object>[];
        for (var start = 0; start < competitions.length; start += 3) {
          if (!mounted || generation != _generation) break;
          final batch = competitions.skip(start).take(3).toList();
          final batchResults = await Future.wait(
            batch.map((competition) async {
              try {
                final teams = await widget.api.teams(competition.code);
                final snapshot = widget.api.snapshotFor(
                  widget.api.teamsKey(competition.code),
                );
                return (
                  items: teams
                      .where((team) => team.name.toLowerCase().contains(query))
                      .map(
                        (team) => _SearchResult(
                          title: team.name,
                          subtitle: competition.displayName,
                          code: competition.code,
                          value: team,
                          snapshot: snapshot,
                        ),
                      )
                      .toList(),
                  error: null as Object?,
                );
              } on Object catch (error) {
                return (items: const <_SearchResult>[], error: error);
              }
            }),
          );
          for (final result in batchResults) {
            items.addAll(result.items);
            if (result.error != null) errors.add(result.error!);
          }
          if (mounted && generation == _generation) {
            setState(() {
              _results = List.unmodifiable(items);
              _partialWarning = errors.isEmpty
                  ? null
                  : 'Hasil sebagian · ${errors.length} kompetisi gagal dimuat.';
            });
          }
        }
        if (items.isEmpty && errors.isNotEmpty) throw errors.first;
        return (
          items: List<_SearchResult>.unmodifiable(items),
          warning: errors.isEmpty
              ? null
              : 'Hasil sebagian · ${errors.length} kompetisi gagal dimuat: ${_searchMessage(errors.first)}',
        );
      case _SearchScope.matches:
        final groups = await widget.api.matchesForCompetitions(
          competitions.map((competition) => competition.code),
          date: _matchDate,
        );
        final errors = groups.where((group) => group.error != null).toList();
        final items = groups
            .expand(
              (group) => group.matches
                  .where(
                    (match) =>
                        match.home.toLowerCase().contains(query) ||
                        match.away.toLowerCase().contains(query) ||
                        (match.competition?.toLowerCase().contains(query) ??
                            false),
                  )
                  .map(
                    (match) => _SearchResult(
                      title: '${match.home} — ${match.away}',
                      subtitle:
                          '${competitionDisplayName(group.code, match.competition)} · ${match.statusLabel} · ${_formatLocal(match.utcDate)}',
                      code: group.code,
                      value: match,
                      snapshot: widget.api.snapshotFor(
                        widget.api.matchesKey(group.code, date: _matchDate),
                      ),
                    ),
                  ),
            )
            .toList();
        if (items.isEmpty && errors.length == groups.length) {
          throw errors.first.error!;
        }
        return (
          items: items,
          warning: errors.isEmpty
              ? null
              : 'Hasil sebagian · ${errors.length} kompetisi gagal dimuat: ${_searchMessage(errors.first.error!)}',
        );
    }
  }

  String _formatLocal(DateTime date) {
    final local = date.toLocal();
    return '${local.day.toString().padLeft(2, '0')}.${local.month.toString().padLeft(2, '0')}.${local.year} ${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  }

  Future<void> _pickDate() async {
    final now = TouchlineTime.todayInJakarta();
    final date = await showDatePicker(
      context: context,
      initialDate: _matchDate,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 2),
    );
    if (date != null && mounted) setState(() => _matchDate = date);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('PENCARIAN'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const _SearchPageTitle(
                kicker: 'CARI DI TOUCHLINE',
                title: 'Pencarian global',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: TextField(
                  controller: _query,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: switch (_scope) {
                      _SearchScope.clubs => 'Nama klub',
                      _SearchScope.competitions => 'Nama kompetisi',
                      _SearchScope.matches => 'Nama klub atau kompetisi',
                    },
                    prefixIcon: const Icon(Icons.search),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      tooltip: 'Cari',
                      onPressed: _loading ? null : _search,
                      icon: const Icon(Icons.arrow_forward),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SegmentedButton<_SearchScope>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: _SearchScope.clubs,
                      label: Text('Klub'),
                    ),
                    ButtonSegment(
                      value: _SearchScope.competitions,
                      label: Text('Kompetisi'),
                    ),
                    ButtonSegment(
                      value: _SearchScope.matches,
                      label: Text('Laga'),
                    ),
                  ],
                  selected: {_scope},
                  onSelectionChanged: (value) => setState(() {
                    _generation++;
                    _scope = value.first;
                    _loading = false;
                    _searched = false;
                    _error = null;
                    _partialWarning = null;
                    _results = const [];
                  }),
                ),
              ),
              if (_scope == _SearchScope.matches)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.only(left: 20, top: 8),
                    child: TextButton.icon(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_today_outlined, size: 16),
                      label: Text('Tanggal laga · ${_formatLocal(_matchDate)}'),
                    ),
                  ),
                ),
              if (_partialWarning != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Text(
                    _partialWarning!,
                    style: TextStyle(color: tokens.warning, fontSize: 12),
                  ),
                ),
              Expanded(
                child: _loading && _results.isEmpty
                    ? const FootballSkeleton(
                        type: FootballSkeletonType.search,
                        lines: 4,
                        padding: EdgeInsets.symmetric(horizontal: 20),
                      )
                    : _error != null
                    ? Center(child: _errorWidget(context, _error!))
                    : !_searched
                    ? Center(
                        child: Text(
                          'Cari data yang tersedia pada kompetisi di akun API Anda.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: tokens.contentSecondary),
                        ),
                      )
                    : _results.isEmpty
                    ? const Center(
                        child: _SearchEmpty(
                          label: 'Tidak ada hasil yang cocok.',
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                        itemCount: _results.length + (_loading ? 1 : 0),
                        separatorBuilder: (_, _) =>
                            Divider(color: tokens.border),
                        itemBuilder: (context, index) => _loading && index == 0
                            ? const FootballSkeleton(
                                type: FootballSkeletonType.search,
                                lines: 1,
                                padding: EdgeInsets.zero,
                              )
                            : _buildResult(
                                context,
                                _results[index - (_loading ? 1 : 0)],
                                tokens,
                              ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorWidget(BuildContext context, String message) => Padding(
    padding: const EdgeInsets.all(20),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );

  Widget _buildResult(
    BuildContext context,
    _SearchResult result,
    TouchlineTheme tokens,
  ) {
    final value = result.value;
    final snapshot = result.snapshot;
    final freshness = snapshot == null
        ? null
        : snapshot.stale
        ? 'Cache Lokal · Data lama'
        : snapshot.cached
        ? 'Cache Lokal'
        : 'Data API';
    final subtitle = freshness == null
        ? result.subtitle
        : '${result.subtitle} · $freshness';
    if (value is Team) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: TeamLogo(teamName: value.name, crestUrl: value.crest),
        title: Text(result.title),
        subtitle: Text(subtitle),
        onTap: () => widget.onOpenTeam(value),
      );
    }
    if (value is Match) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          Icons.sports_soccer_outlined,
          color: tokens.accentSecondary,
        ),
        title: Text(result.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text(subtitle),
        trailing: value.homeScore == null
            ? null
            : Text('${value.homeScore} : ${value.awayScore}'),
        onTap: () => widget.onOpenMatch(value.id),
      );
    }
    final competition = value as FootballCompetition;
    final supported = competitions.any((item) => item.code == competition.code);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        backgroundColor: tokens.surfaceMuted,
        child: Icon(Icons.emoji_events_outlined, color: tokens.accentSecondary),
      ),
      title: Text(result.title),
      subtitle: Text(subtitle),
      trailing: supported
          ? const Icon(Icons.arrow_forward_ios, size: 16)
          : null,
      onTap: supported
          ? () {
              widget.onOpenCompetition(competition.code);
              Navigator.of(context).pop();
            }
          : null,
    );
  }
}

class _SearchPageTitle extends StatelessWidget {
  const _SearchPageTitle({required this.kicker, required this.title});

  final String kicker;
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          kicker,
          style: TextStyle(
            color: TouchlineTheme.of(context).accentSecondary,
            letterSpacing: 0,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          title,
          style: const TextStyle(
            fontFamily: TouchlineTypography.display,
            fontSize: 32,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
          ),
        ),
      ],
    ),
  );
}

class _SearchEmpty extends StatelessWidget {
  const _SearchEmpty({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(color: TouchlineTheme.of(context).contentSecondary),
    ),
  );
}

String _searchMessage(Object error) => error is ApiFailure
    ? error.message
    : 'Pencarian gagal. Periksa koneksi dan coba lagi.';
