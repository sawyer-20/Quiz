import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quizlux/dados.dart';
import 'package:quizlux/duelo.dart';

Banco bancoDoDisco() {
  final r = <Pergunta>[];
  for (final f in ['assets/perguntas.json', 'assets/importadas.json']) {
    for (final e in jsonDecode(File(f).readAsStringSync()) as List) {
      final m = e as Map<String, dynamic>;
      r.add(
        Pergunta(
          m['id'] as String,
          m['topic'] as String,
          m['difficulty'] as int,
          m['correct'] as int,
          Map<String, dynamic>.from(m['text'] as Map),
          List<String>.from((m['sources'] ?? const []) as List),
          m['daily'] == true && m['pendente'] != true && m['importada'] != true,
        ),
      );
    }
  }
  return Banco(r);
}

void main() {
  final banco = bancoDoDisco();

  test('códigos: 6 letras do alfabeto sem ambiguidades, iguais à expressão das regras', () {
    final rng = Random(3);
    for (var i = 0; i < 2000; i++) {
      final c = novoCodigo(rng);
      expect(expressaoCodigo.hasMatch(c), isTrue, reason: c);
      expect(c.contains(RegExp('[IL01O]')), isFalse);
    }
    expect(normalizarCodigo(' abc-234 '), 'ABC234');
  });

  test('alcunhas e iniciais', () {
    expect(alcunhaValida('Ana'), isTrue);
    expect(alcunhaValida('João Zé'), isTrue);
    expect(alcunhaValida('x'), isFalse);
    expect(alcunhaValida('nome-com-mais-de-16'), isFalse);
    expect(alcunhaValida(' -Ana'), isFalse);
    expect(iniciais('João Zé'), 'JZ');
    expect(iniciais('rui'), 'RU');
  });

  test('pontos: o mesmo critério do jogo a solo', () {
    expect(pontosResposta(true, 0), 200);
    expect(pontosResposta(true, 10000), 100);
    expect(pontosResposta(true, 2500), 175);
    expect(pontosResposta(false, 100), 0);
    expect(nivel(0), 1);
    expect(nivel(2999), 3);
  });

  test('Daily 10: igual para todos no mesmo dia, 10 diferentes, só verificadas', () {
    final a = perguntasDaily(banco, '20261216');
    final b = perguntasDaily(bancoDoDisco(), '20261216');
    expect(a.map((p) => p.id), b.map((p) => p.id));
    expect(a.length, 10);
    expect(a.map((p) => p.id).toSet().length, 10);
    expect(a.every((p) => p.daily && !p.id.startsWith('otdb') && !p.id.startsWith('wd-')), isTrue);
    expect(perguntasDaily(banco, '20261217').map((p) => p.id), isNot(a.map((p) => p.id)));
    expect(diaDaily(DateTime.utc(2026, 12, 16, 23, 59)), '20261216');
  });

  test('Daily 10: sem repetições até esgotar as elegíveis', () {
    final n = banco.perguntas.where((p) => p.daily).length;
    final dias = n ~/ 10;
    final vistas = <String>{};
    for (var d = 0; d < dias; d++) {
      final dia = diaDaily(DateTime.utc(2026, 12, 16).add(Duration(days: d)));
      for (final p in perguntasDaily(banco, dia)) {
        expect(vistas.add(p.id), isTrue, reason: 'repetida em $dia');
      }
    }
  });

  test('duelo entre dois jogadores: entrar, turnos, resultado e desforra', () async {
    final ana = ServicoMemoria(uid: 'ana');
    final rui = ana.comoJogador('rui');
    await ana.guardarAlcunha('Ana');
    await rui.guardarAlcunha('Rui');
    final ids = banco.sortear(topico: 'Football').map((p) => p.id).toList();
    final d = await ana.criarDuelo(perguntas: ids, topico: 'Football');
    expect(expressaoCodigo.hasMatch(d.id), isTrue);
    await expectLater(ana.comoJogador('ana').entrarDuelo('ZZZZZZ'), throwsA(isA<ErroDuelo>()));
    final d2 = await rui.entrarDuelo(d.id.toLowerCase());
    expect(d2.participantes, ['ana', 'rui']);
    await expectLater(ana.comoJogador('eva').entrarDuelo(d.id), throwsA(isA<ErroDuelo>()));

    final perguntas = resolverPerguntas(banco, ids)!;
    final chave = ChaveTurno.duelo(d.id);
    Future<void> jogar(ServicoMemoria s, bool acerta) async {
      for (var i = 0; i < 10; i++) {
        await s.abrirPergunta(chave, i);
        final p = perguntas[i];
        await s.responder(chave, i, RespostaTurno(acerta ? p.certa : (p.certa + 1) % 4, 3000));
      }
    }

    await jogar(ana, true);
    await expectLater(ana.responder(chave, 9, const RespostaTurno(0, 1)), throwsA(isA<ErroDuelo>()));
    var t = await ana.turnos(chave).first;
    expect(estadoDuelo(d2, 'ana', t, perguntas), EstadoDuelo.vezDoAdversario);
    expect(estadoDuelo(d2, 'rui', t, perguntas), EstadoDuelo.tuaVez);
    await jogar(rui, false);
    t = await ana.turnos(chave).first;
    expect(t['ana']!.pontos(perguntas), 1700);
    expect(estadoDuelo(d2, 'ana', t, perguntas), EstadoDuelo.ganhaste);
    expect(estadoDuelo(d2, 'rui', t, perguntas), EstadoDuelo.perdeste);

    final des = await rui.criarDuelo(perguntas: ids.reversed.toList(), topico: 'Football', desforraDe: d2);
    expect(des.participantes, ['rui', 'ana']);
    expect(des.alcunhaDe('ana'), 'Ana');
    expect((await ana.meusDuelos().first).length, 2);
  });

  test('turno interrompido: a pergunta vista sem resposta conta como tempo esgotado', () async {
    final s = ServicoMemoria(uid: 'ana');
    const chave = ChaveTurno.daily('20261216');
    await s.abrirPergunta(chave, 0);
    final t = (await s.turnos(chave).first)['ana']!;
    expect(t.vistaSemResposta, isTrue);
    await s.responder(chave, 0, const RespostaTurno.esgotada());
    await expectLater(s.abrirPergunta(chave, 0), throwsA(isA<ErroDuelo>()));
    await expectLater(s.abrirPergunta(chave, 2), throwsA(isA<ErroDuelo>()));
  });
}
