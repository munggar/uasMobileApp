import 'dart:async';

import 'package:flutter/material.dart';

import 'core/config/competitions.dart';
import 'core/config/touchline_theme.dart';
import 'core/time/touchline_time.dart';
import 'data/models/football.dart';
import 'data/models/competition_matches.dart';
import 'data/services/football_api.dart';
import 'data/services/local_store.dart';
import 'features/favorites/favorite_store.dart';
import 'features/search/search_page.dart';
import 'features/account/account_controller.dart';
import 'features/account/account_page.dart';
import 'shared/widgets/motion.dart';
import 'shared/widgets/loading_skeleton.dart';
import 'shared/widgets/competition_logo.dart';
import 'shared/widgets/team_logo.dart';

export 'core/config/ball.dart' show Ball;
export 'features/search/search_page.dart' show SearchPage;

void main() => runApp(const TouchlineApp());

class TouchlineApp extends StatefulWidget {
  const TouchlineApp({super.key});
  @override
  State<TouchlineApp> createState() => _TouchlineAppState();
}

class _TouchlineAppState extends State<TouchlineApp>
    with WidgetsBindingObserver {
  ThemeMode mode = ThemeMode.system;
  bool _reduceMotion = false;
  final account = AccountController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    unawaited(account.initialize());
  }

  @override
  void didChangeAccessibilityFeatures() {
    final reduced = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .disableAnimations;
    if (_reduceMotion != reduced) setState(() => _reduceMotion = reduced);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    account.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TOUCHLINE',
    debugShowCheckedModeBanner: false,
    themeAnimationDuration: _reduceMotion
        ? Duration.zero
        : AppMotion.themeChange,
    themeAnimationCurve: AppMotion.enterCurve,
    themeMode: mode,
    theme: _theme(TouchlineTheme.light, Brightness.light),
    darkTheme: _theme(TouchlineTheme.dark, Brightness.dark),
    home: Shell(
      mode: mode,
      account: account,
      onTheme: (value) => setState(() => mode = value),
    ),
  );

  ThemeData _theme(TouchlineTheme tokens, Brightness brightness) => ThemeData(
    useMaterial3: true,
    brightness: brightness,
    scaffoldBackgroundColor: tokens.canvas,
    colorScheme:
        ColorScheme.fromSeed(
          seedColor: tokens.accent,
          brightness: brightness,
          surface: tokens.surface,
        ).copyWith(
          primary: tokens.accent,
          onPrimary: tokens.contentOnAccent,
          secondary: tokens.accentSecondary,
          onSecondary: tokens.contentOnAccent,
          tertiary: tokens.accentSecondary,
          onTertiary: tokens.contentOnAccent,
          error: tokens.error,
          onError: tokens.contentOnAccent,
          surface: tokens.surface,
          onSurface: tokens.contentPrimary,
          onSurfaceVariant: tokens.contentSecondary,
          outline: tokens.border,
          outlineVariant: tokens.border.withValues(alpha: .72),
          surfaceContainerLowest: tokens.canvas,
          surfaceContainerLow: tokens.surface,
          surfaceContainer: tokens.surfaceMuted,
          surfaceContainerHigh: tokens.surfaceRaised,
          surfaceContainerHighest: tokens.surfaceRaised,
        ),
    extensions: [tokens],
    fontFamily: TouchlineTypography.body,
    textTheme: TextTheme(
      displayLarge: TextStyle(
        color: tokens.contentPrimary,
        fontFamily: TouchlineTypography.display,
        fontSize: 48,
        fontWeight: FontWeight.w700,
      ),
      displayMedium: TextStyle(
        color: tokens.contentPrimary,
        fontFamily: TouchlineTypography.display,
        fontSize: 40,
        fontWeight: FontWeight.w700,
      ),
      displaySmall: TextStyle(
        color: tokens.contentPrimary,
        fontFamily: TouchlineTypography.display,
        fontSize: 34,
        fontWeight: FontWeight.w700,
      ),
      bodySmall: TextStyle(
        color: tokens.contentMuted,
        fontFamily: TouchlineTypography.body,
        fontSize: 12,
      ),
      bodyMedium: TextStyle(
        color: tokens.contentPrimary,
        fontFamily: TouchlineTypography.body,
        fontSize: 14,
      ),
      bodyLarge: TextStyle(
        color: tokens.contentPrimary,
        fontFamily: TouchlineTypography.body,
        fontSize: 16,
      ),
      headlineLarge: TextStyle(
        color: tokens.contentPrimary,
        fontFamily: TouchlineTypography.display,
        fontSize: 32,
        fontWeight: FontWeight.w700,
      ),
      headlineMedium: TextStyle(
        color: tokens.contentPrimary,
        fontFamily: TouchlineTypography.display,
        fontSize: 28,
        fontWeight: FontWeight.w700,
      ),
      headlineSmall: TextStyle(
        color: tokens.contentPrimary,
        fontFamily: TouchlineTypography.display,
        fontSize: 24,
        fontWeight: FontWeight.w700,
      ),
      titleMedium: TextStyle(
        color: tokens.contentPrimary,
        fontFamily: TouchlineTypography.display,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
      titleLarge: TextStyle(
        color: tokens.contentPrimary,
        fontFamily: TouchlineTypography.display,
        fontSize: 22,
        fontWeight: FontWeight.w700,
      ),
      titleSmall: TextStyle(
        color: tokens.contentSecondary,
        fontFamily: TouchlineTypography.body,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
      labelSmall: TextStyle(
        color: tokens.contentMuted,
        fontFamily: TouchlineTypography.body,
        fontSize: 11,
      ),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: tokens.canvas,
      foregroundColor: tokens.contentPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: tokens.contentPrimary,
        fontFamily: TouchlineTypography.display,
        fontWeight: FontWeight.w700,
        fontSize: 20,
      ),
    ),
    cardTheme: CardThemeData(
      color: tokens.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: tokens.border),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: tokens.surfaceMuted,
      selectedColor: tokens.accent.withValues(alpha: .18),
      checkmarkColor: tokens.accent,
      side: BorderSide(color: tokens.border),
      labelStyle: TextStyle(color: tokens.contentPrimary),
      secondaryLabelStyle: TextStyle(color: tokens.accent),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    dividerTheme: DividerThemeData(
      color: tokens.border,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tokens.surface,
      hintStyle: TextStyle(color: tokens.contentMuted),
      labelStyle: TextStyle(color: tokens.contentSecondary),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: tokens.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: tokens.accent, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: tokens.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: tokens.error, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: tokens.accent,
        foregroundColor: tokens.contentOnAccent,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: tokens.accentSecondary,
        side: BorderSide(color: tokens.border),
        minimumSize: const Size(48, 44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: tokens.accentSecondary),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(foregroundColor: tokens.contentSecondary),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.accent.withValues(alpha: .16)
              : tokens.surface,
        ),
        foregroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? tokens.accent
              : tokens.contentSecondary,
        ),
        side: WidgetStatePropertyAll(BorderSide(color: tokens.border)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: tokens.surface,
      elevation: 0,
      indicatorColor: tokens.accent.withValues(alpha: .18),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.selected)
              ? tokens.accent
              : tokens.contentMuted,
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: tokens.surface,
      indicatorColor: tokens.accent.withValues(alpha: .18),
      selectedIconTheme: IconThemeData(color: tokens.accent),
      unselectedIconTheme: IconThemeData(color: tokens.contentMuted),
      selectedLabelTextStyle: TextStyle(
        color: tokens.accent,
        fontWeight: FontWeight.w700,
      ),
      unselectedLabelTextStyle: TextStyle(color: tokens.contentMuted),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: tokens.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: tokens.surface,
      modalBackgroundColor: tokens.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: tokens.surfaceRaised,
      contentTextStyle: TextStyle(color: tokens.contentPrimary),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: tokens.accent,
      linearTrackColor: tokens.border,
    ),
  );
}

class Shell extends StatefulWidget {
  const Shell({
    super.key,
    required this.onTheme,
    required this.mode,
    required this.account,
  });
  final ValueChanged<ThemeMode> onTheme;
  final ThemeMode mode;
  final AccountController account;
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0, selected = 0;
  int matchCompetition = 0, matchFilter = 3;
  late final api = FootballApi();
  late final favorites = FavoriteStore(LocalStore())..load();
  DateTime date = TouchlineTime.todayInJakarta();
  @override
  Widget build(BuildContext context) {
    final selectedCompetition = competitions[selected == 0 ? 0 : selected - 1];
    final pages = <Widget>[
      HomePage(
        api: api,
        favorites: favorites,
        competition: selectedCompetition,
        selectedOption: selected,
        onCompetition: (i) => setState(() => selected = i),
        onOpen: (i) => setState(() => tab = i),
        onSearch: () => Navigator.of(context).push<void>(
          TouchlinePageRoute<void>(
            builder: (_) => SearchPage(
              api: api,
              onOpenMatch: (id) => _openMatch(context, api, id),
              onOpenTeam: (team) => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => TeamDetailSheet(team: team),
              ),
              onOpenCompetition: (code) {
                final index = competitions.indexWhere(
                  (item) => item.code == code,
                );
                if (index >= 0) {
                  setState(() {
                    selected = index + 1;
                    tab = 2;
                  });
                }
              },
            ),
          ),
        ),
        date: date,
        onDate: (d) => setState(() => date = TouchlineTime.calendarDate(d)),
      ),
      MatchPage(
        api: api,
        date: date,
        onDate: (d) => setState(() => date = TouchlineTime.calendarDate(d)),
        selectedCompetition: matchCompetition,
        onCompetition: (i) => setState(() => matchCompetition = i),
        filter: matchFilter,
        onFilter: (i) => setState(() => matchFilter = i),
      ),
      CompetitionPage(
        api: api,
        favorites: favorites,
        competition: selectedCompetition,
        onCompetition: (i) => setState(() => selected = i + 1),
      ),
      FavoritesPage(api: api, store: favorites),
      SettingsPage(
        onTheme: widget.onTheme,
        mode: widget.mode,
        onClearCache: api.invalidateCache,
        account: widget.account,
        onAccount: () => Navigator.of(context).push<void>(
          TouchlinePageRoute<void>(
            builder: (_) => AccountPage(account: widget.account),
          ),
        ),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= TouchlineSpace.desktopBreakpoint;
        final tokens = TouchlineTheme.of(context);
        final destinations = const [
          NavigationDestination(
            icon: Icon(Icons.sports_soccer_outlined),
            selectedIcon: Icon(Icons.sports_soccer),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Pertandingan',
          ),
          NavigationDestination(
            icon: Icon(Icons.emoji_events_outlined),
            selectedIcon: Icon(Icons.emoji_events),
            label: 'Kompetisi',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline),
            selectedIcon: Icon(Icons.favorite),
            label: 'Favorit',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Pengaturan',
          ),
        ];
        final currentPage = AnimatedSwitcher(
          duration: AppMotion.duration(context, AppMotion.tabSwitch),
          switchInCurve: AppMotion.enterCurve,
          switchOutCurve: AppMotion.exitCurve,
          transitionBuilder: (child, animation) => AppMotion.fadeSlide(
            context,
            animation,
            child,
            offset: const Offset(.018, 0),
          ),
          child: KeyedSubtree(key: ValueKey(tab), child: pages[tab]),
        );
        return Scaffold(
          body: SafeArea(
            child: Row(
              children: [
                if (wide) ...[
                  NavigationRail(
                    selectedIndex: tab,
                    onDestinationSelected: (index) =>
                        setState(() => tab = index),
                    labelType: NavigationRailLabelType.all,
                    minWidth: 76,
                    backgroundColor: tokens.surface,
                    indicatorColor: tokens.accent.withValues(alpha: .18),
                    leading: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 18, 0, 24),
                      child: Container(
                        width: 42,
                        height: 42,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: tokens.accent,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.sports_soccer,
                          color: tokens.contentOnAccent,
                          size: 21,
                        ),
                      ),
                    ),
                    destinations: destinations
                        .map(
                          (destination) => NavigationRailDestination(
                            icon: destination.icon,
                            selectedIcon: destination.selectedIcon,
                            label: Text(destination.label),
                          ),
                        )
                        .toList(),
                  ),
                  VerticalDivider(width: 1, color: tokens.border),
                ],
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, pageConstraints) => Center(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: wide
                              ? TouchlineSpace.contentMaxWidth
                              : double.infinity,
                        ),
                        child: SizedBox(
                          height: pageConstraints.maxHeight,
                          child: currentPage,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          bottomNavigationBar: wide
              ? null
              : NavigationBar(
                  selectedIndex: tab,
                  onDestinationSelected: (i) => setState(() => tab = i),
                  destinations: destinations,
                ),
        );
      },
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.api,
    required this.favorites,
    required this.competition,
    required this.selectedOption,
    required this.onCompetition,
    required this.onOpen,
    this.onSearch,
    required this.date,
    required this.onDate,
  });
  final FootballApi api;
  final FavoriteStore favorites;
  final Competition competition;
  final int selectedOption;
  final ValueChanged<int> onCompetition;
  final ValueChanged<int> onOpen;
  final VoidCallback? onSearch;
  final DateTime date;
  final ValueChanged<DateTime> onDate;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Timer? _dataRefreshTimer;
  final ScrollController _standingsScrollController = ScrollController();
  late Future<List<CompetitionMatches>> _matchesFuture;
  List<CompetitionMatches>? _matchesPreview;
  int _matchesGeneration = 0;
  bool _showingUpcomingMatches = false;
  FootballApi get api => widget.api;
  FavoriteStore get favorites => widget.favorites;
  Competition get competition => widget.competition;
  int get selectedOption => widget.selectedOption;
  ValueChanged<int> get onCompetition => widget.onCompetition;
  ValueChanged<int> get onOpen => widget.onOpen;
  VoidCallback? get onSearch => widget.onSearch;
  DateTime get date => widget.date;
  ValueChanged<DateTime> get onDate => widget.onDate;

  List<String> get _codes => selectedOption == 0
      ? competitions.map((item) => item.code).toList()
      : [competition.code];

  Future<List<CompetitionMatches>> _matchesRequest() async {
    final generation = ++_matchesGeneration;
    _matchesPreview = null;
    _showingUpcomingMatches = false;
    if (!api.hasApiKey) return const <CompetitionMatches>[];

    void preview(List<CompetitionMatches> groups) {
      if (!mounted || generation != _matchesGeneration) return;
      if (groups.any(
        (group) => group.matches.isNotEmpty || group.error != null,
      )) {
        setState(() => _matchesPreview = groups);
      }
    }

    var acceptingTodayUpdate = true;
    final todayGroups = await api.matchesForCompetitions(
      _codes,
      date: date,
      onPrimaryReady: preview,
      onAdditionalReady: (groups) {
        if (acceptingTodayUpdate) preview(groups);
      },
    );
    if (!mounted || generation != _matchesGeneration) return todayGroups;

    final officialGroups = todayGroups.where(
      (group) => !competitionForCode(group.code).providerOnly,
    );
    final noFixturesToday =
        officialGroups.isNotEmpty &&
        officialGroups.every(
          (group) => group.matches.isEmpty && group.error == null,
        );
    if (!noFixturesToday) return todayGroups;

    acceptingTodayUpdate = false;
    final start = TouchlineTime.calendarDate(date);
    final end = start.add(const Duration(days: 4));
    setState(() {
      _showingUpcomingMatches = true;
      _matchesPreview = null;
    });
    return api.matchesForCompetitions(
      _codes,
      dateFrom: start,
      dateTo: end,
      onPrimaryReady: preview,
      onAdditionalReady: preview,
    );
  }

  DateTime get _upcomingMatchesEnd =>
      TouchlineTime.calendarDate(date).add(const Duration(days: 4));

  @override
  void initState() {
    super.initState();
    _matchesFuture = _matchesRequest();
    _scheduleDataRefresh();
  }

  @override
  void didUpdateWidget(covariant HomePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.date != widget.date ||
        oldWidget.api != widget.api ||
        oldWidget.selectedOption != widget.selectedOption ||
        oldWidget.competition.code != widget.competition.code) {
      _matchesFuture = _matchesRequest();
    }
    if (oldWidget.date != widget.date || oldWidget.api != widget.api) {
      _scheduleDataRefresh();
    }
  }

  void _reloadMatches() {
    setState(() => _matchesFuture = _matchesRequest());
  }

  void _scheduleDataRefresh() {
    _dataRefreshTimer?.cancel();
    final now = TouchlineTime.todayInJakarta();
    if (!api.hasApiKey ||
        date.year != now.year ||
        date.month != now.month ||
        date.day != now.day) {
      return;
    }
    _dataRefreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) _reloadMatches();
    });
  }

  @override
  void dispose() {
    _dataRefreshTimer?.cancel();
    _standingsScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    onRefresh: () async {
      await api.refreshMatchesForCompetitions(_codes, date: date);
      if (mounted) _reloadMatches();
    },
    child: CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              LayoutBuilder(
                builder: (context, constraints) {
                  final wordmark = const Text(
                    'TOUCHLINE',
                    style: TextStyle(
                      fontFamily: TouchlineTypography.display,
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0,
                    ),
                  );
                  final matchday = Text(
                    'PERTANDINGAN / ${_today(date)}',
                    style: const TextStyle(
                      fontSize: 11,
                      letterSpacing: 0,
                      fontWeight: FontWeight.w700,
                    ),
                  );
                  final searchButton = IconButton(
                    onPressed: onSearch,
                    tooltip: 'Cari klub, kompetisi, atau pertandingan',
                    icon: const Icon(Icons.search),
                  );
                  if (constraints.maxWidth < 440) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [wordmark, const Spacer(), searchButton]),
                        const SizedBox(height: 4),
                        matchday,
                      ],
                    );
                  }
                  if (constraints.maxWidth < 500) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [wordmark, const Spacer(), searchButton]),
                        matchday,
                      ],
                    );
                  }
                  return Row(
                    children: [
                      wordmark,
                      const Spacer(),
                      matchday,
                      searchButton,
                    ],
                  );
                },
              ),
              const SizedBox(height: 28),
              Text(
                _greeting(),
                style: const TextStyle(
                  fontFamily: TouchlineTypography.display,
                  fontSize: TouchlineTypography.titleScale,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0,
                ),
              ),
              const Text(
                'Sepak bola, setiap hari.',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 0,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 26),
              _section('Hari ini', 'Pertandingan unggulan'),
              FutureBuilder<List<CompetitionMatches>>(
                future: api.hasApiKey ? _matchesFuture : null,
                builder: (context, s) {
                  if (!api.hasApiKey) {
                    return _featuredEmpty(
                      context,
                      AsyncSnapshot.withError(
                        ConnectionState.done,
                        api.missingApiKeyFailure,
                      ),
                    );
                  }
                  final featuredMatches = s.data == null
                      ? _matchesPreview == null
                            ? const <Match>[]
                            : _matchesForFeatured(_matchesPreview!)
                      : _matchesForFeatured(s.data!);
                  final allFailed =
                      s.data != null &&
                      s.data!.isNotEmpty &&
                      s.data!.every((group) => group.error != null);
                  return featuredMatches.isEmpty
                      ? s.connectionState == ConnectionState.waiting
                            ? const FootballSkeleton(
                                type: FootballSkeletonType.featured,
                                padding: EdgeInsets.zero,
                              )
                            : _featuredEmpty(
                                context,
                                allFailed
                                    ? AsyncSnapshot.withError(
                                        ConnectionState.done,
                                        s.data!.first.error!,
                                      )
                                    : s,
                              )
                      : _FeaturedCarousel(
                          matches: featuredMatches,
                          onOpenMatch: (match) =>
                              _openMatchFixture(context, api, match),
                        );
                },
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: _section('Pilih kompetisi', 'Semua kompetisi'),
                  ),
                  if (selectedOption > 0)
                    FavoriteToggle(
                      store: favorites,
                      keyName: 'competition:${competition.code}',
                      tooltip: 'Simpan kompetisi',
                    ),
                ],
              ),
              SizedBox(
                height: 48,
                child: ListView.separated(
                  key: const ValueKey('home-competition-filter'),
                  scrollDirection: Axis.horizontal,
                  itemCount: competitionOptions.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final c = competitionOptions[i];
                    final active = selectedOption == i;
                    return ChoiceChip(
                      label: Text(
                        c.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      avatar: c.code == 'ALL'
                          ? null
                          : CompetitionLogo(competition: c, size: 19),
                      selected: active,
                      onSelected: (_) => onCompetition(i),
                      selectedColor: TouchlineTheme.of(context).accent
                          .withValues(alpha: .18),
                      backgroundColor: Theme.of(context)
                          .scaffoldBackgroundColor,
                      side: BorderSide(
                        color: TouchlineTheme.of(context).border,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 22),
              _section(
                _showingUpcomingMatches ? 'JADWAL BERIKUTNYA' : 'HARI INI',
                _showingUpcomingMatches
                    ? 'Laga 5 hari mendatang'
                    : 'Jadwal & hasil',
                action: _showingUpcomingMatches
                    ? 'Buka jadwal'
                    : 'Semua pertandingan',
                onTap: () async {
                  if (_showingUpcomingMatches) {
                    final groups = await _matchesFuture;
                    if (!mounted) return;
                    final firstMatch =
                        groups
                            .expand((group) => group.matches)
                            .map(
                              (match) =>
                                  TouchlineTime.jakartaDate(match.utcDate),
                            )
                            .toList()
                          ..sort();
                    if (firstMatch.isNotEmpty) {
                      onDate(TouchlineTime.calendarDate(firstMatch.first));
                    }
                  }
                  onOpen(1);
                },
              ),
              FutureBuilder<List<CompetitionMatches>>(
                future: api.hasApiKey ? _matchesFuture : null,
                builder: (context, s) {
                  if (!api.hasApiKey) {
                    return _error(context, api.missingApiKeyFailure);
                  }
                  final groups = s.data ?? _matchesPreview;
                  if (s.connectionState == ConnectionState.waiting &&
                      groups == null) {
                    return const FootballSkeleton(
                      type: FootballSkeletonType.matches,
                      lines: 2,
                      padding: EdgeInsets.zero,
                    );
                  }
                  if (s.hasError) return _error(context, s.error);
                  if (groups == null) {
                    return const FootballSkeleton(
                      type: FootballSkeletonType.matches,
                      lines: 2,
                      padding: EdgeInsets.zero,
                    );
                  }
                  final withMatches = groups
                      .where((group) => group.matches.isNotEmpty)
                      .toList();
                  final officialErrors = groups
                      .where(
                        (group) =>
                            !competitionForCode(group.code).providerOnly &&
                            group.error != null,
                      )
                      .toList();
                  if (withMatches.isEmpty &&
                      officialErrors.isNotEmpty &&
                      officialErrors.length ==
                          groups
                              .where(
                                (group) =>
                                    !competitionForCode(group.code)
                                        .providerOnly,
                              )
                              .length) {
                    return _partialFailure(
                      officialErrors.first.error!,
                      () async {
                        await api.refreshMatchesForCompetitions(
                          _codes,
                          date: _showingUpcomingMatches ? null : date,
                          dateFrom: _showingUpcomingMatches ? date : null,
                          dateTo: _showingUpcomingMatches
                              ? _upcomingMatchesEnd
                              : null,
                        );
                        if (mounted) _reloadMatches();
                      },
                    );
                  }
                  if (withMatches.isEmpty &&
                      !groups.any((group) => group.isLoading) &&
                      groups.every((g) => g.error == null)) {
                    return const _Empty(
                      label: 'API tidak mengembalikan jadwal untuk hari ini maupun 4 hari ke depan.',
                    );
                  }
                  return Column(
                    children: groups.map((group) {
                      final config = competitionForCode(group.code);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (selectedOption == 0 && group.matches.isNotEmpty)
                            _competitionSectionHeader(config),
                          _lastUpdated(
                            context,
                            api,
                            _showingUpcomingMatches
                                ? api.matchesRangeKey(
                                    group.code,
                                    date,
                                    _upcomingMatchesEnd,
                                  )
                                : api.matchesKey(group.code, date: date),
                          ),
                          if (group.error != null)
                            _partialFailure(group.error!, () async {
                              await api.refreshMatchesForCompetitions(
                                [group.code],
                                date: _showingUpcomingMatches ? null : date,
                                dateFrom: _showingUpcomingMatches ? date : null,
                                dateTo: _showingUpcomingMatches
                                    ? _upcomingMatchesEnd
                                    : null,
                              );
                              if (mounted) setState(() {});
                            }),
                          if (group.isLoading)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  SizedBox.square(
                                    dimension: 14,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  SizedBox(width: 9),
                                  Text('Memuat jadwal Liga 1…'),
                                ],
                              ),
                            ),
                          ...group.matches
                              .take(5)
                              .map(
                                (match) => MatchRow(
                                  match: match,
                                  onTap: () =>
                                      _openMatchFixture(context, api, match),
                                ),
                              ),
                        ],
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 24),
              _section('KLASEMEN / SEMUA LIGA', 'Lima teratas setiap liga'),
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  'Geser untuk menjelajahi liga. Data dimuat bertahap dari API; turnamen tetap menampilkan posisi per grup.',
                  style: TextStyle(
                    color: TouchlineTheme.of(context).contentSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
              SizedBox(
                height: 416,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth = constraints.maxWidth >= 720
                        ? 340.0
                        : 304.0;
                    return Scrollbar(
                      controller: _standingsScrollController,
                      thumbVisibility: constraints.maxWidth >= 720,
                      child: ListView.separated(
                        controller: _standingsScrollController,
                        key: const ValueKey('home-all-league-standings'),
                        scrollDirection: Axis.horizontal,
                        itemCount: competitions.length,
                        padding: const EdgeInsets.only(right: 8, bottom: 8),
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (context, index) {
                          final item = competitions[index];
                          return SizedBox(
                            width: cardWidth,
                            child: _HomeStandingsCard(
                              key: ValueKey('home-standings-${item.code}'),
                              api: api,
                              competition: item,
                              onViewFull: () {
                                onCompetition(index + 1);
                                onOpen(2);
                              },
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              _section(
                'RUANG PERSONAL',
                'Klub & liga favorit',
                action: 'Lihat semua',
                onTap: () => onOpen(3),
              ),
              _FavoriteSummary(store: favorites, onOpen: () => onOpen(3)),
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Data provided by football-data.org · Pembaruan dapat tertunda sesuai paket API.',
                      style: TextStyle(
                        fontSize: 11,
                        color: TouchlineTheme.of(context).contentSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ]),
          ),
        ),
      ],
    ),
  );
}

Widget _section(
  String eyebrow,
  String title, {
  String? action,
  VoidCallback? onTap,
}) => Builder(
  builder: (context) {
    final tokens = TouchlineTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 0,
                    color: tokens.accentSecondary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.4,
                    fontFamily: TouchlineTypography.display,
                  ),
                ),
              ],
            ),
          ),
          if (action != null) TextButton(onPressed: onTap, child: Text(action)),
        ],
      ),
    );
  },
);
String _today(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
String _greeting() {
  final hour = TouchlineTime.jakartaNow().hour;
  return hour < 12
      ? 'Selamat pagi.'
      : hour < 18
      ? 'Selamat siang.'
      : 'Selamat malam.';
}

Widget _lastUpdated(BuildContext context, FootballApi api, String key) {
  final snapshot = api.snapshotFor(key);
  if (snapshot == null) return const SizedBox.shrink();
  final local = snapshot.updatedAt.toUtc().add(const Duration(hours: 7));
  final time =
      '${local.hour.toString().padLeft(2, '0')}:${local.minute.toString().padLeft(2, '0')}';
  final tokens = TouchlineTheme.of(context);
  final label = snapshot.stale
      ? 'Cache Lokal · Data lama'
      : snapshot.cached
      ? 'Cache Lokal'
      : 'Data diperbarui';
  return Semantics(
    label: '$label pukul $time',
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            snapshot.cached ? Icons.offline_bolt_outlined : Icons.sync,
            size: 13,
            color: tokens.contentSecondary,
          ),
          const SizedBox(width: 5),
          Text(
            '$label · $time',
            style: TextStyle(fontSize: 11, color: tokens.contentSecondary),
          ),
        ],
      ),
    ),
  );
}

Widget _featuredEmpty(BuildContext context, AsyncSnapshot snapshot) {
  final tokens = TouchlineTheme.of(context);
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
    decoration: BoxDecoration(
      color: tokens.surface,
      border: Border(bottom: BorderSide(color: tokens.border)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pertandingan unggulan',
          style: TextStyle(
            color: tokens.contentSecondary,
            fontSize: 11,
            letterSpacing: 0,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          snapshot.hasError ? 'Data belum tersedia' : 'Menunggu jadwal',
          style: TextStyle(
            color: tokens.contentPrimary,
            fontFamily: TouchlineTypography.display,
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          snapshot.hasError
              ? _message(snapshot.error!)
              : 'Pilih tanggal atau kompetisi untuk melihat pertandingan.',
          style: TextStyle(color: tokens.contentSecondary),
        ),
      ],
    ),
  );
}

String _message(Object e) =>
    e is ApiFailure ? e.message : 'Tidak dapat memuat data.';
Widget _error(BuildContext context, Object? e) => Padding(
  padding: const EdgeInsets.symmetric(vertical: 18),
  child: Text(
    _message(e ?? 'Kesalahan tidak diketahui.'),
    style: TextStyle(color: Theme.of(context).colorScheme.error),
  ),
);

Widget _competitionSectionHeader(Competition competition) => Builder(
  builder: (context) => Padding(
    padding: const EdgeInsets.only(top: 14, bottom: 4),
    child: Row(
      children: [
        CompetitionLogo(competition: competition, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            competition.name,
            style: TextStyle(
              fontSize: 11,
              letterSpacing: 0,
              fontWeight: FontWeight.w700,
              color: TouchlineTheme.of(context).accentSecondary,
            ),
          ),
        ),
      ],
    ),
  ),
);

Widget _partialFailure(ApiFailure error, VoidCallback retry) => Builder(
  builder: (context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      children: [
        Icon(
          Icons.cloud_off_outlined,
          size: 16,
          color: TouchlineTheme.of(context).warning,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(error.message, style: const TextStyle(fontSize: 12)),
        ),
        if (error.kind != ApiFailureKind.configuration &&
            error.kind != ApiFailureKind.restricted)
          IconButton(
            tooltip: 'Coba lagi',
            onPressed: retry,
            icon: const Icon(Icons.refresh, size: 18),
          ),
      ],
    ),
  ),
);

List<Match> _matchesForFeatured(List<CompetitionMatches> groups) {
  final matches = groups.expand((group) => group.matches).toList()
    ..sort((a, b) => a.utcDate.compareTo(b.utcDate));
  final seen = <int>{};
  final unique = matches.where((match) => seen.add(match.id)).toList();
  final finishedOrLive = unique
      .where((match) => match.finished || match.live)
      .toList();
  return finishedOrLive.isNotEmpty ? finishedOrLive : unique.take(1).toList();
}

class _FeaturedCarousel extends StatefulWidget {
  const _FeaturedCarousel({required this.matches, required this.onOpenMatch});

  final List<Match> matches;
  final ValueChanged<Match> onOpenMatch;

  @override
  State<_FeaturedCarousel> createState() => _FeaturedCarouselState();
}

class _FeaturedCarouselState extends State<_FeaturedCarousel>
    with WidgetsBindingObserver {
  final PageController _controller = PageController();
  Timer? _timer;
  int _currentPage = 0;
  bool _appResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scheduleAutoplay();
  }

  @override
  void didUpdateWidget(covariant _FeaturedCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.matches.length != oldWidget.matches.length &&
        _currentPage >= widget.matches.length) {
      _currentPage = 0;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.hasClients) _controller.jumpToPage(0);
      });
    }
    _scheduleAutoplay();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _scheduleAutoplay();
  }

  void _scheduleAutoplay() {
    _timer?.cancel();
    if (!_appResumed ||
        widget.matches.length < 2 ||
        MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    _timer = Timer(const Duration(seconds: 3), () {
      if (!_controller.hasClients || !mounted) return;
      final nextPage = (_currentPage + 1) % widget.matches.length;
      _controller.animateToPage(
        nextPage,
        duration: AppMotion.duration(context, AppMotion.filterChange),
        curve: AppMotion.enterCurve,
      );
    });
  }

  void _onPageChanged(int index) {
    setState(() => _currentPage = index);
    _scheduleAutoplay();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 220,
        child: PageView.builder(
          controller: _controller,
          itemCount: widget.matches.length,
          onPageChanged: _onPageChanged,
          itemBuilder: (context, index) {
            final match = widget.matches[index];
            return Featured(
              key: ValueKey('featured-match-${match.id}'),
              match: match,
              onTap: () => widget.onOpenMatch(match),
            );
          },
        ),
      ),
      if (widget.matches.length > 1)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(widget.matches.length, (index) {
              final selected = index == _currentPage;
              return Semantics(
                label:
                    'Pertandingan ${index + 1} dari ${widget.matches.length}',
                selected: selected,
                child: AnimatedContainer(
                  duration: AppMotion.duration(context, AppMotion.filterChange),
                  width: selected ? 18 : 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: selected
                        ? TouchlineTheme.of(context).accent
                        : TouchlineTheme.of(context).border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              );
            }),
          ),
        ),
    ],
  );
}

class Featured extends StatelessWidget {
  const Featured({super.key, required this.match, this.onTap});
  final Match match;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    return PressMotion(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Hero(
        tag: 'match-${match.id}',
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: tokens.surfaceRaised,
            border: Border.all(color: tokens.border),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Icon(
                    Icons.circle,
                    size: 8,
                    color: match.live ? tokens.live : tokens.accent,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    match.statusLabel.toUpperCase(),
                    style: TextStyle(
                      color: match.live ? tokens.live : tokens.accent,
                      fontSize: 10,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  if (match.competitionCode != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: CompetitionLogo(
                        competition: competitionForCode(match.competitionCode!),
                        emblemUrl: match.competitionEmblem,
                        size: 18,
                      ),
                    ),
                  Flexible(
                    child: Text(
                      competitionDisplayName(
                        match.competitionCode,
                        match.competition,
                      ).toUpperCase(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        color: tokens.contentPrimary,
                        fontSize: 9,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Row(
                children: [
                  Expanded(
                    child: _team(
                      match.home,
                      match.homeCrest,
                      labelColor: tokens.contentPrimary,
                    ),
                  ),
                  Text(
                    match.homeScore == null ? '—' : '${match.homeScore}',
                    style: TextStyle(
                      color: tokens.contentPrimary,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      ':',
                      style: TextStyle(color: tokens.accent, fontSize: 24),
                    ),
                  ),
                  Text(
                    match.awayScore == null ? '—' : '${match.awayScore}',
                    style: TextStyle(
                      color: tokens.contentPrimary,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Expanded(
                    child: _team(
                      match.away,
                      match.awayCrest,
                      reverse: true,
                      labelColor: tokens.contentPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Text(
                '${TouchlineTime.jakartaDate(match.utcDate).hour.toString().padLeft(2, '0')}:${TouchlineTime.jakartaDate(match.utcDate).minute.toString().padLeft(2, '0')} WIB · ${match.venue ?? 'Stadion belum tersedia'}',
                textAlign: TextAlign.center,
                style: TextStyle(color: tokens.contentSecondary, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _team(
  String name,
  String? crest, {
  bool reverse = false,
  Color? labelColor,
}) => Column(
  children: [
    TeamLogo(teamName: name, crestUrl: crest),
    const SizedBox(height: 8),
    SizedBox(
      width: 100,
      child: Text(
        name,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: labelColor,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    ),
  ],
);

class MatchRow extends StatelessWidget {
  const MatchRow({
    super.key,
    required this.match,
    this.onTap,
    this.entranceDelay = Duration.zero,
  });
  final Match match;
  final VoidCallback? onTap;
  final Duration entranceDelay;
  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    final jakarta = TouchlineTime.jakartaDate(match.utcDate);
    final statusBadge = switch (match.status) {
      'IN_PLAY' || 'LIVE' || 'EXTRA_TIME' || 'PENALTY_SHOOTOUT' => 'LIVE',
      'PAUSED' || 'HALFTIME' => 'HT',
      'FINISHED' => 'FT',
      'POSTPONED' => 'TUNDA',
      'CANCELLED' || 'ABANDONED' => 'BATAL',
      _ => null,
    };
    return EntranceMotion(
      delay: entranceDelay,
      child: PressMotion(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tokens.border)),
          ),
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Row(
            children: [
              SizedBox(
                width: 52,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${jakarta.hour.toString().padLeft(2, '0')}:${jakarta.minute.toString().padLeft(2, '0')}',
                      style: TextStyle(
                        color: tokens.contentSecondary,
                        fontFamily: TouchlineTypography.display,
                        fontSize: 16,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (statusBadge != null)
                      Semantics(
                        label: match.statusLabel,
                        child: ExcludeSemantics(
                          child: Text(
                            statusBadge,
                            style: TextStyle(
                              color: match.live
                                  ? tokens.live
                                  : tokens.contentSecondary,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              letterSpacing: .4,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        match.home,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const SizedBox(width: 5),
                    TeamLogo(
                      teamName: match.home,
                      crestUrl: match.homeCrest,
                      size: 24,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              AnimatedSwitcher(
                duration: AppMotion.duration(context, AppMotion.score),
                transitionBuilder: (child, animation) => AppMotion.fadeSlide(
                  context,
                  animation,
                  child,
                  offset: const Offset(0, .08),
                ),
                child: Container(
                  key: ValueKey('${match.homeScore}-${match.awayScore}'),
                  width: 52,
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  decoration: BoxDecoration(
                    color: tokens.surfaceMuted,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    match.homeScore == null
                        ? '–'
                        : '${match.homeScore} : ${match.awayScore}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: tokens.contentPrimary,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Row(
                  children: [
                    TeamLogo(
                      teamName: match.away,
                      crestUrl: match.awayCrest,
                      size: 24,
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        match.away,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _openMatch(BuildContext context, FootballApi api, int id) =>
    Navigator.of(context).push(
      TouchlinePageRoute<void>(
        builder: (_) => MatchDetailPage(api: api, matchId: id),
      ),
    );

Future<void> _openMatchFixture(
  BuildContext context,
  FootballApi api,
  Match match,
) => Navigator.of(context).push(
  TouchlinePageRoute<void>(
    builder: (_) =>
        MatchDetailPage(api: api, matchId: match.id, fixture: match),
  ),
);

class _StandingLine extends StatelessWidget {
  const _StandingLine({required this.item, this.compact = false});
  final Standing item;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: compact ? 2 : 5),
      child: Row(
        children: [
          SizedBox(
            width: 26,
            child: Text(
              '${item.position}'.padLeft(2, '0'),
              style: TextStyle(
                color: tokens.accentSecondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          TeamLogo(
            teamName: item.name,
            crestUrl: item.crest,
            size: compact ? 20 : 22,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: item.group == null
                ? Text(item.name, overflow: TextOverflow.ellipsis)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name, overflow: TextOverflow.ellipsis),
                      Text(
                        _displayGroup(item.group!),
                        style: TextStyle(
                          color: tokens.contentSecondary,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
          ),
          Text(
            '${item.points} POIN',
            style: const TextStyle(fontWeight: FontWeight.w900),
          ),
        ],
      ),
    );
  }
}

class _HomeStandingsCard extends StatefulWidget {
  const _HomeStandingsCard({
    super.key,
    required this.api,
    required this.competition,
    required this.onViewFull,
  });

  final FootballApi api;
  final Competition competition;
  final VoidCallback onViewFull;

  @override
  State<_HomeStandingsCard> createState() => _HomeStandingsCardState();
}

class _HomeStandingsCardState extends State<_HomeStandingsCard> {
  late Future<List<Standing>> _standings;

  @override
  void initState() {
    super.initState();
    _standings = _load();
  }

  @override
  void didUpdateWidget(covariant _HomeStandingsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api ||
        oldWidget.competition.code != widget.competition.code) {
      _standings = _load();
    }
  }

  Future<List<Standing>> _load() {
    if (!widget.api.hasApiKey || !widget.competition.standingsSupported) {
      return Future.value(const <Standing>[]);
    }
    return widget.api.standingsForHome(
      widget.competition.code,
      onFreshData: () {
        if (mounted) {
          setState(
            () => _standings = widget.api.standings(widget.competition.code),
          );
        }
      },
    );
  }

  void _retry() => setState(() => _standings = _load());

  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    final competition = widget.competition;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border.all(color: tokens.border),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
            child: Row(
              children: [
                CompetitionLogo(competition: competition, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        competition.country,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.accentSecondary,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                        ),
                      ),
                      Text(
                        competition.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                          fontFamily: TouchlineTypography.display,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.accent.withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'TOP 5',
                    style: TextStyle(
                      color: tokens.accentSecondary,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: tokens.border),
          Expanded(
            child: !widget.api.hasApiKey
                ? _cardMessage(
                    context,
                    'Konfigurasikan API untuk melihat klasemen.',
                  )
                : !competition.standingsSupported
                ? _cardMessage(
                    context,
                    competition.providerOnly
                        ? 'Endpoint API yang tersedia tidak menyediakan klasemen liga ini.'
                        : 'Penyedia API tidak menyediakan klasemen untuk kompetisi ini.',
                  )
                : FutureBuilder<List<Standing>>(
                    future: _standings,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting &&
                          !snapshot.hasData) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 12),
                          child: FootballSkeleton(
                            type: FootballSkeletonType.standings,
                            lines: 5,
                            padding: EdgeInsets.zero,
                          ),
                        );
                      }
                      if (snapshot.hasError) {
                        return _cardMessage(
                          context,
                          _messageFor(snapshot.error!),
                          action: 'Coba lagi',
                          onAction: _retry,
                        );
                      }
                      final rows = snapshot.data;
                      if (rows == null) {
                        return _cardMessage(context, 'Klasemen belum dimuat.');
                      }
                      if (rows.isEmpty) {
                        return _cardMessage(
                          context,
                          'Respons API belum berisi data klasemen.',
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 5, 12, 0),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: _lastUpdated(
                                context,
                                widget.api,
                                widget.api.standingsKey(competition.code),
                              ),
                            ),
                          ),
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (final item in rows.take(5))
                                    _StandingLine(item: item, compact: true),
                                ],
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: SizedBox(
              height: 38,
              child: OutlinedButton.icon(
                onPressed: widget.onViewFull,
                icon: const Icon(Icons.open_in_new, size: 16),
                label: Text(
                  competition.standingsSupported
                      ? 'Lihat tabel lengkap'
                      : 'Lihat kompetisi',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.accentSecondary,
                  side: BorderSide(color: tokens.border),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cardMessage(
    BuildContext context,
    String message, {
    String? action,
    VoidCallback? onAction,
  }) {
    final tokens = TouchlineTheme.of(context);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            message.contains('API') || message.contains('klasemen')
                ? Icons.info_outline
                : Icons.cloud_off_outlined,
            color: tokens.contentSecondary,
            size: 22,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: tokens.contentSecondary, fontSize: 11),
          ),
          if (action != null) ...[
            const SizedBox(height: 6),
            TextButton(onPressed: onAction, child: Text(action)),
          ],
        ],
      ),
    );
  }

  String _messageFor(Object error) => error is ApiFailure
      ? error.message
      : 'Klasemen gagal dimuat. Periksa koneksi dan coba lagi.';
}

class _StandingsTable extends StatelessWidget {
  const _StandingsTable({required this.items});
  final List<Standing> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => constraints.maxWidth < 640
        ? ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 2),
            itemBuilder: (context, index) {
              final item = items[index];
              final tokens = TouchlineTheme.of(context);
              final stats = <(String, int)>[
                ('MP', item.played),
                ('W', item.won),
                ('D', item.drawn),
                ('L', item.lost),
                ('GD', item.goalDifference),
              ];
              return Container(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  border: Border.all(color: tokens.border),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 28,
                          child: Text(
                            '${item.position}'.padLeft(2, '0'),
                            style: TextStyle(
                              color: tokens.accentSecondary,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        TeamLogo(
                          teamName: item.name,
                          crestUrl: item.crest,
                          size: 22,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (item.group != null)
                                Text(
                                  _displayGroup(item.group!),
                                  style: TextStyle(
                                    color: tokens.contentSecondary,
                                    fontSize: 10,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${item.points}',
                          style: TextStyle(
                            color: tokens.accent,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'PTS',
                          style: TextStyle(
                            color: tokens.contentSecondary,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Row(
                      children: [
                        const SizedBox(width: 36),
                        for (final stat in stats)
                          Expanded(
                            child: _StandingStat(
                              label: stat.$1,
                              value: stat.$2,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          )
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 17,
              horizontalMargin: 12,
              headingRowHeight: 44,
              dataRowMinHeight: 48,
              dataRowMaxHeight: 58,
              columns: const [
                DataColumn(label: Text('#')),
                DataColumn(label: Text('CLUB')),
                DataColumn(label: Text('MP'), numeric: true),
                DataColumn(label: Text('W'), numeric: true),
                DataColumn(label: Text('D'), numeric: true),
                DataColumn(label: Text('L'), numeric: true),
                DataColumn(label: Text('GD'), numeric: true),
                DataColumn(label: Text('PTS'), numeric: true),
              ],
              rows: items
                  .map(
                    (item) => DataRow(
                      cells: [
                        DataCell(
                          Text(
                            item.position.toString().padLeft(2, '0'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        DataCell(
                          SizedBox(
                            width: 155,
                            child: Row(
                              children: [
                                TeamLogo(
                                  teamName: item.name,
                                  crestUrl: item.crest,
                                  size: 22,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        item.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      if (item.group != null)
                                        Text(
                                          _displayGroup(item.group!),
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        DataCell(Text('${item.played}')),
                        DataCell(Text('${item.won}')),
                        DataCell(Text('${item.drawn}')),
                        DataCell(Text('${item.lost}')),
                        DataCell(
                          Text(
                            item.goalDifference > 0
                                ? '+${item.goalDifference}'
                                : '${item.goalDifference}',
                          ),
                        ),
                        DataCell(
                          Text(
                            '${item.points}',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ],
                    ),
                  )
                  .toList(),
            ),
          ),
  );
}

String _displayGroup(String group) {
  final label = group.replaceAll('_', ' ').trim();
  final normalized = label.toLowerCase();
  if (normalized.startsWith('group ')) return 'Grup ${label.substring(6)}';
  if (normalized == 'group stage') return 'Fase grup';
  if (normalized == 'league phase') return 'Fase liga';
  if (normalized.startsWith('matchday')) {
    return label.replaceFirst(
      RegExp('matchday', caseSensitive: false),
      'Pekan',
    );
  }
  return label;
}

class _StandingStat extends StatelessWidget {
  const _StandingStat({required this.label, required this.value});
  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: tokens.contentSecondary,
            fontSize: 9,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value > 0 && label == 'GD' ? '+$value' : '$value',
          style: TextStyle(
            color: tokens.contentPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => EntranceMotion(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Text(
        label,
        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
      ),
    ),
  );
}

class MatchSkeleton extends StatelessWidget {
  const MatchSkeleton({super.key, this.lines = 3});
  final int lines;
  @override
  Widget build(BuildContext context) => FootballSkeleton(
    type: FootballSkeletonType.matches,
    lines: lines,
    padding: EdgeInsets.zero,
  );
}

class MatchPage extends StatefulWidget {
  const MatchPage({
    super.key,
    required this.api,
    required this.date,
    required this.onDate,
    required this.selectedCompetition,
    required this.onCompetition,
    required this.filter,
    required this.onFilter,
  });
  final FootballApi api;
  final DateTime date;
  final ValueChanged<DateTime> onDate;
  final int selectedCompetition;
  final ValueChanged<int> onCompetition;
  final int filter;
  final ValueChanged<int> onFilter;
  @override
  State<MatchPage> createState() => _MatchPageState();
}

class _MatchPageState extends State<MatchPage> with WidgetsBindingObserver {
  DateTimeRange? _range;
  Timer? _refreshTimer;
  bool _appResumed = true;
  bool _refreshing = false;
  late Future<List<CompetitionMatches>> _matchesFuture;
  int _requestVersion = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _matchesFuture = _loadMatches();
    _scheduleAutoRefresh();
  }

  @override
  void didUpdateWidget(covariant MatchPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api ||
        oldWidget.date != widget.date ||
        oldWidget.filter != widget.filter ||
        oldWidget.selectedCompetition != widget.selectedCompetition) {
      _reloadMatches();
      _scheduleAutoRefresh();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    _scheduleAutoRefresh();
  }

  void _scheduleAutoRefresh() {
    _refreshTimer?.cancel();
    final now = TouchlineTime.todayInJakarta();
    final isToday =
        widget.date.year == now.year &&
        widget.date.month == now.month &&
        widget.date.day == now.day;
    if (!_appResumed ||
        !widget.api.hasApiKey ||
        !isToday ||
        _range != null ||
        widget.filter == MatchStatusFilter.finished.index) {
      return;
    }
    _refreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      _refreshMatches();
    });
  }

  Future<void> _refreshMatches() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      await widget.api.refreshMatchesForCompetitions(
        _codes,
        date: widget.date,
        dateFrom: _range?.start,
        dateTo: _range?.end,
      );
      if (mounted) _reloadMatches();
    } finally {
      _refreshing = false;
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    super.dispose();
  }

  List<String> get _codes => widget.selectedCompetition == 0
      ? competitions.map((item) => item.code).toList()
      : [competitions[widget.selectedCompetition - 1].code];

  void _reloadMatches() {
    final version = ++_requestVersion;
    final request = widget.api.matchesForCompetitions(
      _codes,
      date: widget.date,
      dateFrom: _range?.start,
      dateTo: _range?.end,
    );
    setState(() {
      _matchesFuture = request.then((groups) {
        if (!mounted || version != _requestVersion) {
          return const <CompetitionMatches>[];
        }
        return groups;
      });
    });
  }

  Future<List<CompetitionMatches>> _loadMatches() {
    final version = ++_requestVersion;
    final request = widget.api.matchesForCompetitions(
      _codes,
      date: widget.date,
      dateFrom: _range?.start,
      dateTo: _range?.end,
    );
    return request.then((groups) {
      if (!mounted || version != _requestVersion) {
        return const <CompetitionMatches>[];
      }
      return groups;
    });
  }

  Future<void> _chooseRange() async {
    final now = TouchlineTime.todayInJakarta();
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime(now.year + 2, 12, 31),
      initialDateRange: _range,
    );
    if (selected != null && mounted) {
      setState(() => _range = selected);
      _reloadMatches();
      _scheduleAutoRefresh();
    }
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: widget.date,
      firstDate: DateTime(2000),
      lastDate: TouchlineTime.todayInJakarta().add(const Duration(days: 365)),
    );
    if (selected != null && mounted) {
      setState(() => _range = null);
      widget.onDate(DateTime(selected.year, selected.month, selected.day));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          const Expanded(
            child: _PageTitle(
              kicker: 'Jadwal dan hasil',
              title: 'Pusat pertandingan',
            ),
          ),
          IconButton(
            tooltip: 'Muat ulang pertandingan',
            onPressed: _refreshing ? null : _refreshMatches,
            icon: _refreshing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
          ),
          IconButton(
            tooltip: 'Pilih rentang tanggal',
            onPressed: _chooseRange,
            icon: const Icon(Icons.date_range_outlined),
          ),
        ],
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            TextButton(
              onPressed: () =>
                  widget.onDate(widget.date.subtract(const Duration(days: 1))),
              child: const Text('Kemarin'),
            ),
            TextButton(
              onPressed: () => widget.onDate(TouchlineTime.todayInJakarta()),
              child: const Text('Hari Ini'),
            ),
            Expanded(
              child: Text(
                '${widget.date.day.toString().padLeft(2, '0')} '
                '${['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'][widget.date.month - 1]} ${widget.date.year}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            TextButton(
              onPressed: _chooseDate,
              child: const Text('Pilih tanggal'),
            ),
            TextButton(
              onPressed: () =>
                  widget.onDate(widget.date.add(const Duration(days: 1))),
              child: const Text('Besok'),
            ),
          ],
        ),
      ),
      if (_range != null)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () {
              setState(() => _range = null);
              _reloadMatches();
              _scheduleAutoRefresh();
            },
            icon: const Icon(Icons.close, size: 16),
            label: Text(
              '${_today(_range!.start)} – ${_today(_range!.end)} · Hapus rentang',
            ),
          ),
        ),
      SizedBox(
        height: 52,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: 7,
          itemBuilder: (c, i) {
            final offset = i - 3;
            final d = DateTime(
              widget.date.year,
              widget.date.month,
              widget.date.day + offset,
            );
            final selected =
                _range == null &&
                d.year == widget.date.year &&
                d.month == widget.date.month &&
                d.day == widget.date.day;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: AnimatedContainer(
                duration: AppMotion.duration(context, AppMotion.filterChange),
                decoration: BoxDecoration(
                  color: selected
                      ? TouchlineTheme.of(context).accent.withValues(alpha: .16)
                      : Colors.transparent,
                  border: Border(
                    bottom: BorderSide(
                      color: selected
                          ? TouchlineTheme.of(context).accent
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: TextButton(
                  onPressed: () {
                    setState(() => _range = null);
                    widget.onDate(d);
                  },
                  child: Text(
                    selected
                        ? 'TERPILIH'
                        : offset == -1
                        ? 'KEMARIN'
                        : offset == 1
                        ? 'BESOK'
                        : '${d.day}/${d.month}',
                    style: TextStyle(
                      color: selected
                          ? TouchlineTheme.of(context).accent
                          : null,
                      fontWeight: selected ? FontWeight.bold : null,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
      SizedBox(
        height: 45,
        child: ListView(
          key: const ValueKey('match-center-competition-filter'),
          scrollDirection: Axis.horizontal,
          children: List.generate(
            competitionOptions.length,
            (i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: ChoiceChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (i > 0) ...[
                      CompetitionLogo(
                        competition: competitionOptions[i],
                        size: 18,
                      ),
                      const SizedBox(width: 5),
                    ],
                    Text(competitionOptions[i].name),
                  ],
                ),
                selected: widget.selectedCompetition == i,
                onSelected: (_) => widget.onCompetition(i),
              ),
            ),
          ),
        ),
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 3, label: Text('Semua')),
            ButtonSegment(value: 0, label: Text('Akan datang')),
            ButtonSegment(value: 1, label: Text('Langsung')),
            ButtonSegment(value: 2, label: Text('Selesai')),
          ],
          selected: {widget.filter},
          onSelectionChanged: (value) {
            widget.onFilter(value.first);
            _scheduleAutoRefresh();
          },
        ),
      ),
      Expanded(
        child: FutureBuilder<List<CompetitionMatches>>(
          future: widget.api.hasApiKey ? _matchesFuture : null,
          builder: (c, s) {
            if (!widget.api.hasApiKey) {
              return Center(child: _error(c, widget.api.missingApiKeyFailure));
            }
            if (s.hasError) return Center(child: _error(c, s.error));
            if (!s.hasData) {
              return const FootballSkeleton(
                type: FootballSkeletonType.matches,
                padding: EdgeInsets.zero,
              );
            }
            final groups = filterAndGroupMatches(
              s.data!,
              date: widget.date,
              status: MatchStatusFilter.values[widget.filter],
              dateFrom: _range?.start,
              dateTo: _range?.end,
              selectedCode: widget.selectedCompetition == 0
                  ? null
                  : competitions[widget.selectedCompetition - 1].code,
            );
            return groups.isEmpty
                ? const Center(
                    child: _Empty(
                      label: 'Tidak ada pertandingan pada tanggal ini.',
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: groups.map((group) {
                      final config = competitionForCode(group.code);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _competitionSectionHeader(config),
                          _lastUpdated(
                            c,
                            widget.api,
                            _range == null
                                ? widget.api.matchesKey(
                                    group.code,
                                    date: widget.date,
                                  )
                                : widget.api.matchesRangeKey(
                                    group.code,
                                    _range!.start,
                                    _range!.end,
                                  ),
                          ),
                          if (group.error != null)
                            _partialFailure(group.error!, () async {
                              await widget.api.refreshMatchesForCompetitions(
                                _codes,
                                date: widget.date,
                                dateFrom: _range?.start,
                                dateTo: _range?.end,
                              );
                              if (mounted) setState(() {});
                            }),
                          if (group.matches.isEmpty && group.error == null)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 14),
                              child: _Empty(
                                label:
                                    'Tidak ada pertandingan pada tanggal ini.',
                              ),
                            ),
                          ...group.matches.asMap().entries.map(
                            (entry) => MatchRow(
                              key: ValueKey('match-${entry.value.id}'),
                              match: entry.value,
                              onTap: () =>
                                  _openMatchFixture(c, widget.api, entry.value),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  );
          },
        ),
      ),
    ],
  );
}

class CompetitionPage extends StatefulWidget {
  const CompetitionPage({
    super.key,
    required this.api,
    required this.favorites,
    required this.competition,
    required this.onCompetition,
  });
  final FootballApi api;
  final FavoriteStore favorites;
  final Competition competition;
  final ValueChanged<int> onCompetition;
  @override
  State<CompetitionPage> createState() => _CompetitionPageState();
}

class _CompetitionPageState extends State<CompetitionPage> {
  int section = 0;
  int? _seasonYear;
  DateTime _scheduleDate = TouchlineTime.todayInJakarta();
  late Future<FootballCompetition>? _metadataFuture;

  @override
  void initState() {
    super.initState();
    section = widget.competition.standingsSupported ? 0 : 1;
    _metadataFuture = widget.api.hasApiKey || widget.competition.providerOnly
        ? widget.api.competition(widget.competition.code)
        : null;
  }

  @override
  void didUpdateWidget(covariant CompetitionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.competition.code != widget.competition.code) {
      section = widget.competition.standingsSupported ? 0 : 1;
      _seasonYear = null;
      _metadataFuture = widget.api.hasApiKey || widget.competition.providerOnly
          ? widget.api.competition(widget.competition.code)
          : null;
    }
  }

  int? _selectedSeason(FootballCompetition? metadata) =>
      _seasonYear ?? metadata?.currentSeason?.startYear;

  String _freshnessKeyFor(int? season) => switch (section) {
    0 => widget.api.standingsKey(widget.competition.code, season: season),
    1 => widget.api.matchesKey(widget.competition.code, season: season),
    2 => widget.api.teamsKey(widget.competition.code, season: season),
    _ => widget.api.scorersKey(widget.competition.code, season: season),
  };
  @override
  Widget build(BuildContext context) => FutureBuilder<FootballCompetition>(
    future: _metadataFuture,
    builder: (context, metadataSnapshot) {
      final metadata = metadataSnapshot.data;
      final season = _selectedSeason(metadata);
      final seasons = metadata?.seasons ?? const <FootballSeason>[];
      FootballSeason? shownSeason = metadata?.currentSeason;
      for (final availableSeason in seasons) {
        if (availableSeason.startYear == season) {
          shownSeason = availableSeason;
          break;
        }
      }
      final sectionKeys = [
        if (widget.competition.standingsSupported) 0,
        1,
        if (!widget.competition.providerOnly) 2,
        if (!widget.competition.providerOnly) 3,
      ];
      return Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
            child: Row(
              children: [
                CompetitionLogo(
                  competition: widget.competition,
                  emblemUrl: metadata?.emblem,
                  size: 38,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.competition.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Align(
              alignment: Alignment.centerLeft,
              child: _lastUpdated(
                context,
                widget.api,
                'competitions/${widget.competition.code}',
              ),
            ),
          ),
          if (seasons.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: DropdownButton<int>(
                  value: seasons.any((s) => s.startYear == season)
                      ? season
                      : seasons.first.startYear,
                  hint: const Text('Pilih musim'),
                  items: seasons
                      .where((s) => s.startYear != null)
                      .map(
                        (s) => DropdownMenuItem<int>(
                          value: s.startYear,
                          child: Text(
                            '${s.startDate?.year ?? s.startYear}/${s.endDate?.year ?? s.startYear}',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (year) => setState(() => _seasonYear = year),
                ),
              ),
            ),
          if (shownSeason != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  [
                    'MUSIM ${shownSeason.startDate?.year ?? shownSeason.startYear}–${shownSeason.endDate?.year ?? shownSeason.startYear}',
                    if (shownSeason.currentMatchday != null)
                      'Matchday ${shownSeason.currentMatchday}',
                    ...shownSeason.stages.map(
                      (stage) => stage.replaceAll('_', ' '),
                    ),
                  ].join(' · '),
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          SizedBox(
            height: 60,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: List.generate(
                competitions.length,
                (i) => TextButton(
                  onPressed: () => widget.onCompetition(i),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CompetitionLogo(competition: competitions[i], size: 20),
                      const SizedBox(width: 6),
                      Text(
                        competitions[i].name,
                        style: TextStyle(
                          fontWeight:
                              widget.competition.code == competitions[i].code
                              ? FontWeight.w900
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (section == 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: Text(
                    '${_scheduleDate.day.toString().padLeft(2, '0')} '
                    '${['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'][_scheduleDate.month - 1]} '
                    '${_scheduleDate.year}',
                  ),
                  onPressed: () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: _scheduleDate,
                      firstDate: DateTime(2020),
                      lastDate: TouchlineTime.todayInJakarta().add(
                        const Duration(days: 365),
                      ),
                    );
                    if (selected != null) {
                      setState(() => _scheduleDate = selected);
                    }
                  },
                ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 45,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: List.generate(
                      sectionKeys.length,
                      (i) => Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: ChoiceChip(
                          key: ValueKey(
                            'competition-section-${sectionKeys[i]}',
                          ),
                          label: Text(
                            [
                              'Klasemen',
                              'Jadwal',
                              'Klub',
                              'Pencetak gol',
                            ][sectionKeys[i]],
                          ),
                          selected: section == sectionKeys[i],
                          showCheckmark: false,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() => section = sectionKeys[i]);
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => widget.favorites.toggle(
                  'competition:${widget.competition.code}',
                ),
                icon: Icon(
                  widget.favorites.contains(
                        'competition:${widget.competition.code}',
                      )
                      ? Icons.star
                      : Icons.star_outline,
                ),
                tooltip: 'Favoritkan kompetisi',
              ),
            ],
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: AppMotion.duration(context, AppMotion.filterChange),
              transitionBuilder: (child, animation) => AppMotion.fadeSlide(
                context,
                animation,
                child,
                offset: const Offset(0, .02),
              ),
              child: KeyedSubtree(
                key: ValueKey(section),
                child: section == 0
                    ? FutureBuilder<List<Standing>>(
                        future: widget.api.hasApiKey
                            ? widget.api.standings(
                                widget.competition.code,
                                season: season,
                              )
                            : null,
                        builder: (c, s) {
                          if (!widget.api.hasApiKey) {
                            return Center(
                              child: _error(c, widget.api.missingApiKeyFailure),
                            );
                          }
                          if (s.connectionState == ConnectionState.waiting) {
                            return const FootballSkeleton(
                              type: FootballSkeletonType.standings,
                              lines: 8,
                              padding: EdgeInsets.zero,
                            );
                          }
                          if (s.hasError) {
                            return Center(child: _error(c, s.error));
                          }
                          if (!s.hasData) {
                            return const FootballSkeleton(
                              type: FootballSkeletonType.standings,
                              lines: 8,
                              padding: EdgeInsets.zero,
                            );
                          }
                          return Column(
                            children: [
                              _lastUpdated(
                                c,
                                widget.api,
                                _freshnessKeyFor(season),
                              ),
                              Expanded(child: _StandingsTable(items: s.data!)),
                            ],
                          );
                        },
                      )
                    : section == 1
                    ? FutureBuilder<List<Match>>(
                        future:
                            widget.api.hasApiKey ||
                                (widget.competition.providerOnly &&
                                    widget.api.hasLiga1Provider)
                            ? widget.api.matches(
                                widget.competition.code,
                                date: widget.competition.providerOnly
                                    ? _scheduleDate
                                    : null,
                                season: widget.competition.providerOnly
                                    ? null
                                    : season,
                              )
                            : null,
                        builder: (c, s) {
                          if (!widget.api.hasApiKey &&
                              (!widget.competition.providerOnly ||
                                  !widget.api.hasLiga1Provider)) {
                            final failure = widget.competition.providerOnly
                                ? const ApiFailure(
                                    'Liga 1 memerlukan API-Football atau SportMonks.',
                                    kind: ApiFailureKind.configuration,
                                  )
                                : widget.api.missingApiKeyFailure;
                            return Center(child: _error(c, failure));
                          }
                          if (s.connectionState == ConnectionState.waiting) {
                            return const FootballSkeleton(
                              type: FootballSkeletonType.matches,
                              lines: 6,
                              padding: EdgeInsets.zero,
                            );
                          }
                          if (s.hasError) {
                            return Center(child: _error(c, s.error));
                          }
                          if (!s.hasData) {
                            return const FootballSkeleton(
                              type: FootballSkeletonType.matches,
                              lines: 6,
                              padding: EdgeInsets.zero,
                            );
                          }
                          return Column(
                            children: [
                              _lastUpdated(
                                c,
                                widget.api,
                                _freshnessKeyFor(season),
                              ),
                              Expanded(
                                child: s.data!.isEmpty
                                    ? const Center(
                                        child: _Empty(
                                          label: 'Belum ada jadwal.',
                                        ),
                                      )
                                    : ListView(
                                        children: s.data!
                                            .map(
                                              (m) => MatchRow(
                                                match: m,
                                                onTap: () => _openMatchFixture(
                                                  c,
                                                  widget.api,
                                                  m,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                              ),
                            ],
                          );
                        },
                      )
                    : section == 2
                    ? FutureBuilder<List<Team>>(
                        future: widget.api.hasApiKey
                            ? widget.api.teams(
                                widget.competition.code,
                                season: season,
                              )
                            : null,
                        builder: (c, s) {
                          if (!widget.api.hasApiKey) {
                            return Center(
                              child: _error(c, widget.api.missingApiKeyFailure),
                            );
                          }
                          if (s.connectionState == ConnectionState.waiting) {
                            return const FootballSkeleton(
                              type: FootballSkeletonType.list,
                              lines: 6,
                              padding: EdgeInsets.zero,
                            );
                          }
                          if (s.hasError) {
                            return Center(child: _error(c, s.error));
                          }
                          if (!s.hasData) {
                            return const FootballSkeleton(
                              type: FootballSkeletonType.list,
                              lines: 6,
                              padding: EdgeInsets.zero,
                            );
                          }
                          return Column(
                            children: [
                              _lastUpdated(
                                c,
                                widget.api,
                                _freshnessKeyFor(season),
                              ),
                              Expanded(
                                child: s.data!.isEmpty
                                    ? const Center(
                                        child: _Empty(
                                          label: 'Daftar klub tidak tersedia.',
                                        ),
                                      )
                                    : ListView(
                                        children: s.data!
                                            .map(
                                              (team) => ListTile(
                                                leading: TeamLogo(
                                                  teamName: team.name,
                                                  crestUrl: team.crest,
                                                ),
                                                title: Text(team.name),
                                                subtitle: Text(
                                                  [
                                                        team.tla,
                                                        team.country,
                                                        team.founded
                                                            ?.toString(),
                                                      ]
                                                      .whereType<String>()
                                                      .where(
                                                        (v) => v.isNotEmpty,
                                                      )
                                                      .join(' · '),
                                                ),
                                                trailing: FavoriteToggle(
                                                  store: widget.favorites,
                                                  keyName: 'team:${team.id}',
                                                  team: team,
                                                  tooltip: 'Simpan klub',
                                                ),
                                                onTap: () =>
                                                    showModalBottomSheet<void>(
                                                      context: c,
                                                      builder: (_) =>
                                                          TeamDetailSheet(
                                                            team: team,
                                                          ),
                                                    ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                              ),
                            ],
                          );
                        },
                      )
                    : section == 3
                    ? FutureBuilder<List<Scorer>>(
                        future: widget.api.hasApiKey
                            ? widget.api.scorers(
                                widget.competition.code,
                                season: season,
                              )
                            : null,
                        builder: (c, s) {
                          if (!widget.api.hasApiKey) {
                            return Center(
                              child: _error(c, widget.api.missingApiKeyFailure),
                            );
                          }
                          if (s.connectionState == ConnectionState.waiting) {
                            return const FootballSkeleton(
                              type: FootballSkeletonType.list,
                              lines: 6,
                              padding: EdgeInsets.zero,
                            );
                          }
                          if (s.hasError) {
                            return Center(child: _error(c, s.error));
                          }
                          if (!s.hasData) {
                            return const FootballSkeleton(
                              type: FootballSkeletonType.list,
                              lines: 6,
                              padding: EdgeInsets.zero,
                            );
                          }
                          return Column(
                            children: [
                              _lastUpdated(
                                c,
                                widget.api,
                                _freshnessKeyFor(season),
                              ),
                              Expanded(
                                child: s.data!.isEmpty
                                    ? const Center(
                                        child: _Empty(
                                          label: 'Data pencetak gol belum tersedia.',
                                        ),
                                      )
                                    : ListView(
                                        children: s.data!
                                            .map(
                                              (scorer) => ListTile(
                                                leading: CircleAvatar(
                                                  backgroundColor:
                                                      TouchlineTheme.of(c)
                                                          .surfaceMuted,
                                                  child: Text(
                                                    '${scorer.position}',
                                                    style: TextStyle(
                                                      color: TouchlineTheme.of(
                                                        c,
                                                      ).accent,
                                                    ),
                                                  ),
                                                ),
                                                title: Text(scorer.name),
                                                subtitle: Row(
                                                  children: [
                                                    TeamLogo(
                                                      teamName: scorer.team,
                                                      crestUrl: scorer.crest,
                                                      size: 20,
                                                    ),
                                                    const SizedBox(width: 7),
                                                    Text(scorer.team),
                                                  ],
                                                ),
                                                trailing: Text(
                                                  '${scorer.goals} gol${scorer.assists == null ? '' : ' · ${scorer.assists} assist'}',
                                                  textAlign: TextAlign.right,
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ),
                              ),
                            ],
                          );
                        },
                      )
                    : const Center(
                        child: _Empty(
                          label: 'Top scorer memerlukan paket API yang mendukung endpoint scorers.',
                        ),
                      ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

class _PageTitle extends StatelessWidget {
  const _PageTitle({required this.kicker, required this.title});
  final String kicker, title;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
    child: Align(
      alignment: Alignment.centerLeft,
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
    ),
  );
}

class FavoriteToggle extends StatelessWidget {
  const FavoriteToggle({
    super.key,
    required this.store,
    required this.keyName,
    required this.tooltip,
    this.team,
  });
  final FavoriteStore store;
  final String keyName, tooltip;
  final Team? team;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final tokens = TouchlineTheme.of(context);
      final active = store.contains(keyName);
      return IconButton(
        tooltip: tooltip,
        onPressed: () =>
            team == null ? store.toggle(keyName) : store.toggleTeam(team!),
        icon: AnimatedSwitcher(
          duration: AppMotion.duration(context, AppMotion.favorite),
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(scale: animation, child: child),
          ),
          child: Icon(
            active ? Icons.favorite : Icons.favorite_outline,
            key: ValueKey(active),
            color: active ? tokens.error : tokens.contentMuted,
          ),
        ),
      );
    },
  );
}

class MatchDetailPage extends StatefulWidget {
  const MatchDetailPage({
    super.key,
    required this.api,
    required this.matchId,
    this.fixture,
  });
  final FootballApi api;
  final int matchId;
  final Match? fixture;

  @override
  State<MatchDetailPage> createState() => _MatchDetailPageState();
}

class _MatchDetailPageState extends State<MatchDetailPage>
    with WidgetsBindingObserver {
  late Future<Match> _matchFuture;
  Timer? _liveRefreshTimer;
  bool _appResumed = true;
  bool _refreshing = false;
  bool _liveMatch = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _matchFuture = _loadMatch();
  }

  @override
  void didUpdateWidget(covariant MatchDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.api != widget.api ||
        oldWidget.matchId != widget.matchId ||
        oldWidget.fixture?.sourceId != widget.fixture?.sourceId ||
        oldWidget.fixture?.source != widget.fixture?.source) {
      _liveRefreshTimer?.cancel();
      _matchFuture = _loadMatch();
    }
  }

  Future<Match> _loadMatch() => widget.fixture == null
      ? widget.api.matchDetails(widget.matchId)
      : widget.api.matchFor(widget.fixture!);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    if (!_appResumed) {
      _liveRefreshTimer?.cancel();
      _liveRefreshTimer = null;
    } else if (_liveMatch) {
      _refreshMatch();
    }
  }

  void _updateLiveRefresh(Match? match) {
    _liveMatch = match?.live == true;
    if (match?.live == true && _appResumed && _liveRefreshTimer == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_appResumed || _liveRefreshTimer != null) return;
        _liveRefreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
          _refreshMatch();
        });
      });
    } else if (match?.live != true) {
      _liveRefreshTimer?.cancel();
      _liveRefreshTimer = null;
    }
  }

  void _refreshMatch() {
    if (_refreshing) return;
    _refreshing = true;
    final request = widget.fixture == null
        ? widget.api.matchDetails(widget.matchId, refresh: true)
        : widget.api.refreshMatchFor(widget.fixture!);
    setState(() => _matchFuture = request);
    request.then(
      (_) {
        if (mounted) setState(() => _refreshing = false);
      },
      onError: (Object _, StackTrace _) {
        if (mounted) setState(() => _refreshing = false);
      },
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _liveRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('DETAIL PERTANDINGAN'),
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      actions: [
        IconButton(
          tooltip: 'Muat ulang detail',
          onPressed:
              _refreshing ||
                  (!widget.api.hasApiKey && !widget.api.hasLiga1Provider)
              ? null
              : _refreshMatch,
          icon: _refreshing
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh),
        ),
      ],
    ),
    body: FutureBuilder<Match>(
      future:
          widget.api.hasApiKey ||
              (widget.fixture?.source != null &&
                  widget.fixture?.source != 'football-data' &&
                  widget.api.hasLiga1Provider)
          ? _matchFuture
          : null,
      builder: (context, state) {
        if (!widget.api.hasApiKey &&
            (widget.fixture == null ||
                widget.fixture?.source == 'football-data')) {
          return Center(
            child: _error(context, widget.api.missingApiKeyFailure),
          );
        }
        if (!widget.api.hasApiKey && !widget.api.hasLiga1Provider) {
          return const Center(
            child: _Empty(
              label: 'Detail Liga 1 memerlukan API-Football atau SportMonks.',
            ),
          );
        }
        if (state.hasError) return Center(child: _error(context, state.error));
        if (!state.hasData) {
          return const SingleChildScrollView(
            child: FootballSkeleton(
              type: FootballSkeletonType.detail,
              padding: EdgeInsets.all(20),
            ),
          );
        }
        final match = state.data!;
        final jakarta = TouchlineTime.jakartaDate(match.utcDate);
        _updateLiveRefresh(match);
        final tokens = TouchlineTheme.of(context);
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              competitionDisplayName(match.competitionCode, match.competition),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: tokens.accentSecondary,
                fontFamily: TouchlineTypography.body,
                letterSpacing: 0,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 24),
            Hero(
              tag: 'match-${widget.matchId}',
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: tokens.surfaceRaised,
                  border: Border.all(color: tokens.border),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: _team(
                            match.home,
                            match.homeCrest,
                            labelColor: tokens.contentPrimary,
                          ),
                        ),
                        Text(
                          match.homeScore?.toString() ?? '–',
                          style: TextStyle(
                            color: tokens.contentPrimary,
                            fontFamily: TouchlineTypography.display,
                            fontSize: TouchlineTypography.scoreScale,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Text(
                          ' : ',
                          style: TextStyle(color: tokens.accent, fontSize: 26),
                        ),
                        Text(
                          match.awayScore?.toString() ?? '–',
                          style: TextStyle(
                            color: tokens.contentPrimary,
                            fontFamily: TouchlineTypography.display,
                            fontSize: TouchlineTypography.scoreScale,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        Expanded(
                          child: _team(
                            match.away,
                            match.awayCrest,
                            labelColor: tokens.contentPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),
                    Text(
                      match.statusLabel.toUpperCase(),
                      style: TextStyle(color: tokens.accent, letterSpacing: 0),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              '${jakarta.day.toString().padLeft(2, '0')}.${jakarta.month.toString().padLeft(2, '0')}.${jakarta.year} · ${jakarta.hour.toString().padLeft(2, '0')}:${jakarta.minute.toString().padLeft(2, '0')} WIB',
            ),
            _lastUpdated(context, widget.api, 'matches/${widget.matchId}'),
            if (match.matchday != null)
              ListTile(
                title: const Text('Pekan laga'),
                trailing: Text('${match.matchday}'),
              ),
            if (match.stage != null)
              ListTile(
                title: const Text('Tahap'),
                trailing: Text(
                  match.stage!.replaceAll('_', ' '),
                  textAlign: TextAlign.right,
                ),
              ),
            if (match.group != null)
              ListTile(
                title: const Text('Grup'),
                trailing: Text(
                  _displayGroup(match.group!),
                  textAlign: TextAlign.right,
                ),
              ),
            if (match.venue != null)
              ListTile(
                title: const Text('Stadion'),
                subtitle: Text(match.venue!),
              ),
            const Divider(),
            const Text(
              'Timeline',
              style: TextStyle(
                fontFamily: TouchlineTypography.display,
                letterSpacing: 0,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (match.events.isEmpty)
              _Empty(
                label: match.eventsWarning ?? 'Detail gol, kartu, atau pergantian belum disediakan oleh API untuk pertandingan ini.',
              )
            else
              ...match.events.map((event) {
                final isGoal = event.type == 'goal';
                final isBooking = event.type == 'booking';
                final cardColor = switch (event.card) {
                  'YELLOW' => tokens.warning,
                  'RED' || 'YELLOW_RED' => tokens.error,
                  _ => tokens.accentSecondary,
                };
                final cardLabel = switch (event.card) {
                  'YELLOW' => 'Kartu kuning',
                  'RED' => 'Kartu merah',
                  'YELLOW_RED' => 'Kartu kuning kedua',
                  _ => 'Kartu',
                };
                final title = switch (event.type) {
                  'goal' => event.player ?? 'Gol',
                  'booking' =>
                    '$cardLabel${event.player == null ? '' : ' · ${event.player}'}',
                  'substitution' =>
                    '${event.playerOut ?? 'Pemain keluar'} → ${event.playerIn ?? 'Pemain masuk'}',
                  _ => 'Peristiwa pertandingan',
                };
                final details = <String>[
                  if (event.assist != null) 'Asis: ${event.assist}',
                  if (event.team != null) event.team!,
                ];
                return ListTile(
                  leading: isBooking
                      ? Icon(Icons.square, color: cardColor, size: 19)
                      : Icon(
                          isGoal ? Icons.sports_soccer : Icons.swap_horiz,
                          color: isGoal
                              ? tokens.success
                              : tokens.accentSecondary,
                        ),
                  title: Text(title),
                  subtitle: details.isEmpty ? null : Text(details.join(' · ')),
                  trailing: Text(event.minuteLabel),
                );
              }),
            Text(switch (match.source) {
              'api-football' => 'Sumber data: API-Football',
              'sportmonks' => 'Sumber data: SportMonks',
              _ => 'Sumber data: football-data.org',
            }, style: TextStyle(fontSize: 11, color: tokens.contentSecondary)),
          ],
        );
      },
    ),
  );
}

class TeamDetailSheet extends StatelessWidget {
  const TeamDetailSheet({super.key, required this.team});
  final Team team;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TeamLogo(teamName: team.name, crestUrl: team.crest),
          const SizedBox(height: 10),
          Text(
            team.name,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          if (team.shortName != null)
            ListTile(
              title: const Text('Nama singkat'),
              trailing: Text(team.shortName!),
            ),
          if (team.tla != null)
            ListTile(title: const Text('TLA'), trailing: Text(team.tla!)),
          if (team.country != null)
            ListTile(
              title: const Text('Negara'),
              trailing: Text(team.country!),
            ),
          if (team.founded != null)
            ListTile(
              title: const Text('Berdiri'),
              trailing: Text('${team.founded}'),
            ),
          if (team.venue != null)
            ListTile(title: const Text('Stadion'), trailing: Text(team.venue!)),
          if (team.website != null)
            ListTile(
              title: const Text('Website'),
              subtitle: Text(team.website!),
            ),
        ],
      ),
    ),
  );
}

class _FavoriteSummary extends StatelessWidget {
  const _FavoriteSummary({required this.store, required this.onOpen});
  final FavoriteStore store;
  final VoidCallback onOpen;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final tokens = TouchlineTheme.of(context);
      final comps = competitions
          .where((item) => store.contains('competition:${item.code}'))
          .take(2)
          .map((item) => item.name);
      final clubs = store.teams
          .take(2)
          .map((team) => team.tla ?? team.shortName ?? team.name);
      final labels = [...clubs, ...comps].toList();
      return PressMotion(
        onTap: onOpen,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: tokens.border, width: 1)),
          ),
          child: Row(
            children: [
              Icon(Icons.bookmark_outline, color: tokens.accentSecondary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  labels.isEmpty
                      ? 'Pilih klub dan kompetisi untuk mengikuti'
                      : labels.join('   /   '),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.arrow_forward, size: 18),
            ],
          ),
        ),
      );
    },
  );
}

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key, required this.api, required this.store});
  final FootballApi api;
  final FavoriteStore store;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      final tokens = TouchlineTheme.of(context);
      final today = TouchlineTime.todayInJakarta();
      final codes = store.keys
          .where((key) => key.startsWith('competition:'))
          .map((key) => key.substring(12))
          .toSet();
      if (!store.ready) {
        return const FootballSkeleton(
          type: FootballSkeletonType.page,
          padding: EdgeInsets.all(20),
        );
      }
      if (codes.isEmpty && store.teams.isEmpty) {
        return Column(
          children: [
            _PageTitle(kicker: 'Ikuti klub dan kompetisi', title: 'Favorit'),
            Spacer(),
            Icon(
              Icons.bookmark_outline,
              size: 52,
              color: tokens.accentSecondary,
            ),
            const _Empty(
              label: 'Simpan klub dan kompetisi untuk membangun halamanmu.',
            ),
            Spacer(),
          ],
        );
      }
      return ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const _PageTitle(
            kicker: 'Ikuti klub dan kompetisi',
            title: 'Favorit',
          ),
          if (codes.isNotEmpty)
            Text(
              'Kompetisi',
              style: TextStyle(
                color: tokens.accentSecondary,
                fontWeight: FontWeight.bold,
                letterSpacing: 0,
              ),
            ),
          ...competitions
              .where((item) => codes.contains(item.code))
              .map(
                (item) => ListTile(
                  leading: CircleAvatar(
                    backgroundColor: tokens.surfaceMuted,
                    child: Icon(
                      Icons.emoji_events,
                      color: tokens.accentSecondary,
                    ),
                  ),
                  title: Text(item.name),
                  trailing: IconButton(
                    onPressed: () => store.toggle('competition:${item.code}'),
                    icon: Icon(Icons.star, color: tokens.accent),
                  ),
                ),
              ),
          if (store.teams.isNotEmpty)
            Text(
              'Klub',
              style: TextStyle(
                color: tokens.accentSecondary,
                fontWeight: FontWeight.bold,
                letterSpacing: 0,
              ),
            ),
          ...store.teams.map(
            (team) => ListTile(
              leading: TeamLogo(teamName: team.name, crestUrl: team.crest),
              title: Text(team.name),
              trailing: IconButton(
                onPressed: () => store.toggleTeam(team),
                icon: Icon(Icons.favorite, color: tokens.error),
              ),
            ),
          ),
          if (store.teams.isNotEmpty)
            Text(
              'Pertandingan klub favorit',
              style: TextStyle(
                color: tokens.accentSecondary,
                fontWeight: FontWeight.bold,
                letterSpacing: 0,
              ),
            ),
          if (store.teams.isNotEmpty)
            FutureBuilder<List<CompetitionMatches>>(
              future: !api.hasApiKey
                  ? null
                  : api.matchesForCompetitions(
                      competitions.map((competition) => competition.code),
                      date: today,
                    ),
              builder: (context, state) => !api.hasApiKey
                  ? _error(context, api.missingApiKeyFailure)
                  : state.connectionState == ConnectionState.waiting
                  ? const FootballSkeleton(
                      type: FootballSkeletonType.matches,
                      lines: 2,
                      padding: EdgeInsets.zero,
                    )
                  : state.hasError
                  ? _error(context, state.error)
                  : !state.hasData
                  ? const FootballSkeleton(
                      type: FootballSkeletonType.matches,
                      lines: 2,
                      padding: EdgeInsets.zero,
                    )
                  : state.data!.every((group) => group.error != null)
                  ? _error(context, state.data!.first.error)
                  : state.data!
                        .expand((group) => group.matches)
                        .where(
                          (match) => store.teams.any(
                            (team) =>
                                match.home == team.name ||
                                match.away == team.name,
                          ),
                        )
                        .isEmpty
                  ? const _Empty(
                      label: 'Tidak ada jadwal hari ini untuk klub favorit.',
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (state.data!.any((group) => group.error != null))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'Sebagian jadwal gagal dimuat dari API.',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        for (final group in state.data!)
                          _lastUpdated(
                            context,
                            api,
                            api.matchesKey(group.code, date: today),
                          ),
                        ...state.data!
                            .expand((group) => group.matches)
                            .where(
                              (match) => store.teams.any(
                                (team) =>
                                    match.home == team.name ||
                                    match.away == team.name,
                              ),
                            )
                            .map(
                              (match) => MatchRow(
                                match: match,
                                onTap: () =>
                                    _openMatchFixture(context, api, match),
                              ),
                            ),
                      ],
                    ),
            ),
        ],
      );
    },
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.onTheme,
    required this.mode,
    required this.onClearCache,
    required this.account,
    required this.onAccount,
  });
  final ValueChanged<ThemeMode> onTheme;
  final ThemeMode mode;
  final Future<void> Function() onClearCache;
  final AccountController account;
  final VoidCallback onAccount;
  @override
  Widget build(BuildContext context) {
    final tokens = TouchlineTheme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        const _PageTitle(kicker: 'Akun dan preferensi', title: 'Pengaturan'),
        const SizedBox(height: 12),
        AnimatedBuilder(
          animation: account,
          builder: (context, _) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.account_circle_outlined),
            title: const Text('Akun TOUCHLINE'),
            subtitle: Text(
              account.email ??
                  (account.isConfigured
                      ? 'Tamu · data favorit lokal'
                      : 'Tamu · login Firebase belum dikonfigurasi'),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: onAccount,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Tema',
          style: TextStyle(
            color: tokens.accentSecondary,
            letterSpacing: 0,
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
            selected: {mode},
            onSelectionChanged: (value) => onTheme(value.first),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Data dan privasi',
          style: TextStyle(
            color: tokens.accentSecondary,
            letterSpacing: 0,
            fontWeight: FontWeight.w700,
          ),
        ),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Sumber data'),
          subtitle: Text(
            'Data provided by football-data.org · Pembaruan tunduk pada paket API',
          ),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Cache lokal'),
          subtitle: const Text(
            'Fixtures 15 menit · klasemen 45 menit · klub 24 jam',
          ),
          trailing: const Icon(Icons.storage_outlined),
          onTap: () async {
            await onClearCache();
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Cache lokal dibersihkan')),
              );
            }
          },
        ),
        const Divider(height: 32),
        Text(
          'Tentang',
          style: TextStyle(
            color: tokens.accentSecondary,
            letterSpacing: 0,
            fontWeight: FontWeight.w700,
          ),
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
