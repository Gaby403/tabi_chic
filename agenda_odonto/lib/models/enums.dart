/// Situacao de um atendimento na agenda.
enum AppointmentStatus { agendado, confirmado, concluido, cancelado, faltou }

extension AppointmentStatusX on AppointmentStatus {
  String get label => switch (this) {
        AppointmentStatus.agendado => 'Agendado',
        AppointmentStatus.confirmado => 'Confirmado',
        AppointmentStatus.concluido => 'Concluído',
        AppointmentStatus.cancelado => 'Cancelado',
        AppointmentStatus.faltou => 'Faltou',
      };

  /// Atendimentos cancelados nao ocupam horario na agenda.
  bool get occupiesSlot =>
      this != AppointmentStatus.cancelado && this != AppointmentStatus.faltou;

  /// Somente o que foi efetivamente atendido entra no faturamento realizado.
  bool get countsAsRevenue => this == AppointmentStatus.concluido;

  static AppointmentStatus parse(String? value) => AppointmentStatus.values
      .firstWhere((s) => s.name == value, orElse: () => AppointmentStatus.agendado);
}

/// Forma de recebimento do atendimento.
enum PaymentMethod { dinheiro, pix, cartao, transferencia, convenio }

extension PaymentMethodX on PaymentMethod {
  String get label => switch (this) {
        PaymentMethod.dinheiro => 'Dinheiro',
        PaymentMethod.pix => 'Pix',
        PaymentMethod.cartao => 'Cartão',
        PaymentMethod.transferencia => 'Transferência',
        PaymentMethod.convenio => 'Convênio',
      };

  static PaymentMethod? parse(String? value) {
    if (value == null) return null;
    for (final m in PaymentMethod.values) {
      if (m.name == value) return m;
    }
    return null;
  }
}
