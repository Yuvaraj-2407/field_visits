import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/notifications/notification_service.dart';
import '../../../../core/responsive/responsive.dart';
import '../../../../core/routing/app_router.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/date_utils.dart';
import '../../../../core/widgets/app_logo.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/empty_state_view.dart';
import '../../../../core/widgets/fade_slide_in.dart';
import '../../../../core/widgets/spinning_icon.dart';
import '../../domain/entities/visit.dart';
import '../../domain/usecases/visit_usecases.dart';
import '../bloc/visits_bloc.dart';
import '../widgets/offline_banner.dart';
import '../widgets/sync_summary_card.dart';
import '../widgets/visit_card.dart';
import '../widgets/visit_form_panel.dart';

/// Screen 1: today's visits, then every earlier day.
///
/// * Phones (compact): list + "Log visit" button that opens the form screen.
/// * Tablets (medium): same, with the content centred at a readable width.
/// * Desktop / web / large tablets (expanded): two panes, with the list on
///   the left and the form always open on the right.
class VisitsPage extends StatelessWidget {
  const VisitsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<VisitsBloc>()
        ..add(const VisitsSubscriptionRequested())
        ..add(const ConnectivitySubscriptionRequested()),
      child: const VisitsView(),
    );
  }
}

class VisitsView extends StatefulWidget {
  const VisitsView({super.key});

  @override
  State<VisitsView> createState() => _VisitsViewState();
}

class _VisitsViewState extends State<VisitsView> {
  /// Visit open in the side panel (wide screens). Null = new visit.
  Visit? _editing;

  /// Bumped after each save so the side panel starts fresh.
  int _panelVersion = 0;

  /// True while the form screen is open on phones.
  bool _formOpen = false;

  final _notifications = sl<NotificationService>();

  @override
  void initState() {
    super.initState();
    _notifications.tapped.addListener(_onNotificationTapped);
    // The tap that started the app came in before this screen existed.
    WidgetsBinding.instance.addPostFrameCallback((_) => _onNotificationTapped());
  }

  @override
  void dispose() {
    _notifications.tapped.removeListener(_onNotificationTapped);
    super.dispose();
  }

  void _onNotificationTapped() {
    final target = _notifications.tapped.value;
    if (target == null || !mounted) return;
    _notifications.tapped.value = null;
    // Never throw away a visit the user is in the middle of writing.
    if (_formOpen) return;
    // Close anything on top (e.g. Settings) to get back to this screen.
    final page = ModalRoute.of(context);
    Navigator.of(context).popUntil((route) => route == page || route.isFirst);
    switch (target) {
      case NotificationTarget.logVisit:
        _openForm();
      case NotificationTarget.visits:
        context.read<VisitsBloc>().add(const VisitsSyncRequested());
    }
  }

  Future<void> _openForm({Visit? visit}) async {
    if (context.isExpanded) {
      setState(() => _editing = visit);
      return;
    }
    _formOpen = true;
    final saved = await Navigator.of(context).pushNamed<bool>(
      AppRoutes.visitForm,
      arguments: visit,
    );
    _formOpen = false;
    if (saved == true && mounted) _showSaved(wasEdit: visit != null);
  }

  void _onPanelSaved(bool wasEdit) {
    setState(() {
      _editing = null;
      _panelVersion++;
    });
    _showSaved(wasEdit: wasEdit);
  }

  void _showSaved({required bool wasEdit}) => context.showAppSnackBar(
        wasEdit ? context.l10n.visitUpdated : context.l10n.visitSaved,
        icon: Icons.check_circle_rounded,
      );

  void _delete(Visit visit) {
    final bloc = context.read<VisitsBloc>()..add(VisitDeleted(visit));
    if (_editing?.id == visit.id) {
      setState(() {
        _editing = null;
        _panelVersion++;
      });
    }
    context.showAppSnackBar(
      context.l10n.visitDeleted,
      icon: Icons.delete_outline_rounded,
      actionLabel: context.l10n.undo,
      onAction: () => bloc.add(const VisitDeletionUndone()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final expanded = context.isExpanded;

    final list = _VisitsScrollView(
      selectedId: expanded ? _editing?.id : null,
      bottomSpace: expanded ? AppSpacing.lg : 96, // room for the FAB on phones
      onEdit: (visit) => _openForm(visit: visit),
      onDelete: _delete,
    );

    return BlocListener<VisitsBloc, VisitsState>(
      listenWhen: (prev, curr) =>
          curr.errorMessage != null && prev.errorMessage != curr.errorMessage,
      // Technical details stay in the state/logs; the user sees plain language.
      listener: (context, _) => context.showAppSnackBar(
        context.l10n.genericError,
        icon: Icons.error_outline_rounded,
      ),
      child: expanded
          ? Scaffold(
              body: Row(
                children: [
                  Expanded(child: list),
                  const VerticalDivider(width: 1),
                  SizedBox(
                    width: Breakpoints.sidePanelWidth,
                    child: AnimatedSwitcher(
                      duration: AppDurations.medium,
                      child: VisitFormPanel(
                        key: ValueKey('panel-${_editing?.id ?? 'new'}-$_panelVersion'),
                        visit: _editing,
                        onSaved: _onPanelSaved,
                        onCancelEdit: () => setState(() => _editing = null),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : Scaffold(
              body: list,
              floatingActionButton: FloatingActionButton.extended(
                onPressed: () => _openForm(),
                icon: const Icon(Icons.add_rounded),
                label: Text(context.l10n.logVisit),
              ),
            ),
    );
  }
}

class _VisitsScrollView extends StatelessWidget {
  const _VisitsScrollView({
    required this.selectedId,
    required this.bottomSpace,
    required this.onEdit,
    required this.onDelete,
  });

  final String? selectedId;
  final double bottomSpace;
  final ValueChanged<Visit> onEdit;
  final ValueChanged<Visit> onDelete;

  Future<void> _refresh(BuildContext context) async {
    final bloc = context.read<VisitsBloc>()..add(const VisitsSyncRequested());
    await bloc.stream.firstWhere((s) => !s.isSyncing);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // Keeps content at a readable width, centred, on any screen.
        final side = contentHorizontalPadding(constraints.maxWidth);
        return RefreshIndicator(
          onRefresh: () => _refresh(context),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const _VisitsAppBar(),
              SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: side),
                sliver: const SliverToBoxAdapter(child: _VisitsHeader()),
              ),
              _VisitsContent(
                padding: EdgeInsets.fromLTRB(side, 0, side, bottomSpace),
                selectedId: selectedId,
                onEdit: onEdit,
                onDelete: onDelete,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _VisitsAppBar extends StatelessWidget {
  const _VisitsAppBar();

  @override
  Widget build(BuildContext context) {
    final actions = [
      BlocSelector<VisitsBloc, VisitsState, bool>(
        selector: (state) => state.showSyncActivity,
        builder: (context, syncing) => IconButton(
          tooltip: context.l10n.syncNow,
          onPressed: syncing
              ? null
              : () => context.read<VisitsBloc>().add(const VisitsSyncRequested()),
          icon: SpinningIcon(icon: Icons.sync_rounded, spinning: syncing),
        ),
      ),
      IconButton(
        tooltip: context.l10n.settings,
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.settings),
        icon: const Icon(Icons.settings_outlined),
      ),
      AppSpacing.gapXs,
    ];
    final title = Text(context.l10n.todaysVisits);

    // Phones: a regular pinned bar, so the list gets the screen space.
    // Tablets / desktop: a medium collapsing title, which suits the extra room.
    return context.isCompact
        ? SliverAppBar(
            pinned: true,
            title: title,
            actions: actions,
            titleTextStyle: context.textStyles.titleLarge,
          )
        : SliverAppBar.medium(title: title, actions: actions);
  }
}

class _VisitsHeader extends StatelessWidget {
  const _VisitsHeader();

  static String _greeting(AppLocalizations l10n, int hour) {
    if (hour < 12) return l10n.goodMorning;
    if (hour < 17) return l10n.goodAfternoon;
    return l10n.goodEvening;
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VisitsBloc, VisitsState>(
      buildWhen: (prev, curr) =>
          prev.isOnline != curr.isOnline ||
          prev.visits.length != curr.visits.length ||
          prev.syncedCount != curr.syncedCount ||
          prev.waitingCount != curr.waitingCount,
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _greeting(context.l10n, DateTime.now().hour),
              style: context.textStyles.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              MaterialLocalizations.of(context).formatFullDate(DateTime.now()),
              style: context.textStyles.bodyMedium?.copyWith(
                color: context.colors.onSurfaceVariant,
              ),
            ),
            AppSpacing.gapSm,
            OfflineBanner(isOffline: !state.isOnline),
            if (state.visits.isNotEmpty || state.waitingCount > 0) ...[
              FadeSlideIn(
                child: SyncSummaryCard(
                  total: state.visits.length,
                  synced: state.syncedCount,
                  waiting: state.waitingCount,
                ),
              ),
              AppSpacing.gapMd,
            ],
          ],
        );
      },
    );
  }
}

class _VisitsContent extends StatelessWidget {
  const _VisitsContent({
    required this.padding,
    required this.selectedId,
    required this.onEdit,
    required this.onDelete,
  });

  final EdgeInsets padding;
  final String? selectedId;
  final ValueChanged<Visit> onEdit;
  final ValueChanged<Visit> onDelete;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VisitsBloc, VisitsState>(
      builder: (context, state) {
        switch (state.status) {
          case VisitsStatus.initial:
          case VisitsStatus.loading:
            return const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            );
          case VisitsStatus.failure:
            return SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: EmptyStateView(
                  icon: Icons.error_outline_rounded,
                  title: context.l10n.loadFailedTitle,
                  message: context.l10n.loadFailedMessage,
                ),
              ),
            );
          case VisitsStatus.success:
            if (state.history.isEmpty) {
              return SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: EmptyStateView(
                    icon: Icons.storefront_outlined,
                    illustration: AppLogo(size: context.scaled(96)),
                    title: context.l10n.noVisitsTitle,
                    message: context.isExpanded
                        ? context.l10n.noVisitsMessageWide
                        : context.l10n.noVisitsMessage,
                  ),
                ),
              );
            }
            final history = state.history;
            return SliverPadding(
              padding: padding,
              sliver: SliverMainAxisGroup(
                slivers: [
                  if (history.today.isEmpty)
                    SliverToBoxAdapter(
                      child: _NoVisitsToday(text: context.l10n.noVisitsTitle),
                    )
                  else
                    _list(history.today),
                  for (final day in history.pastDays) ...[
                    SliverToBoxAdapter(child: _DayHeader(day.date)),
                    _list(day.visits),
                  ],
                ],
              ),
            );
        }
      },
    );
  }

  Widget _list(List<Visit> visits) => SliverList.separated(
        itemCount: visits.length,
        separatorBuilder: (_, __) => AppSpacing.gapSm,
        itemBuilder: (context, index) {
          final visit = visits[index];
          return FadeSlideIn(
            key: ValueKey('fade-${visit.id}'),
            index: index,
            child: _DismissibleVisit(
              visit: visit,
              isSelected: visit.id == selectedId,
              onTap: () => onEdit(visit),
              onDelete: () => onDelete(visit),
            ),
          );
        },
      );
}

class _DayHeader extends StatelessWidget {
  const _DayHeader(this.date);

  final DateTime date;

  String _label(BuildContext context) {
    final now = DateTime.now();
    if (AppDateUtils.isSameDay(date, DateTime(now.year, now.month, now.day - 1))) {
      return context.l10n.yesterday;
    }
    final material = MaterialLocalizations.of(context);
    return date.year == now.year
        ? material.formatMediumDate(date)
        : material.formatFullDate(date);
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.xs),
        child: Semantics(
          header: true,
          child: Text(_label(context), style: context.textStyles.titleMedium),
        ),
      );
}

/// A quiet line instead of the full empty screen when earlier visits follow.
class _NoVisitsToday extends StatelessWidget {
  const _NoVisitsToday({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        child: Text(
          text,
          style: context.textStyles.bodyLarge?.copyWith(
            color: context.colors.onSurfaceVariant,
          ),
        ),
      );
}

/// Swipe left to delete (touch, mouse and trackpad), or use the card menu.
class _DismissibleVisit extends StatelessWidget {
  const _DismissibleVisit({
    required this.visit,
    required this.isSelected,
    required this.onTap,
    required this.onDelete,
  });

  final Visit visit;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey(visit.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        decoration: BoxDecoration(
          color: AppColors.danger,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: VisitCard(
        visit: visit,
        loadPhoto: sl<GetVisitPhoto>().call,
        isSelected: isSelected,
        onTap: onTap,
        onDelete: onDelete,
      ),
    );
  }
}
