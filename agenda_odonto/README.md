# Agenda Odonto

Aplicativo mobile em Flutter para **dentista autônomo que atende em várias clínicas
em paralelo**. O problema não é só "marcar horário": é não deixar dois atendimentos
se cruzarem, não ficar sem tempo de deslocamento entre uma clínica e outra, respeitar
os turnos combinados com cada clínica e saber quanto sobra depois do repasse de cada uma.

## O que o app faz

### Agenda unificada
- Visão de **dia** (linha do tempo) e de **semana**, com faixa de dias mostrando em
  quais clínicas você atende em cada data (um ponto colorido por clínica).
- Filtro por clínica.
- Cada atendimento tem paciente, procedimento, duração, valor, situação
  (agendado / confirmado / concluído / cancelado / faltou) e pagamento.

### Prevenção de conflitos (o núcleo do app)
Ao marcar ou editar um atendimento, três regras são checadas em tempo real:

| Regra | Severidade | Descrição |
|---|---|---|
| Sobreposição de horário | **erro** (bloqueia com confirmação) | Dois atendimentos que compartilham qualquer instante. Cancelados e faltas liberam o horário. |
| Tempo de deslocamento | aviso | Cada clínica tem um tempo de deslocamento configurável; o app avisa quando o intervalo entre atendimentos em clínicas diferentes não cobre esse tempo. |
| Turno combinado | aviso | Cada clínica tem turnos fixos por dia da semana; atender fora deles gera aviso. |

Na visão de dia, a troca de clínica aparece explicitamente entre os atendimentos,
em vermelho quando o intervalo é curto demais.

### Clínicas
Nome, endereço, telefone, cor de identificação na agenda, **percentual de repasse**,
**tempo de deslocamento** e **turnos fixos** por dia da semana.
Clínica com histórico não é excluída — é arquivada, para não perder o financeiro.

### Pacientes
Cadastro com telefone, nascimento e anotações clínicas; busca por nome/telefone;
ficha com o histórico de atendimentos em **todas** as clínicas.

### Financeiro
Fechamento mensal separando bruto, repasse de cada clínica, líquido do dentista,
o que ainda está agendado e a lista do que foi concluído mas **não recebido**.

## Rodando

Requer Flutter 3.27 ou superior (desenvolvido e testado com Flutter 3.47 / Dart 3.13).

```bash
flutter pub get
flutter run           # com um emulador ou aparelho conectado
```

Verificação:

```bash
flutter analyze       # sem issues
flutter test          # 33 testes
```

No primeiro uso o app abre vazio; o menu do topo (⋮) tem **"Carregar dados de exemplo"**,
que popula três clínicas com turnos, repasses e deslocamentos diferentes, além de
pacientes e uma semana de atendimentos.

## Estrutura

```
lib/
  models/          Clinic, Patient, Appointment, WorkShift, enums
  data/            persistência local (JSON em SharedPreferences) + dados de exemplo
  state/           AppState (ChangeNotifier) — fonte única de verdade
  utils/           conflict_checker, finance, datas/moeda em pt-BR, ids
  screens/         dashboard, agenda, clínicas, pacientes, financeiro
  widgets/         componentes compartilhados
test/              regras de conflito, financeiro, estado e testes de widget
```

Decisões:

- **Offline por padrão.** A agenda precisa abrir no corredor da clínica; tudo é
  gravado localmente em JSON, sem depender de rede ou login.
- **Estado único.** `AppState` concentra CRUD e consultas; as telas só observam,
  o que mantém as regras (conflito, repasse) fora da camada visual e testáveis.
- **Modelos imutáveis** com `copyWith` e `toJson`/`fromJson` escritos à mão,
  evitando geração de código no build.
