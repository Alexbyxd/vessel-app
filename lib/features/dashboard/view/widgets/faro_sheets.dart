import 'package:flutter/material.dart';
import 'package:ming_cute_icons/ming_cute_icons.dart';
import 'package:vessel_app/database/database.dart';
import 'package:vessel_app/features/dashboard/view/widgets/faro_ui.dart';
import 'package:vessel_app/features/dashboard/viewmodel/dashboard_vm.dart';
import 'package:vessel_app/shared/ui/faro_tokens.dart';

/// Bottom sheets de detalle de Inicio, re-estilizados con tokens Faro.
class FaroDetailSheets {
  const FaroDetailSheets._();

  static const Key sheetKey = ValueKey<String>('FaroDetailSheet');

  static Future<void> showHarmony(
    BuildContext context,
    DashboardState state,
  ) {
    return _show(
      context,
      'Faro de Paz Mental',
      _HarmonySheet(state: state),
    );
  }

  static Future<void> showFinance(
    BuildContext context,
    DashboardState state,
  ) {
    return _show(
      context,
      'Detalle de Finanzas',
      _FinanceSheet(state: state),
    );
  }

  static Future<void> showFocus(
    BuildContext context,
    DashboardState state,
  ) {
    return _show(
      context,
      'Faro de Concentración',
      _FocusSheet(state: state),
    );
  }

  static Future<void> showMood(
    BuildContext context,
    DashboardState state,
  ) {
    return _show(
      context,
      'Diario de Ánimo',
      _MoodSheet(state: state),
    );
  }

  static Future<void> showActivities(
    BuildContext context,
    DashboardState state,
  ) {
    return _show(
      context,
      'Agenda y Actividades',
      _ActivitiesSheet(state: state),
    );
  }

  static Future<void> _show(
    BuildContext context,
    String title,
    Widget content,
  ) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: FaroColors.paper.withValues(alpha: 0),
      builder: (sheetContext) {
        final maxHeight = MediaQuery.sizeOf(sheetContext).height * 0.74;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Container(
            key: sheetKey,
            clipBehavior: Clip.antiAlias,
            decoration: const BoxDecoration(
              color: FaroColors.paper,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(FaroRadii.xl),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.only(top: 10, bottom: 6),
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: FaroColors.hairline,
                        borderRadius: BorderRadius.circular(FaroRadii.full),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        title,
                        style: FaroText.headlineCard.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: FaroColors.ink,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                      child: content,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.tiles});

  final List<_StatData> tiles;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: <Widget>[
            for (final tile in tiles)
              SizedBox(
                width: itemWidth,
                child: _StatTile(data: tile),
              ),
          ],
        );
      },
    );
  }
}

class _StatData {
  const _StatData(this.label, this.value);

  final String label;
  final String value;
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.data});

  final _StatData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: FaroColors.surface,
        borderRadius: BorderRadius.circular(FaroRadii.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            data.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FaroText.bodySm.copyWith(
              fontWeight: FontWeight.w700,
              color: FaroColors.muted,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            data.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: FaroText.bodyMd.copyWith(
              fontWeight: FontWeight.w800,
              color: FaroColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetSectionTitle extends StatelessWidget {
  const _SheetSectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        title,
        style: FaroText.titleSection.copyWith(color: FaroColors.ink),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: FaroColors.surface,
        borderRadius: BorderRadius.circular(FaroRadii.lg),
        border: Border.all(color: FaroColors.hairline),
      ),
      child: child,
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return _InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            title,
            style: FaroText.bodyMd.copyWith(
              fontWeight: FontWeight.w800,
              color: FaroColors.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: FaroText.bodySm.copyWith(color: FaroColors.muted),
          ),
        ],
      ),
    );
  }
}

class _HarmonySheet extends StatelessWidget {
  const _HarmonySheet({required this.state});

  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final score = state.pazMentalScore.round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text(
              '$score%',
              style: FaroText.headlineXl.copyWith(color: FaroColors.ink),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Container(
                height: 24,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: FaroColors.mint,
                  borderRadius: BorderRadius.circular(FaroRadii.full),
                ),
                child: Text(
                  faroScoreStatus(state.pazMentalScore),
                  style: FaroText.bodySm.copyWith(
                    fontWeight: FontWeight.w800,
                    color: FaroColors.mintInk,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const _SheetSectionTitle('Nivel de Armonía'),
        Text(
          faroScoreDescription(state.pazMentalScore),
          style: FaroText.bodyMd.copyWith(color: FaroColors.muted),
        ),
        const SizedBox(height: 14),
        _StatGrid(
          tiles: <_StatData>[
            _StatData('Gastos del Mes', faroFormatBs(state.monthlySpending)),
            _StatData(
              'Sesiones de Hoy',
              '${state.activeFocusSessionsCount}',
            ),
            _StatData(
              'Actividades Completadas',
              '${state.completedActivitiesCount} de ${state.todayActivitiesCount}',
            ),
            _StatData('Estado de Ánimo', faroMoodLabel(state.latestMood)),
          ],
        ),
      ],
    );
  }
}

class _FinanceSheet extends StatelessWidget {
  const _FinanceSheet({required this.state});

  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _StatGrid(
          tiles: <_StatData>[
            _StatData('Gastos de Hoy', faroFormatBs(state.todaySpending)),
            _StatData('Gastos del Mes', faroFormatBs(state.monthlySpending)),
            _StatData(
              'Límite Mensual',
              state.monthlyBudgetLimit > 0
                  ? faroFormatBs(state.monthlyBudgetLimit)
                  : 'Sin límite',
            ),
            _StatData(
              'Transacciones Hoy',
              '${state.todayTransactions.length}',
            ),
          ],
        ),
        const _SheetSectionTitle('Movimientos de hoy'),
        if (state.todayTransactions.isEmpty)
          const _EmptyNote(
            title: 'Sin gastos registrados hoy',
            subtitle: 'Tus finanzas se mantienen en orden.',
          )
        else
          Column(
            children: <Widget>[
              for (var i = 0; i < state.todayTransactions.length; i++) ...<Widget>[
                _TransactionRow(transaction: state.todayTransactions[i]),
                if (i != state.todayTransactions.length - 1)
                  const SizedBox(height: 8),
              ],
            ],
          ),
      ],
    );
  }
}

class _TransactionRow extends StatelessWidget {
  const _TransactionRow({required this.transaction});

  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final isExpense = transaction.type == 'expense';
    final description = transaction.description?.trim() ?? '';
    final title = description.isNotEmpty
        ? description
        : (isExpense ? 'Gasto' : 'Ingreso');
    final method =
        transaction.paymentMethod == 'card' ? 'Tarjeta' : 'Efectivo';
    return _InfoCard(
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isExpense ? FaroColors.peach : FaroColors.mint,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                isExpense
                    ? MingCuteIcons.mgc_card_pay_line
                    : MingCuteIcons.mgc_coin_line,
                size: 18,
                color: FaroColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: FaroText.bodyMd.copyWith(
                    fontWeight: FontWeight.w800,
                    color: FaroColors.ink,
                  ),
                ),
                Text(
                  'Método: $method',
                  style: FaroText.bodySm.copyWith(color: FaroColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${isExpense ? '−' : '+'} ${faroFormatBs(transaction.amount)}',
            style: FaroText.bodyMd.copyWith(
              fontWeight: FontWeight.w800,
              color: isExpense ? FaroColors.pinkInk : FaroColors.mintInk,
            ),
          ),
        ],
      ),
    );
  }
}

class _FocusSheet extends StatelessWidget {
  const _FocusSheet({required this.state});

  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final successRate = state.activeFocusSessionsCount > 0
        ? ((state.completedFocusSessionsCount /
                    state.activeFocusSessionsCount) *
                100)
            .round()
        : 100;
    final lastSession = state.lastSession;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _StatGrid(
          tiles: <_StatData>[
            _StatData('Sesiones de Hoy', '${state.activeFocusSessionsCount}'),
            _StatData('Completadas', '${state.completedFocusSessionsCount}'),
            _StatData(
              'Tiempo Enfocado',
              '${state.totalFocusMinutesToday} min',
            ),
            _StatData('Tasa de Éxito', '$successRate%'),
          ],
        ),
        const _SheetSectionTitle('Última sesión registrada'),
        if (lastSession != null)
          _InfoCard(
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: lastSession.wasCompleted
                        ? FaroColors.mint
                        : FaroColors.pinkSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Icon(
                      lastSession.wasCompleted
                          ? MingCuteIcons.mgc_check_circle_fill
                          : MingCuteIcons.mgc_pause_circle_line,
                      size: 20,
                      color: lastSession.wasCompleted
                          ? FaroColors.mintInk
                          : FaroColors.pinkInk,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        lastSession.wasCompleted
                            ? 'Sesión Completada'
                            : 'Sesión Interrumpida',
                        style: FaroText.bodyMd.copyWith(
                          fontWeight: FontWeight.w800,
                          color: FaroColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Duración: ${lastSession.actualDurationSecs ~/ 60} min (Plan: ${lastSession.plannedDurationSecs ~/ 60} min)',
                        style: FaroText.bodySm.copyWith(
                          color: FaroColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        else
          const _EmptyNote(
            title: '¡Momento de encender el faro!',
            subtitle:
                'Iniciá un bloque de concentración para potenciar tu día.',
          ),
      ],
    );
  }
}

class _MoodSheet extends StatelessWidget {
  const _MoodSheet({required this.state});

  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final entry = state.latestDiaryEntry;
    final moodLabel = faroMoodLabel(state.latestMood);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _StatGrid(
          tiles: <_StatData>[
            _StatData('Ánimo Actual', moodLabel),
            _StatData('Entradas del Mes', '${state.monthlyDiaryCount}'),
            _StatData(
              'Registro de Hoy',
              entry != null ? 'Completado' : 'Pendiente',
            ),
            _StatData(
              'Bienestar Faro',
              '${state.pazMentalScore.round()}%',
            ),
          ],
        ),
        const _SheetSectionTitle('Última nota en la bitácora'),
        if (entry != null)
          _InfoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        entry.title.isNotEmpty ? entry.title : 'Sin título',
                        style: FaroText.bodyMd.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: FaroColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: faroMoodTagBackground(entry.mood),
                        borderRadius: BorderRadius.circular(FaroRadii.full),
                      ),
                      child: Text(
                        faroMoodLabel(entry.mood),
                        style: FaroText.bodySm.copyWith(
                          fontWeight: FontWeight.w800,
                          color: faroMoodTagInk(entry.mood),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  entry.content,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: FaroText.bodyMd.copyWith(
                    color: FaroColors.ink,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          )
        else
          const _EmptyNote(
            title: 'Aún no registraste tu día',
            subtitle:
                'Escribir en el diario aclara tus ideas y relaja la mente.',
          ),
      ],
    );
  }
}

class _ActivitiesSheet extends StatelessWidget {
  const _ActivitiesSheet({required this.state});

  final DashboardState state;

  @override
  Widget build(BuildContext context) {
    final total = state.todayActivitiesCount;
    final completed = state.completedActivitiesCount;
    final pending = total - completed;
    final progress = total > 0 ? completed / total : 0.0;
    final pct = (progress * 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Progreso de Hoy',
                    style: FaroText.bodyMd.copyWith(
                      fontWeight: FontWeight.w800,
                      color: FaroColors.ink,
                    ),
                  ),
                  Text(
                    '$pct% completado',
                    style: FaroText.bodySm.copyWith(
                      fontWeight: FontWeight.w800,
                      color: FaroColors.orangeDeep,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 8,
                  color: FaroColors.surfaceContainer,
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: progress.clamp(0.0, 1.0),
                    child: Container(
                      height: 8,
                      color: FaroColors.orangeDeep,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _StatGrid(
          tiles: <_StatData>[
            _StatData('Agendadas', '$total'),
            _StatData('Completadas', '$completed'),
            _StatData('Pendientes', '$pending'),
          ],
        ),
        const _SheetSectionTitle('Lista de Actividades'),
        if (state.todayActivities.isEmpty)
          const _EmptyNote(
            title: 'Sin actividades agendadas hoy',
            subtitle: 'Disfrutá de un día libre o planificá nuevas tareas.',
          )
        else
          Column(
            children: <Widget>[
              for (var i = 0; i < state.todayActivities.length; i++) ...<Widget>[
                _ActivityDetailRow(activity: state.todayActivities[i]),
                if (i != state.todayActivities.length - 1)
                  const SizedBox(height: 8),
              ],
            ],
          ),
      ],
    );
  }
}

class _ActivityDetailRow extends StatelessWidget {
  const _ActivityDetailRow({required this.activity});

  final Activity activity;

  @override
  Widget build(BuildContext context) {
    final time = activity.activityTime;
    final timeLabel =
        '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
    final hasLocation =
        activity.location != null && activity.location!.isNotEmpty;
    return _InfoCard(
      child: Row(
        children: <Widget>[
          Icon(
            activity.isCompleted
                ? MingCuteIcons.mgc_check_circle_fill
                : MingCuteIcons.mgc_time_line,
            color:
                activity.isCompleted ? FaroColors.mintDeep : FaroColors.orangeDeep,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  activity.title,
                  style: FaroText.bodyMd.copyWith(
                    fontWeight: FontWeight.w800,
                    color: activity.isCompleted
                        ? FaroColors.mintInk
                        : FaroColors.ink,
                  ),
                ),
                if (hasLocation)
                  Text(
                    'Lugar: ${activity.location}',
                    style: FaroText.bodySm.copyWith(color: FaroColors.muted),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            timeLabel,
            style: FaroText.bodySm.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: FaroColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
