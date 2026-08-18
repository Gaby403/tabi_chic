import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/clinic.dart';
import '../../state/app_state.dart';
import '../../utils/time_utils.dart';
import '../../widgets/common.dart';
import 'clinic_form_screen.dart';

/// Lista das clinicas onde o dentista atende, com os turnos combinados.
class ClinicsScreen extends StatelessWidget {
  const ClinicsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final clinics = state.allClinics;

    return Scaffold(
      appBar: AppBar(title: const Text('Clínicas')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-clinicas',
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.add),
        label: const Text('Clínica'),
      ),
      body: clinics.isEmpty
          ? EmptyState(
              icon: Icons.local_hospital_outlined,
              title: 'Nenhuma clínica cadastrada',
              message:
                  'Cadastre cada local onde você atende, com os dias fixos e o percentual de repasse.',
              action: FilledButton.icon(
                onPressed: () => _openForm(context),
                icon: const Icon(Icons.add),
                label: const Text('Cadastrar clínica'),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              itemCount: clinics.length,
              itemBuilder: (context, index) {
                final clinic = clinics[index];
                return _ClinicCard(
                  clinic: clinic,
                  monthNet: state
                      .summaryForMonth(DateTime.now())
                      .byClinic
                      .where((row) => row.clinic.id == clinic.id)
                      .fold<double>(0, (sum, row) => sum + row.net),
                  onTap: () => _openForm(context, clinic: clinic),
                );
              },
            ),
    );
  }

  Future<void> _openForm(BuildContext context, {Clinic? clinic}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ClinicFormScreen(clinic: clinic),
      ),
    );
  }
}

class _ClinicCard extends StatelessWidget {
  const _ClinicCard({
    required this.clinic,
    required this.monthNet,
    required this.onTap,
  });

  final Clinic clinic;
  final double monthNet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = Color(clinic.colorValue);
    final shifts = List.generate(7, (i) => i + 1)
        .expand(clinic.shiftsOnWeekday)
        .toList();

    return Opacity(
      opacity: clinic.archived ? 0.5 : 1,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(16),
            border: Border(left: BorderSide(color: color, width: 5)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      clinic.name,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (clinic.archived)
                    Text('Arquivada',
                        style: theme.textTheme.labelSmall
                            ?.copyWith(color: theme.colorScheme.outline)),
                ],
              ),
              if (clinic.address.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    clinic.address,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: <Widget>[
                  _Tag(
                    icon: Icons.percent,
                    label:
                        'Repasse ${clinic.commissionPercent.toStringAsFixed(0)}%',
                  ),
                  _Tag(
                    icon: Icons.directions_car_outlined,
                    label: 'Deslocamento ${durationLabel(clinic.travelBufferMinutes)}',
                  ),
                  if (monthNet > 0)
                    _Tag(
                      icon: Icons.savings_outlined,
                      label: '${formatMoney(monthNet)} no mês',
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (shifts.isEmpty)
                Text(
                  'Sem turnos fixos definidos',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: shifts
                      .map((shift) => Text(
                            shift.label,
                            style: theme.textTheme.bodySmall,
                          ))
                      .toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.colorScheme.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ),
    );
  }
}
