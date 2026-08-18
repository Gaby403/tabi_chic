import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/enums.dart';
import '../../state/app_state.dart';
import '../../utils/time_utils.dart';
import '../../widgets/conflict_banner.dart';
import 'appointment_form_screen.dart';

/// Detalhe do atendimento com as acoes do dia a dia (confirmar, concluir,
/// registrar pagamento) e o calculo do repasse da clinica.
class AppointmentDetailScreen extends StatelessWidget {
  const AppointmentDetailScreen({super.key, required this.appointmentId});

  final String appointmentId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final appointment = state.appointmentById(appointmentId);

    if (appointment == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Atendimento não encontrado.')),
      );
    }

    final clinic = state.clinicById(appointment.clinicId);
    final patient = state.patientById(appointment.patientId);
    final conflicts = state.conflictsFor(appointment);
    final clinicColor = Color(clinic?.colorValue ?? 0xFF757575);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Atendimento'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AppointmentFormScreen(
                  appointment: appointment,
                  initialStart: appointment.start,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Excluir',
            icon: const Icon(Icons.delete_outline),
            onPressed: () => _delete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: <Widget>[
          Text(
            patient?.name ?? 'Paciente removido',
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (appointment.procedure.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                appointment.procedure,
                style: theme.textTheme.titleMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          const SizedBox(height: 16),
          if (conflicts.isNotEmpty) ...<Widget>[
            ConflictBanner(conflicts: conflicts),
            const SizedBox(height: 16),
          ],
          _InfoRow(
            icon: Icons.event,
            label: formatFullDay(appointment.start),
            value:
                '${formatHour(appointment.start)} – ${formatHour(appointment.end)} (${durationLabel(appointment.durationMinutes)})',
          ),
          _InfoRow(
            icon: Icons.local_hospital_outlined,
            iconColor: clinicColor,
            label: clinic?.name ?? 'Clínica removida',
            value: clinic?.address.isNotEmpty == true ? clinic!.address : null,
          ),
          if (patient != null && patient.phone.isNotEmpty)
            _InfoRow(
              icon: Icons.phone_outlined,
              label: patient.phone,
            ),
          if (appointment.notes.isNotEmpty)
            _InfoRow(
              icon: Icons.sticky_note_2_outlined,
              label: 'Observações',
              value: appointment.notes,
            ),
          const SizedBox(height: 20),
          if (appointment.price > 0 && clinic != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: <Widget>[
                  _MoneyRow(
                    label: 'Valor do procedimento',
                    value: formatMoney(appointment.price),
                  ),
                  _MoneyRow(
                    label:
                        'Repasse ${clinic.name} (${clinic.commissionPercent.toStringAsFixed(0)}%)',
                    value: '- ${formatMoney(clinic.clinicShare(appointment.price))}',
                  ),
                  const Divider(),
                  _MoneyRow(
                    label: 'Seu líquido',
                    value: formatMoney(clinic.dentistShare(appointment.price)),
                    emphasize: true,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: <Widget>[
                      Icon(
                        appointment.paid
                            ? Icons.check_circle
                            : Icons.pending_outlined,
                        size: 18,
                        color: appointment.paid
                            ? const Color(0xFF2E7D32)
                            : const Color(0xFFEF6C00),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          appointment.paid
                              ? 'Pago${appointment.paymentMethod != null ? ' · ${appointment.paymentMethod!.label}' : ''}'
                              : 'Pagamento pendente',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context
                            .read<AppState>()
                            .toggleAppointmentPaid(appointment.id),
                        child: Text(appointment.paid
                            ? 'Marcar pendente'
                            : 'Marcar pago'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          const SizedBox(height: 20),
          Text('Situação', style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: AppointmentStatus.values
                .map((status) => ChoiceChip(
                      label: Text(status.label),
                      selected: appointment.status == status,
                      onSelected: (_) => context
                          .read<AppState>()
                          .updateAppointmentStatus(appointment.id, status),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final state = context.read<AppState>();
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir atendimento?'),
        content: const Text('O registro será removido da agenda.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await state.deleteAppointment(appointmentId);
    navigator.pop();
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    this.value,
    this.iconColor,
  });

  final IconData icon;
  final String label;
  final String? value;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 20, color: iconColor ?? theme.colorScheme.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(label, style: theme.textTheme.bodyLarge),
                if (value != null)
                  Text(
                    value!,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoneyRow extends StatelessWidget {
  const _MoneyRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = emphasize
        ? theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
        : theme.textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: <Widget>[
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
