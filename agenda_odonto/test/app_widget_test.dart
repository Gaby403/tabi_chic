import 'package:agenda_odonto/app.dart';
import 'package:agenda_odonto/data/sample_data.dart';
import 'package:agenda_odonto/state/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app_state_test.dart' show FakeStore;

void main() {
  setUpAll(() => initializeDateFormatting('pt_BR', null));

  Future<void> pumpApp(WidgetTester tester, FakeStore store) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>(
        create: (_) => AppState(store: store)..load(),
        child: const AgendaOdontoApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sem dados, oferece carregar o exemplo', (tester) async {
    await pumpApp(tester, FakeStore());

    expect(find.text('Bem-vindo(a)!'), findsOneWidget);
    expect(find.text('Carregar dados de exemplo'), findsOneWidget);
  });

  testWidgets('com dados, mostra o painel e navega até a agenda',
      (tester) async {
    final store = FakeStore()..snapshot = buildSampleData();

    await pumpApp(tester, store);

    expect(find.text('Agenda Odonto'), findsOneWidget);
    expect(find.text('Próximo atendimento'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.calendar_month_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Dia'), findsOneWidget);
    expect(find.text('Semana'), findsOneWidget);
  });

  testWidgets('lista as clínicas cadastradas', (tester) async {
    final store = FakeStore()..snapshot = buildSampleData();

    await pumpApp(tester, store);

    await tester.tap(find.byIcon(Icons.local_hospital_outlined).last);
    await tester.pumpAndSettle();

    expect(find.text('Clínica Sorriso'), findsWidgets);
    expect(find.text('OdontoCenter'), findsWidgets);
    expect(find.text('Vida Oral'), findsWidgets);
  });

  testWidgets('fechamento do mês soma por clínica', (tester) async {
    final now = DateTime.now();
    // Semana inteira dentro do mês corrente, que é o mês aberto no financeiro.
    final store = FakeStore()
      ..snapshot = buildSampleData(reference: DateTime(now.year, now.month, 15));

    await pumpApp(tester, store);

    await tester.tap(find.byIcon(Icons.payments_outlined).last);
    await tester.pumpAndSettle();

    expect(find.text('Por clínica'), findsOneWidget);
    expect(find.text('Seu líquido'), findsOneWidget);
    expect(find.text('Repasse às clínicas'), findsOneWidget);
  });

  testWidgets('formulário de atendimento abre pelo botão de novo',
      (tester) async {
    final store = FakeStore()..snapshot = buildSampleData();

    await pumpApp(tester, store);

    await tester.tap(find.widgetWithText(FloatingActionButton, 'Atendimento'));
    await tester.pumpAndSettle();

    expect(find.text('Novo atendimento'), findsOneWidget);
    expect(find.text('Clínica'), findsOneWidget);
    expect(find.text('Paciente'), findsOneWidget);
    expect(find.text('Marcar atendimento'), findsOneWidget);
  });

}
