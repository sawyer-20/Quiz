import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quizlux/dados.dart';
import 'package:quizlux/duelo.dart';
import 'package:quizlux/ecras_duelo.dart';
import 'package:quizlux/main.dart';
import 'package:quizlux/tema.dart';

import 'duelo_test.dart' show bancoDoDisco;
import 'ecras_test.dart' show carregarFontes;

Widget app(ServicoJogo s, Widget home) => Ligacao(
      servico: s,
      obter: () async => s,
      child: MaterialApp(theme: temaQuizlux(), home: home),
    );

/// Joga as perguntas que faltam, sempre na opção [opcao].
Future<void> jogarAte(WidgetTester t, {int opcao = 0, void Function(int i)? depois}) async {
  for (var i = 0; i < 10; i++) {
    if (find.byKey(Key('opcao_$opcao')).evaluate().isEmpty) break;
    await t.tap(find.byKey(Key('opcao_$opcao')));
    await t.pumpAndSettle();
    depois?.call(i);
    await t.tap(find.byType(FilledButton).last);
    await t.pumpAndSettle();
  }
}

void main() {
  setUpAll(carregarFontes);
  final banco = bancoDoDisco();

  setUp(() {});

  testWidgets('duelo completo: criar, partilhar código, entrar, fantasma, resultado e desforra', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final ana = ServicoMemoria(uid: 'ana');
    final rui = ana.comoJogador('rui');
    await ana.guardarAlcunha('Ana Paula');
    await rui.guardarAlcunha('Rui');

    // A Ana cria um duelo de futebol e joga a vez dela.
    await t.pumpWidget(app(ana, EcraDuelos(servico: ana, banco: banco, lingua: 'pt-PT')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('novo_duelo')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('tema_Football')));
    await t.pumpAndSettle();
    final codigo = (t.widget<SelectableText>(find.byKey(const Key('codigo_duelo')))).data!;
    expect(expressaoCodigo.hasMatch(codigo), isTrue);
    await t.tap(find.byKey(const Key('jogar_minha_vez')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('cabecalho_duelo')), findsOneWidget);
    expect(find.text('AP'), findsOneWidget); // avatar de iniciais
    await jogarAte(t, opcao: 0);
    expect(find.text('À espera de adversário'), findsOneWidget);

    // O Rui entra com o código e vê, depois de cada resposta, o que a Ana fez.
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(app(rui, EcraDuelos(servico: rui, banco: banco, lingua: 'pt-PT')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('tenho_codigo')));
    await t.pumpAndSettle();
    await t.enterText(find.byKey(const Key('campo_codigo')), codigo.toLowerCase());
    await t.tap(find.byKey(const Key('entrar_codigo')));
    await t.pumpAndSettle();
    expect(find.text('Ana Paula'), findsWidgets); // cabeçalho com a alcunha do adversário
    final fantasmas = <String>[];
    await jogarAte(t, opcao: 1, depois: (_) => fantasmas.add(t.widget<Text>(find.descendant(of: find.byKey(const Key('fantasma')), matching: find.byType(Text))).data!));
    expect(fantasmas.length, 10);
    expect(fantasmas.every((f) => f.startsWith('Ana Paula escolheu A em ')), isTrue, reason: fantasmas.first);
    final estado = t.widget<Text>(find.byKey(const Key('estado_duelo'))).data;
    expect(['Ganhaste', 'Perdeste', 'Empate'], contains(estado));

    // Desforra: duelo novo com a Ana já lá dentro; o Rui joga logo.
    await t.tap(find.byKey(const Key('desforra')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('cabecalho_duelo')), findsOneWidget);
    final duelosAna = await ana.meusDuelos().first;
    expect(duelosAna.length, 2);
    expect(duelosAna.firstWhere((d) => d.id != codigo).desforraDe, codigo);
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('sair a meio do turno pede confirmação e a pergunta à vista conta como esgotada', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final ana = ServicoMemoria(uid: 'ana');
    await ana.guardarAlcunha('Ana');
    final ids = banco.sortear(n: 10).map((p) => p.id).toList();
    final d = await ana.criarDuelo(perguntas: ids);
    await t.pumpWidget(app(ana, EcraDuelos(servico: ana, banco: banco, lingua: 'pt-PT')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key('duelo_${d.id}')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('opcao_2')));
    await t.pumpAndSettle();
    await t.tap(find.byType(FilledButton).last); // abre a pergunta 2
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Início'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('confirmar_sair')));
    await t.pumpAndSettle();
    var turno = (await ana.turnos(ChaveTurno.duelo(d.id)).first)['ana']!;
    expect((turno.respostas.length, turno.vista), (1, 1));
    // Volta: a pergunta 2 fica como tempo esgotado e o jogo continua na 3.
    await t.pumpWidget(app(ana, EcraDuelos(servico: ana, banco: banco, lingua: 'pt-PT')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(Key('duelo_${d.id}')));
    await t.pumpAndSettle();
    expect(find.text('PERGUNTA 3 DE 10'), findsOneWidget);
    turno = (await ana.turnos(ChaveTurno.duelo(d.id)).first)['ana']!;
    expect(turno.respostas[1], const RespostaTurno.esgotada());
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
  });

  testWidgets('Daily 10: joga uma vez; a segunda entrada mostra o resultado', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    addTearDown(t.view.reset);
    final ana = ServicoMemoria(uid: 'ana');
    await ana.guardarAlcunha('Ana');
    late BuildContext ctx;
    await t.pumpWidget(app(ana, Builder(builder: (c) {
      ctx = c;
      return const Scaffold();
    })));
    jogarDaily(ctx, servico: ana, banco: banco, lingua: 'pt-PT');
    await t.pumpAndSettle();
    expect(find.text('DAILY 10 · HOJE'), findsOneWidget);
    await jogarAte(t, opcao: 0);
    expect(find.byKey(const Key('pontos_daily')), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(app(ana, Builder(builder: (c) {
      ctx = c;
      return const Scaffold();
    })));
    jogarDaily(ctx, servico: ana, banco: banco, lingua: 'pt-PT');
    await t.pumpAndSettle();
    expect(find.byKey(const Key('pontos_daily')), findsOneWidget);
    expect(find.byKey(const Key('opcao_0')), findsNothing);
  });

  testWidgets('denúncia de uma pergunta vai para o servidor', (t) async {
    final ana = ServicoMemoria(uid: 'ana');
    final p = banco.perguntas.first;
    await t.pumpWidget(app(ana, EcraJogo(perguntas: [p], lingua: 'pt-PT', banco: Banco([p]), topico: null)));
    await t.tap(find.byKey(const Key('denunciar')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('motivo_errada')));
    await t.pumpAndSettle();
    expect(ana.denuncias.single, {'pergunta': p.id, 'motivo': 'errada', 'lingua': 'pt-PT', 'uid': 'ana'});
    expect(find.text('Obrigado. Vamos rever esta pergunta.'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
