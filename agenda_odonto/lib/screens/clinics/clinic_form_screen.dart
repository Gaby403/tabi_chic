import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/clinic.dart';
import '../../models/work_shift.dart';
import '../../state/app_state.dart';
import '../../theme/app_theme.dart';
import '../../utils/time_utils.dart';

/// Cadastro da clinica: repasse, deslocamento e turnos fixos da semana.
class ClinicFormScreen extends StatefulWidget {
  const ClinicFormScreen({super.key, this.clinic});

  final Clinic? clinic;

  @override
  State<ClinicFormScreen> createState() => _ClinicFormScreenState();
}

class _ClinicFormScreenState extends State<ClinicFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _addressController;
  late TextEditingController _phoneController;
  late TextEditingController _commissionController;
  late TextEditingController _notesController;

  late int _colorValue;
  late int _travelMinutes;
  late List<WorkShift> _shifts;

  bool get _isEditing => widget.clinic != null;

  @override
  void initState() {
    super.initState();
    final clinic = widget.clinic;
    _nameController = TextEditingController(text: clinic?.name ?? '');
    _addressController = TextEditingController(text: clinic?.address ?? '');
    _phoneController = TextEditingController(text: clinic?.phone ?? '');
    _commissionController = TextEditingController(
      text: (clinic?.commissionPercent ?? 0).toStringAsFixed(0),
    );
    _notesController = TextEditingController(text: clinic?.notes ?? '');
    _colorValue = clinic?.colorValue ?? kClinicPalette.first.toARGB32();
    _travelMinutes = clinic?.travelBufferMinutes ?? 30;
    _shifts = List<WorkShift>.from(clinic?.shifts ?? const <WorkShift>[]);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _commissionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _addShift() async {
    final result = await showModalBottomSheet<WorkShift>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _ShiftSheet(),
    );
    if (result != null) {
      setState(() {
        _shifts.add(result);
        _shifts.sort((a, b) => a.weekday == b.weekday
            ? a.startMinutes.compareTo(b.startMinutes)
            : a.weekday.compareTo(b.weekday));
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final state = context.read<AppState>();
    final navigator = Navigator.of(context);

    final base = widget.clinic ?? state.newClinicDraft();
    final clinic = base.copyWith(
      name: _nameController.text.trim(),
      address: _addressController.text.trim(),
      phone: _phoneController.text.trim(),
      colorValue: _colorValue,
      commissionPercent:
          double.tryParse(_commissionController.text.replaceAll(',', '.')) ?? 0,
      travelBufferMinutes: _travelMinutes,
      shifts: _shifts,
      notes: _notesController.text.trim(),
    );

    await state.saveClinic(clinic);
    if (!mounted) return;
    navigator.pop();
  }

  Future<void> _delete() async {
    final state = context.read<AppState>();
    final clinic = widget.clinic;
    if (clinic == null) return;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    if (!state.canDeleteClinic(clinic.id)) {
      final archive = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Clínica com histórico'),
          content: const Text(
            'Esta clínica já tem atendimentos registrados. Para não perder o histórico '
            'financeiro, ela pode ser arquivada — some da agenda, mas os dados ficam.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Arquivar'),
            ),
          ],
        ),
      );
      if (archive != true) return;
      await state.setClinicArchived(clinic.id, true);
      messenger.showSnackBar(
        const SnackBar(content: Text('Clínica arquivada.')),
      );
      navigator.pop();
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir clínica?'),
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
    await state.deleteClinic(clinic.id);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final clinic = widget.clinic;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Editar clínica' : 'Nova clínica'),
        actions: <Widget>[
          if (_isEditing)
            IconButton(
              tooltip: 'Excluir',
              onPressed: _delete,
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Salvar clínica'),
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: <Widget>[
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nome da clínica'),
              validator: (value) =>
                  (value == null || value.trim().isEmpty) ? 'Informe o nome' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Endereço',
                prefixIcon: Icon(Icons.place_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Telefone',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _commissionController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: <TextInputFormatter>[
                FilteringTextInputFormatter.allow(RegExp(r'[0-9,.]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Repasse para a clínica (%)',
                helperText: 'Percentual do valor que fica com a clínica',
                suffixText: '%',
              ),
              validator: (value) {
                final parsed =
                    double.tryParse((value ?? '').replaceAll(',', '.'));
                if (parsed == null) return 'Informe um número';
                if (parsed < 0 || parsed > 100) return 'Use um valor de 0 a 100';
                return null;
              },
            ),
            const SizedBox(height: 20),
            Text('Tempo de deslocamento até esta clínica',
                style: theme.textTheme.labelLarge),
            Text(
              'Usado para avisar quando dois atendimentos em clínicas diferentes ficam colados.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            Slider(
              value: _travelMinutes.toDouble(),
              min: 0,
              max: 120,
              divisions: 8,
              label: durationLabel(_travelMinutes),
              onChanged: (value) =>
                  setState(() => _travelMinutes = value.round()),
            ),
            const SizedBox(height: 8),
            Text('Cor na agenda', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: kClinicPalette.map((color) {
                final value = color.toARGB32();
                final selected = value == _colorValue;
                return InkWell(
                  onTap: () => setState(() => _colorValue = value),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: selected
                          ? Border.all(
                              color: theme.colorScheme.onSurface, width: 3)
                          : null,
                    ),
                    child: selected
                        ? const Icon(Icons.check, color: Colors.white, size: 20)
                        : null,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text('Turnos fixos',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                TextButton.icon(
                  onPressed: _addShift,
                  icon: const Icon(Icons.add),
                  label: const Text('Adicionar'),
                ),
              ],
            ),
            if (_shifts.isEmpty)
              Text(
                'Sem turnos definidos — a agenda não vai avisar sobre horários fora do combinado.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              )
            else
              ..._shifts.map(
                (shift) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.schedule),
                  title: Text(weekdayName(shift.weekday)),
                  subtitle: Text(
                      '${minutesToLabel(shift.startMinutes)} às ${minutesToLabel(shift.endMinutes)}'),
                  trailing: IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => setState(() => _shifts.remove(shift)),
                  ),
                ),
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
            if (clinic != null && clinic.archived) ...<Widget>[
              const SizedBox(height: 16),
              FilledButton.tonalIcon(
                onPressed: () => context
                    .read<AppState>()
                    .setClinicArchived(clinic.id, false),
                icon: const Icon(Icons.unarchive_outlined),
                label: const Text('Reativar clínica'),
              ),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

/// Folha para cadastrar um turno (dia + intervalo).
class _ShiftSheet extends StatefulWidget {
  const _ShiftSheet();

  @override
  State<_ShiftSheet> createState() => _ShiftSheetState();
}

class _ShiftSheetState extends State<_ShiftSheet> {
  int _weekday = DateTime.monday;
  TimeOfDay _start = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _end = const TimeOfDay(hour: 12, minute: 0);
  String? _error;

  Future<void> _pick({required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart ? _start : _end,
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _start = picked;
      } else {
        _end = picked;
      }
      _error = null;
    });
  }

  void _submit() {
    final start = timeOfDayToMinutes(_start);
    final end = timeOfDayToMinutes(_end);
    if (end <= start) {
      setState(() => _error = 'O fim do turno precisa ser depois do início.');
      return;
    }
    Navigator.of(context).pop(
      WorkShift(weekday: _weekday, startMinutes: start, endMinutes: end),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('Novo turno',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            children: List<Widget>.generate(7, (index) {
              final weekday = index + 1;
              return ChoiceChip(
                label: Text(weekdayShort(weekday)),
                selected: _weekday == weekday,
                onSelected: (_) => setState(() => _weekday = weekday),
              );
            }),
          ),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pick(isStart: true),
                  icon: const Icon(Icons.play_arrow),
                  label: Text('Início ${_start.format(context)}'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pick(isStart: false),
                  icon: const Icon(Icons.stop),
                  label: Text('Fim ${_end.format(context)}'),
                ),
              ),
            ],
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: 8),
            Text(_error!,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _submit,
              child: const Text('Adicionar turno'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
