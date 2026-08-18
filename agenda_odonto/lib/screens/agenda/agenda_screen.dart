import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/appointment.dart';
import '../../state/app_state.dart';
import '../../utils/time_utils.dart';
import '../../widgets/appointment_tile.dart';
import '../../widgets/common.dart';
import '../../widgets/week_strip.dart';
import 'appointment_detail_screen.dart';
import 'appointment_form_screen.dart';

enum AgendaView { dia, semana }

/// Agenda com visao de dia (linha do tempo com deslocamentos) e de semana.
class AgendaScreen extends StatefulWidget {
  const AgendaScreen({super.key});

  @override
  State<AgendaScreen> createState() => _AgendaScreenState();
}

class _AgendaScreenState extends State<AgendaScreen> {
  DateTime _selectedDay = dayStart(DateTime.now());
  AgendaView _view = AgendaView.dia;
  String? _clinicFilter;

  DateTime get _weekStart => startOfWeek(_selectedDay);

  void _shiftWeek(int weeks) {
    setState(() {
      _selectedDay = _selectedDay.add(Duration(days: 7 * weeks));
    });
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime(DateTime.now().year - 2),
      lastDate: DateTime(DateTime.now().year + 3),
      locale: const Locale('pt', 'BR'),
    );
    if (picked != null) setState(() => _selectedDay = dayStart(picked));
  }

  Future<void> _openForm({Appointment? appointment, DateTime? start}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AppointmentFormScreen(
          appointment: appointment,
          initialStart: start ??
              DateTime(_selectedDay.year, _selectedDay.month, _selectedDay.day,
                  9, 0),
          initialClinicId: _clinicFilter,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_view == AgendaView.dia
            ? formatDayMonth(_selectedDay)
            : 'Semana de ${formatDayMonth(_weekStart)}'),
        actions: <Widget>[
          IconButton(
            tooltip: 'Hoje',
            onPressed: () =>
                setState(() => _selectedDay = dayStart(DateTime.now())),
            icon: const Icon(Icons.today_outlined),
          ),
          IconButton(
            tooltip: 'Escolher data',
            onPressed: _pickDate,
            icon: const Icon(Icons.calendar_month),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab-agenda',
        onPressed: () => _openForm(),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    IconButton(
                      onPressed: () => _shiftWeek(-1),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: SegmentedButton<AgendaView>(
                        segments: const <ButtonSegment<AgendaView>>[
                          ButtonSegment<AgendaView>(
                            value: AgendaView.dia,
                            label: Text('Dia'),
                            icon: Icon(Icons.view_day_outlined),
                          ),
                          ButtonSegment<AgendaView>(
                            value: AgendaView.semana,
                            label: Text('Semana'),
                            icon: Icon(Icons.view_week_outlined),
                          ),
                        ],
                        selected: <AgendaView>{_view},
                        onSelectionChanged: (values) =>
                            setState(() => _view = values.first),
                      ),
                    ),
                    IconButton(
                      onPressed: () => _shiftWeek(1),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                WeekStrip(
                  weekStart: _weekStart,
                  selectedDay: _selectedDay,
                  onSelect: (day) => setState(() {
                    _selectedDay = day;
                    _view = AgendaView.dia;
                  }),
                  markersBuilder: (day) => state
                      .clinicsOnDay(day)
                      .map((c) => Color(c.colorValue))
                      .toList(),
                ),
                if (state.clinics.length > 1) ...<Widget>[
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 36,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: FilterChip(
                            label: const Text('Todas'),
                            selected: _clinicFilter == null,
                            onSelected: (_) =>
                                setState(() => _clinicFilter = null),
                          ),
                        ),
                        ...state.clinics.map(
                          (clinic) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: FilterChip(
                              avatar: CircleAvatar(
                                backgroundColor: Color(clinic.colorValue),
                                radius: 6,
                              ),
                              label: Text(clinic.name),
                              selected: _clinicFilter == clinic.id,
                              onSelected: (selected) => setState(() =>
                                  _clinicFilter = selected ? clinic.id : null),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: theme.colorScheme.outlineVariant),
          Expanded(
            child: _view == AgendaView.dia
                ? _DayView(
                    day: _selectedDay,
                    clinicFilter: _clinicFilter,
                    onNew: () => _openForm(),
                  )
                : _WeekView(
                    weekStart: _weekStart,
                    clinicFilter: _clinicFilter,
                    onSelectDay: (day) => setState(() {
                      _selectedDay = day;
                      _view = AgendaView.dia;
                    }),
                  ),
          ),
        ],
      ),
    );
  }
}

class _DayView extends StatelessWidget {
  const _DayView({
    required this.day,
    required this.clinicFilter,
    required this.onNew,
  });

  final DateTime day;
  final String? clinicFilter;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);
    final appointments = state.appointmentsOnDay(day, clinicId: clinicFilter);

    if (appointments.isEmpty) {
      return EmptyState(
        icon: Icons.event_busy_outlined,
        title: 'Sem atendimentos',
        message: '${formatFullDay(day)} está livre.',
        action: FilledButton.icon(
          onPressed: onNew,
          icon: const Icon(Icons.add),
          label: const Text('Marcar atendimento'),
        ),
      );
    }

    final busyMinutes = appointments
        .where((a) => a.status.occupiesSlot)
        .fold<int>(0, (sum, a) => sum + a.durationMinutes);

    final children = <Widget>[
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          '${appointments.length} atendimento(s) · ${durationLabel(busyMinutes)} de cadeira',
          style: theme.textTheme.bodySmall
              ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
        ),
      ),
    ];

    for (var i = 0; i < appointments.length; i++) {
      final appointment = appointments[i];
      children.add(
        AppointmentTile(
          appointment: appointment,
          clinic: state.clinicById(appointment.clinicId),
          patient: state.patientById(appointment.patientId),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) =>
                  AppointmentDetailScreen(appointmentId: appointment.id),
            ),
          ),
        ),
      );

      if (i + 1 < appointments.length) {
        final next = appointments[i + 1];
        if (next.clinicId != appointment.clinicId &&
            appointment.status.occupiesSlot &&
            next.status.occupiesSlot) {
          final destination = state.clinicById(next.clinicId);
          children.add(
            TravelHint(
              gapMinutes: appointment.gapToNext(next),
              neededMinutes: destination?.travelBufferMinutes ?? 0,
              destination: destination?.name ?? 'próxima clínica',
            ),
          );
        }
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: children,
    );
  }
}

class _WeekView extends StatelessWidget {
  const _WeekView({
    required this.weekStart,
    required this.clinicFilter,
    required this.onSelectDay,
  });

  final DateTime weekStart;
  final String? clinicFilter;
  final ValueChanged<DateTime> onSelectDay;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      itemCount: 7,
      itemBuilder: (context, index) {
        final day = weekStart.add(Duration(days: index));
        final appointments =
            state.appointmentsOnDay(day, clinicId: clinicFilter);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 12, 0, 6),
              child: InkWell(
                onTap: () => onSelectDay(day),
                child: Row(
                  children: <Widget>[
                    Text(
                      '${weekdayShort(day.weekday)} ${day.day}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isSameDay(day, DateTime.now())
                            ? theme.colorScheme.primary
                            : null,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Divider(color: theme.colorScheme.outlineVariant),
                    ),
                    if (appointments.isNotEmpty)
                      Text(
                        '${appointments.length}',
                        style: theme.textTheme.labelMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),
            ),
            if (appointments.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4, left: 4),
                child: Text(
                  'Livre',
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: theme.colorScheme.outline),
                ),
              )
            else
              ...appointments.map(
                (appointment) => AppointmentTile(
                  appointment: appointment,
                  clinic: state.clinicById(appointment.clinicId),
                  patient: state.patientById(appointment.patientId),
                  dense: true,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AppointmentDetailScreen(
                          appointmentId: appointment.id),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
