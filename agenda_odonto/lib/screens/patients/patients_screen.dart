import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/appointment.dart';
import '../../models/patient.dart';
import '../../state/app_state.dart';
import '../../utils/time_utils.dart';
import '../../widgets/common.dart';
import 'patient_detail_screen.dart';
import 'patient_form_screen.dart';

/// Lista de pacientes com busca por nome ou telefone.
class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final query = _query.trim().toLowerCase();
    final patients = state.patients
        .where((p) =>
            query.isEmpty ||
            p.name.toLowerCase().contains(query) ||
            p.phone.toLowerCase().contains(query))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Pacientes')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-pacientes',
        onPressed: () => _openForm(context),
        icon: const Icon(Icons.person_add_alt),
        label: const Text('Paciente'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nome ou telefone',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          Expanded(
            child: patients.isEmpty
                ? EmptyState(
                    icon: Icons.people_outline,
                    title: state.patients.isEmpty
                        ? 'Nenhum paciente cadastrado'
                        : 'Nada encontrado',
                    message: state.patients.isEmpty
                        ? 'Os pacientes ficam disponíveis para qualquer clínica em que você atende.'
                        : 'Tente outro nome ou telefone.',
                    action: state.patients.isEmpty
                        ? FilledButton.icon(
                            onPressed: () => _openForm(context),
                            icon: const Icon(Icons.add),
                            label: const Text('Cadastrar paciente'),
                          )
                        : null,
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                    itemCount: patients.length,
                    itemBuilder: (context, index) {
                      final patient = patients[index];
                      return _PatientTile(patient: patient);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _openForm(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const PatientFormScreen()),
    );
  }
}

class _PatientTile extends StatelessWidget {
  const _PatientTile({required this.patient});

  final Patient patient;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final history = state.appointmentsOfPatient(patient.id);
    final now = DateTime.now();
    final upcoming = history
        .where((a) => a.start.isAfter(now) && a.status.occupiesSlot)
        .toList()
      ..sort((a, b) => a.start.compareTo(b.start));

    final next = upcoming.isEmpty ? null : upcoming.first;
    final nextClinic = next == null ? null : state.clinicById(next.clinicId);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        tileColor: theme.colorScheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primaryContainer,
          child: Text(
            patient.initials,
            style: TextStyle(
              color: theme.colorScheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        title: Text(patient.name),
        subtitle: Text(
          next == null
              ? (history.isEmpty
                  ? 'Sem atendimentos'
                  : '${history.length} atendimento(s) no histórico')
              : 'Próximo: ${formatShortDate(next.start)} às ${formatHour(next.start)} · ${nextClinic?.name ?? ''}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PatientDetailScreen(patientId: patient.id),
          ),
        ),
      ),
    );
  }
}
