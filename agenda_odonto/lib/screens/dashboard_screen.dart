import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/appointment.dart';
import '../state/app_state.dart';
import '../utils/time_utils.dart';
import '../widgets/appointment_tile.dart';
import '../widgets/common.dart';
import '../widgets/conflict_banner.dart';
import 'agenda/appointment_form_screen.dart';
import 'agenda/appointment_detail_screen.dart';

/// Visao do dia: o que vem agora, em qual clinica, e como esta o mes.
class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenAgenda});

  final VoidCallback onOpenAgenda;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final now = DateTime.now();
    final today = dayStart(now);

    final todayAppointments = state.appointmentsOnDay(today);
    final active =
        todayAppointments.where((a) => a.status.occupiesSlot).toList();
    final clinicsToday = state.clinicsOnDay(today);
    final conflicts = state.conflictsOnDay(today);
    final summary = state.summaryForMonth(now);
    final next = state.nextAppointment(now);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agenda Odonto'),
        actions: <Widget>[
          PopupMenuButton<String>(
            onSelected: (value) => _onMenu(context, value),
            itemBuilder: (context) => <PopupMenuEntry<String>>[
              const PopupMenuItem<String>(
                value: 'sample',
                child: Text('Carregar dados de exemplo'),
              ),
              const PopupMenuItem<String>(
                value: 'clear',
                child: Text('Apagar todos os dados'),
              ),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-dashboard',
        onPressed: () => _newAppointment(context),
        icon: const Icon(Icons.add),
        label: const Text('Atendimento'),
      ),
      body: !state.hasData
          ? EmptyState(
              icon: Icons.waving_hand_outlined,
              title: 'Bem-vindo(a)!',
              message:
                  'Cadastre as clínicas em que você atende e comece a montar sua agenda. '
                  'Se preferir ver o app funcionando primeiro, carregue os dados de exemplo.',
              action: FilledButton.tonalIcon(
                onPressed: () => context.read<AppState>().loadSampleData(),
                icon: const Icon(Icons.auto_awesome),
                label: const Text('Carregar dados de exemplo'),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: <Widget>[
                Text(
                  formatFullDay(now),
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  _subtitle(active.length, clinicsToday.length),
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                if (conflicts.isNotEmpty) ...<Widget>[
                  ConflictBanner(
                    conflicts: conflicts,
                    title: 'Revise a agenda de hoje',
                  ),
                  const SizedBox(height: 16),
                ],
                Row(
                  children: <Widget>[
                    Expanded(
                      child: StatCard(
                        label: 'Hoje',
                        value: '${active.length}',
                        hint: active.length == 1
                            ? 'atendimento'
                            : 'atendimentos',
                        icon: Icons.event_available,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: 'Clínicas hoje',
                        value: '${clinicsToday.length}',
                        hint: clinicsToday.map((c) => c.name).join(' · '),
                        icon: Icons.local_hospital_outlined,
                        color: theme.colorScheme.tertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: StatCard(
                        label: 'Líquido do mês',
                        value: formatMoney(summary.net),
                        hint: 'já descontado o repasse das clínicas',
                        icon: Icons.savings_outlined,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: StatCard(
                        label: 'A receber',
                        value: formatMoney(summary.receivable),
                        hint: 'atendimentos concluídos sem pagamento',
                        icon: Icons.hourglass_bottom,
                        color: const Color(0xFFEF6C00),
                      ),
                    ),
                  ],
                ),
                if (next != null) ...<Widget>[
                  const SectionHeader(title: 'Próximo atendimento'),
                  _NextAppointmentCard(appointment: next),
                ],
                SectionHeader(
                  title: 'Agenda de hoje',
                  trailing: TextButton(
                    onPressed: onOpenAgenda,
                    child: const Text('Ver agenda'),
                  ),
                ),
                if (todayAppointments.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.free_breakfast_outlined,
                            color: theme.colorScheme.outline),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text('Nenhum atendimento marcado para hoje.'),
                        ),
                      ],
                    ),
                  )
                else
                  ...todayAppointments.map(
                    (appointment) => AppointmentTile(
                      appointment: appointment,
                      clinic: state.clinicById(appointment.clinicId),
                      patient: state.patientById(appointment.patientId),
                      onTap: () => _openDetail(context, appointment),
                    ),
                  ),
              ],
            ),
    );
  }

  String _subtitle(int count, int clinics) {
    if (count == 0) return 'Dia livre — bom momento para encaixes.';
    final atendimentos = count == 1 ? '1 atendimento' : '$count atendimentos';
    if (clinics <= 1) return '$atendimentos hoje.';
    return '$atendimentos em $clinics clínicas diferentes.';
  }

  Future<void> _newAppointment(BuildContext context) async {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day, now.hour + 1);
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppointmentFormScreen(initialStart: start),
      ),
    );
  }

  Future<void> _openDetail(
      BuildContext context, Appointment appointment) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppointmentDetailScreen(appointmentId: appointment.id),
      ),
    );
  }

  Future<void> _onMenu(BuildContext context, String value) async {
    final state = context.read<AppState>();
    final messenger = ScaffoldMessenger.of(context);

    if (value == 'sample') {
      final confirmed = await _confirm(
        context,
        title: 'Carregar dados de exemplo?',
        message:
            'Isso substitui as clínicas, pacientes e atendimentos atuais por um conjunto de demonstração.',
        confirmLabel: 'Carregar',
      );
      if (!confirmed) return;
      await state.loadSampleData();
      messenger.showSnackBar(
        const SnackBar(content: Text('Dados de exemplo carregados.')),
      );
    } else if (value == 'clear') {
      final confirmed = await _confirm(
        context,
        title: 'Apagar todos os dados?',
        message: 'Esta ação não pode ser desfeita.',
        confirmLabel: 'Apagar',
        destructive: true,
      );
      if (!confirmed) return;
      await state.clearAll();
      messenger.showSnackBar(
        const SnackBar(content: Text('Dados apagados.')),
      );
    }
  }
}

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          style: destructive
              ? FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error)
              : null,
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result ?? false;
}

class _NextAppointmentCard extends StatelessWidget {
  const _NextAppointmentCard({required this.appointment});

  final Appointment appointment;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final clinic = state.clinicById(appointment.clinicId);
    final patient = state.patientById(appointment.patientId);
    final clinicColor = Color(clinic?.colorValue ?? 0xFF757575);
    final diff = appointment.start.difference(DateTime.now());

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AppointmentDetailScreen(appointmentId: appointment.id),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: <Color>[
              clinicColor.withValues(alpha: 0.85),
              clinicColor.withValues(alpha: 0.55),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              _countdown(diff, appointment.start),
              style: theme.textTheme.labelLarge
                  ?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
            ),
            const SizedBox(height: 6),
            Text(
              patient?.name ?? 'Paciente',
              style: theme.textTheme.titleLarge?.copyWith(
                  color: Colors.white, fontWeight: FontWeight.w700),
            ),
            if (appointment.procedure.isNotEmpty)
              Text(
                appointment.procedure,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: Colors.white.withValues(alpha: 0.92)),
              ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                const Icon(Icons.place_outlined, color: Colors.white, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    clinic?.name ?? 'Clínica',
                    style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
                const Icon(Icons.schedule, color: Colors.white, size: 18),
                const SizedBox(width: 6),
                Text(
                  '${formatHour(appointment.start)} – ${formatHour(appointment.end)}',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: Colors.white),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _countdown(Duration diff, DateTime start) {
    if (diff.inMinutes < 60) return 'Em ${diff.inMinutes} min';
    if (diff.inHours < 12) return 'Em ${durationLabel(diff.inMinutes)}';
    if (diff.inDays == 0) return 'Hoje às ${formatHour(start)}';
    if (diff.inDays < 2) return 'Amanhã às ${formatHour(start)}';
    return '${formatDayMonth(start)} às ${formatHour(start)}';
  }
}
