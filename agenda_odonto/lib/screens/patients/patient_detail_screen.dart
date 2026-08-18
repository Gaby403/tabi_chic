import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/appointment.dart';
import '../../state/app_state.dart';
import '../../utils/time_utils.dart';
import '../../widgets/appointment_tile.dart';
import '../agenda/appointment_detail_screen.dart';
import '../agenda/appointment_form_screen.dart';
import 'patient_form_screen.dart';

/// Ficha do paciente com o historico de atendimentos em todas as clinicas.
class PatientDetailScreen extends StatelessWidget {
  const PatientDetailScreen({super.key, required this.patientId});

  final String patientId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final patient = state.patientById(patientId);

    if (patient == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('Paciente não encontrado.')),
      );
    }

    final history = state.appointmentsOfPatient(patientId);
    final done = history.where((a) => a.status.countsAsRevenue).toList();
    final total = done.fold<double>(0, (sum, a) => sum + a.price);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Paciente'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Editar',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => PatientFormScreen(patient: patient),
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
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-paciente-detalhe',
        onPressed: () {
          final now = DateTime.now();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppointmentFormScreen(
                initialStart:
                    DateTime(now.year, now.month, now.day + 1, 9, 0),
              ),
            ),
          );
        },
        icon: const Icon(Icons.event_available),
        label: const Text('Agendar'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 28,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  patient.initials,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      patient.name,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (patient.phone.isNotEmpty)
                      Text(patient.phone,
                          style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                    if (patient.birthDate != null)
                      Text(
                        'Nascimento: ${formatShortDate(patient.birthDate!)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (patient.notes.isNotEmpty) ...<Widget>[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(patient.notes),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            '${history.length} atendimento(s) · ${done.length} concluído(s) · ${formatMoney(total)} faturado',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 12),
          if (history.isEmpty)
            Text('Nenhum atendimento registrado ainda.',
                style: theme.textTheme.bodyMedium)
          else
            ...history.map(
              (appointment) => AppointmentTile(
                appointment: appointment,
                clinic: state.clinicById(appointment.clinicId),
                patient: patient,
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
      ),
    );
  }

  Future<void> _delete(BuildContext context) async {
    final state = context.read<AppState>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    if (!state.canDeletePatient(patientId)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
              'Paciente com atendimentos registrados não pode ser excluído.'),
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir paciente?'),
        content: const Text('Esta ação não pode ser desfeita.'),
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
    await state.deletePatient(patientId);
    navigator.pop();
  }
}
