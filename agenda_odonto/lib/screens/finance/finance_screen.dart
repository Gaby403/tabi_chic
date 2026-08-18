import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/app_state.dart';
import '../../utils/finance.dart';
import '../../utils/time_utils.dart';
import '../../widgets/appointment_tile.dart';
import '../../widgets/common.dart';
import '../agenda/appointment_detail_screen.dart';

/// Fechamento do mes separado por clinica: bruto, repasse, liquido e a receber.
class FinanceScreen extends StatefulWidget {
  const FinanceScreen({super.key});

  @override
  State<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends State<FinanceScreen> {
  DateTime _month = startOfMonth(DateTime.now());

  void _shiftMonth(int months) {
    setState(() {
      _month = DateTime(_month.year, _month.month + months);
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final summary = state.summaryForMonth(_month);

    final receivables = state
        .appointmentsInRange(startOfMonth(_month), startOfNextMonth(_month))
        .where((a) => a.isReceivable)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Financeiro')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(
                onPressed: () => _shiftMonth(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  formatMonthYear(_month),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                onPressed: () => _shiftMonth(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (summary.isEmpty)
            const EmptyState(
              icon: Icons.query_stats,
              title: 'Sem movimento neste mês',
              message:
                  'Conclua atendimentos para acompanhar aqui o quanto entrou por clínica.',
            )
          else ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: StatCard(
                    label: 'Faturado (bruto)',
                    value: formatMoney(summary.gross),
                    hint: '${summary.doneCount} atendimento(s) concluído(s)',
                    icon: Icons.receipt_long_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Repasse às clínicas',
                    value: formatMoney(summary.clinicCut),
                    hint: 'valor que fica com as clínicas',
                    icon: Icons.call_split,
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: StatCard(
                    label: 'Seu líquido',
                    value: formatMoney(summary.net),
                    hint: 'depois do repasse',
                    icon: Icons.savings_outlined,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Ainda por atender',
                    value: formatMoney(summary.scheduledNet),
                    hint: '${summary.scheduledCount} agendado(s) no mês',
                    icon: Icons.event_note_outlined,
                    color: theme.colorScheme.tertiary,
                  ),
                ),
              ],
            ),
            const SectionHeader(title: 'Por clínica'),
            ...summary.byClinic.map(
              (row) => _ClinicRow(row: row, total: summary.net),
            ),
            SectionHeader(
              title: 'A receber (${receivables.length})',
              trailing: Text(
                formatMoney(summary.receivable),
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFFEF6C00),
                ),
              ),
            ),
            if (receivables.isEmpty)
              Text(
                'Tudo recebido neste mês.',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              )
            else
              ...receivables.map(
                (appointment) => AppointmentTile(
                  appointment: appointment,
                  clinic: state.clinicById(appointment.clinicId),
                  patient: state.patientById(appointment.patientId),
                  showDate: true,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AppointmentDetailScreen(
                          appointmentId: appointment.id),
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ClinicRow extends StatelessWidget {
  const _ClinicRow({required this.row, required this.total});

  final ClinicRevenue row;
  final double total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(row.clinic.colorValue);
    final share = total <= 0 ? 0.0 : (row.net / total).clamp(0.0, 1.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(radius: 6, backgroundColor: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  row.clinic.name,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                formatMoney(row.net),
                style: theme.textTheme.titleSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: share,
              minHeight: 8,
              backgroundColor: theme.colorScheme.surface,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${row.appointments} atendimento(s) · bruto ${formatMoney(row.gross)} · '
            'repasse ${formatMoney(row.clinicCut)} (${row.clinic.commissionPercent.toStringAsFixed(0)}%)',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          if (row.receivable > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'A receber: ${formatMoney(row.receivable)}',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: const Color(0xFFEF6C00)),
              ),
            ),
        ],
      ),
    );
  }
}
