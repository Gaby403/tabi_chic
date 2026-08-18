import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/appointment.dart';
import '../../models/patient.dart';
import '../../state/app_state.dart';
import '../../utils/time_utils.dart';
import '../../widgets/conflict_banner.dart';

const List<int> kDurationOptions = <int>[15, 30, 45, 60, 90, 120, 180];

const List<String> kProcedureSuggestions = <String>[
  'Avaliação inicial',
  'Limpeza e profilaxia',
  'Restauração em resina',
  'Tratamento de canal',
  'Extração',
  'Clareamento',
  'Prótese',
  'Implante',
  'Manutenção de aparelho',
  'Retorno',
];

/// Cadastro/edicao de atendimento, com checagem de conflito em tempo real.
class AppointmentFormScreen extends StatefulWidget {
  const AppointmentFormScreen({
    super.key,
    this.appointment,
    required this.initialStart,
    this.initialClinicId,
  });

  final Appointment? appointment;
  final DateTime initialStart;
  final String? initialClinicId;

  @override
  State<AppointmentFormScreen> createState() => _AppointmentFormScreenState();
}

class _AppointmentFormScreenState extends State<AppointmentFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late TextEditingController _procedureController;
  late TextEditingController _priceController;
  late TextEditingController _notesController;

  late String _clinicId;
  String _patientId = '';
  late DateTime _date;
  late TimeOfDay _time;
  late int _duration;
  late AppointmentStatus _status;
  late bool _paid;
  PaymentMethod? _method;

  bool get _isEditing => widget.appointment != null;

  @override
  void initState() {
    super.initState();
    final appointment = widget.appointment;
    final state = context.read<AppState>();

    _clinicId = appointment?.clinicId ??
        widget.initialClinicId ??
        (state.clinics.isNotEmpty ? state.clinics.first.id : '');
    _patientId = appointment?.patientId ?? '';
    final start = appointment?.start ?? widget.initialStart;
    _date = dayStart(start);
    _time = TimeOfDay(hour: start.hour, minute: start.minute);
    _duration = appointment?.durationMinutes ?? 60;
    _status = appointment?.status ?? AppointmentStatus.agendado;
    _paid = appointment?.paid ?? false;
    _method = appointment?.paymentMethod;

    _procedureController =
        TextEditingController(text: appointment?.procedure ?? '');
    _priceController = TextEditingController(
      text: appointment == null || appointment.price == 0
          ? ''
          : appointment.price.toStringAsFixed(2).replaceAll('.', ','),
    );
    _notesController = TextEditingController(text: appointment?.notes ?? '');
  }

  @override
  void dispose() {
    _procedureController.dispose();
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  DateTime get _start =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  double get _price {
    final raw = _priceController.text.trim().replaceAll('.', '').replaceAll(',', '.');
    return double.tryParse(raw) ?? 0;
  }

  Appointment _buildCandidate(AppState state) {
    final base = widget.appointment ??
        state.newAppointmentDraft(start: _start, clinicId: _clinicId);
    return base.copyWith(
      clinicId: _clinicId,
      patientId: _patientId,
      start: _start,
      durationMinutes: _duration,
      procedure: _procedureController.text.trim(),
      price: _price,
      status: _status,
      paid: _paid,
      paymentMethod: _method,
      clearPaymentMethod: _method == null,
      notes: _notesController.text.trim(),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 3),
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null) setState(() => _date = dayStart(picked));
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _createPatient() async {
    final controller = TextEditingController();
    final phoneController = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Novo paciente'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            TextField(
              controller: controller,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nome'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Telefone'),
            ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );

    if (!mounted) return;
    if (name == null || name.isEmpty) return;

    final state = context.read<AppState>();
    final patient = state.newPatientDraft().copyWith(
          name: name,
          phone: phoneController.text.trim(),
        );
    await state.savePatient(patient);
    if (!mounted) return;
    setState(() => _patientId = patient.id);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final state = context.read<AppState>();
    final navigator = Navigator.of(context);
    final candidate = _buildCandidate(state);
    final conflicts = state.conflictsFor(candidate);
    final blocking = conflicts.where((c) => c.isBlocking).toList();

    if (blocking.isNotEmpty) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Horário ocupado'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              ...blocking.map((c) => Text('• ${c.message}')),
              const SizedBox(height: 12),
              const Text('Deseja salvar mesmo assim?'),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Voltar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Salvar assim mesmo'),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    await state.saveAppointment(candidate);
    if (!mounted) return;
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final clinics = state.clinics;
    final patients = state.patients;

    if (clinics.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Novo atendimento')),
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: Center(
            child: Text(
              'Cadastre uma clínica antes de marcar atendimentos.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    final conflicts = _patientId.isEmpty
        ? const []
        : state.conflictsFor(_buildCandidate(state));

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar atendimento' : 'Novo atendimento'),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: Text(_isEditing ? 'Salvar alterações' : 'Marcar atendimento'),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            DropdownButtonFormField<String>(
              initialValue: clinics.any((c) => c.id == _clinicId)
                  ? _clinicId
                  : clinics.first.id,
              decoration: const InputDecoration(labelText: 'Clínica'),
              items: clinics
                  .map(
                    (clinic) => DropdownMenuItem<String>(
                      value: clinic.id,
                      child: Row(
                        children: <Widget>[
                          CircleAvatar(
                            radius: 6,
                            backgroundColor: Color(clinic.colorValue),
                          ),
                          const SizedBox(width: 8),
                          Text(clinic.name),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) =>
                  setState(() => _clinicId = value ?? _clinicId),
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: patients.any((p) => p.id == _patientId)
                        ? _patientId
                        : null,
                    decoration: const InputDecoration(labelText: 'Paciente'),
                    items: patients
                        .map((Patient patient) => DropdownMenuItem<String>(
                              value: patient.id,
                              child: Text(patient.name),
                            ))
                        .toList(),
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Escolha o paciente' : null,
                    onChanged: (value) =>
                        setState(() => _patientId = value ?? ''),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Novo paciente',
                  onPressed: _createPatient,
                  icon: const Icon(Icons.person_add_alt),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: <Widget>[
                Expanded(
                  child: _FieldButton(
                    label: 'Data',
                    value: formatShortDate(_date),
                    icon: Icons.event,
                    onTap: _pickDate,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _FieldButton(
                    label: 'Início',
                    value: _time.format(context),
                    icon: Icons.schedule,
                    onTap: _pickTime,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Duração', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: kDurationOptions
                  .map((minutes) => ChoiceChip(
                        label: Text(durationLabel(minutes)),
                        selected: _duration == minutes,
                        onSelected: (_) => setState(() => _duration = minutes),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 8),
            Text(
              'Termina às ${formatHour(_start.add(Duration(minutes: _duration)))}',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            if (conflicts.isNotEmpty) ...<Widget>[
              ConflictBanner(conflicts: List.from(conflicts)),
              const SizedBox(height: 16),
            ],
            TextFormField(
              controller: _procedureController,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Procedimento',
                prefixIcon: Icon(Icons.medical_services_outlined),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: kProcedureSuggestions
                    .map((suggestion) => Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ActionChip(
                            label: Text(suggestion),
                            onPressed: () => setState(
                                () => _procedureController.text = suggestion),
                          ),
                        ))
                    .toList(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _priceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Valor do procedimento',
                prefixText: r'R$ ',
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            _ClinicSplitHint(clinicId: _clinicId, price: _price),
            const SizedBox(height: 16),
            Text('Situação', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: AppointmentStatus.values
                  .map((status) => ChoiceChip(
                        label: Text(status.label),
                        selected: _status == status,
                        onSelected: (_) => setState(() => _status = status),
                      ))
                  .toList(),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Pagamento recebido'),
              value: _paid,
              onChanged: (value) => setState(() => _paid = value),
            ),
            if (_paid)
              DropdownButtonFormField<PaymentMethod>(
                initialValue: _method,
                decoration:
                    const InputDecoration(labelText: 'Forma de pagamento'),
                items: PaymentMethod.values
                    .map((method) => DropdownMenuItem<PaymentMethod>(
                          value: method,
                          child: Text(method.label),
                        ))
                    .toList(),
                onChanged: (value) => setState(() => _method = value),
              ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Observações',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _FieldButton extends StatelessWidget {
  const _FieldButton({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: InputDecoration(labelText: label, prefixIcon: Icon(icon)),
        child: Text(value),
      ),
    );
  }
}

class _ClinicSplitHint extends StatelessWidget {
  const _ClinicSplitHint({required this.clinicId, required this.price});

  final String clinicId;
  final double price;

  @override
  Widget build(BuildContext context) {
    final clinic = context.watch<AppState>().clinicById(clinicId);
    if (clinic == null || price <= 0 || clinic.commissionPercent <= 0) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    return Row(
      children: <Widget>[
        Icon(Icons.call_split, size: 16, color: theme.colorScheme.outline),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'Repasse de ${clinic.commissionPercent.toStringAsFixed(0)}% para a ${clinic.name}: '
            '${formatMoney(clinic.clinicShare(price))} — você fica com ${formatMoney(clinic.dentistShare(price))}.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      ],
    );
  }
}
