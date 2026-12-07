import 'dart:convert';
import 'dart:io';

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quizlux/dados.dart';
import 'package:quizlux/main.dart';
import 'package:quizlux/tema.dart';

/// Lê o banco da app diretamente do disco (o rootBundle não é preciso neste teste).
Banco bancoDoDisco() {
  final l = jsonDecode(File('assets/perguntas.json').readAsStringSync()) as List;
  return Banco(l.map((e) {
    final m = e as Map<String, dynamic>;
    return Pergunta(m['id'] as String, m['topic'] as String, m['difficulty'] as int, m['correct'] as int,
        Map<String, dynamic>.from(m['text'] as Map), List<String>.from((m['sources'] ?? const []) as List));
  }).toList());
}

/// O banco completo da app (verificadas + importadas), como o ecrã inicial o carrega.
Banco bancoCompletoDoDisco() {
  final r = <Pergunta>[];
  for (final f in ['assets/perguntas.json', 'assets/importadas.json']) {
    final l = jsonDecode(File(f).readAsStringSync()) as List;
    r.addAll(l.map((e) {
      final m = e as Map<String, dynamic>;
      return Pergunta(m['id'] as String, m['topic'] as String, m['difficulty'] as int, m['correct'] as int,
          Map<String, dynamic>.from(m['text'] as Map), List<String>.from((m['sources'] ?? const []) as List));
    }));
  }
  return Banco(r);
}

/// Carrega as letras verdadeiras: sem ela, o teste mede o texto com a letra de teste e os tamanhos não batem certo.
Future<void> carregarFontes() async {
  const fontes = {
    'Manrope': ['Manrope_400Regular', 'Manrope_500Medium', 'Manrope_600SemiBold', 'Manrope_700Bold', 'Manrope_800ExtraBold'],
    'CormorantGaramond': ['CormorantGaramond_500Medium', 'CormorantGaramond_600SemiBold', 'CormorantGaramond_700Bold'],
  };
  for (final e in fontes.entries) {
    final fl = FontLoader(e.key);
    for (final f in e.value) {
      fl.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    }
    await fl.load();
  }
}

void main() {
  setUpAll(carregarFontes);
  testesEstados();

  testWidgets('o botão PT/EN muda o idioma do ecrã inicial', (t) async {
    await t.pumpWidget(const QuizluxApp());
    await t.pump(const Duration(milliseconds: 1500)); // fim do splash
    for (var i = 0; i < 50 && find.text('Escolhe um tópico').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await t.pump(const Duration(milliseconds: 50));
    }
    await t.pumpAndSettle(); // fim da transição do splash para o início
    expect(find.text('Escolhe um tópico'), findsOneWidget);

    // Cartões com ícone por tema e o número de perguntas disponíveis (não o máximo de 10 por jogo).
    final b = bancoCompletoDoDisco();
    expect(find.text('${b.perguntas.length} perguntas disponíveis'), findsOneWidget);
    expect(find.byIcon(Icons.shuffle_rounded), findsOneWidget);
    expect(find.text('${b.topicos()['Movies']} perguntas disponíveis'), findsWidgets);
    expect(find.byIcon(Icons.movie_rounded), findsOneWidget);

    await t.tap(find.text('EN'));
    await t.pumpAndSettle();
    expect(find.text('Pick a topic'), findsOneWidget);
    expect(find.text('${b.perguntas.length} questions available'), findsOneWidget);
    expect(find.text('Escolhe um tópico'), findsNothing);

    await t.tap(find.text('PT'));
    await t.pumpAndSettle();
    expect(find.text('Escolhe um tópico'), findsOneWidget);
  });

  // Ecrãs pequenos e letra do sistema aumentada: nenhum texto pode ficar cortado.
  const casos = [
    (Size(320, 568), 1.0),
    (Size(360, 640), 1.0),
    (Size(360, 640), 1.3),
    (Size(360, 800), 1.3),
  ];
  for (final (tamanho, escala) in casos) {
    testWidgets('jogo sem texto cortado em ${tamanho.width.toInt()}x${tamanho.height.toInt()}, letra x$escala', (t) async {
      t.view.physicalSize = tamanho * 3;
      t.view.devicePixelRatio = 3;
      t.platformDispatcher.textScaleFactorTestValue = escala;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final banco = bancoDoDisco();
      final falhas = <String>[];
      for (final lingua in ['pt-PT', 'en-US']) {
        for (final p in banco.perguntas) {
          // Árvore nova em cada pergunta: o Flutter só avisa uma vez por objeto cortado.
          await t.pumpWidget(const SizedBox());
          await t.pumpWidget(MaterialApp(theme: temaQuizlux(), home: EcraJogo(perguntas: [p], lingua: lingua, banco: banco, topico: null)));
          if (t.takeException() != null) falhas.add('${p.id} $lingua antes de responder');
          await t.tap(find.byKey(const Key('opcao_0')));
          await t.pumpAndSettle();
          if (t.takeException() != null) falhas.add('${p.id} $lingua depois de responder');
          expect(find.byType(FilledButton), findsOneWidget);
        }
      }
      await t.pumpWidget(const SizedBox());
      expect(falhas, isEmpty);
    });
  }
}

/// Cor de fundo e da borda do cartão da opção k.
(Color?, Color?) coresDaOpcao(WidgetTester t, int k) {
  final c = t.widget<AnimatedContainer>(find.byKey(Key('estado_$k')));
  final d = c.decoration! as BoxDecoration;
  return (d.color, (d.border! as Border).top.color);
}

/// Pergunta sintética: a certa é a C (índice 2).
Pergunta perguntaDeTeste() => Pergunta('Q-teste', 'Science', 1, 2, {
      'pt-PT': {'q': 'Pergunta?', 'o': ['Um', 'Dois', 'Três', 'Quatro'], 'e': 'Explicação.'},
      'en-US': {'q': 'Question?', 'o': ['One', 'Two', 'Three', 'Four'], 'e': 'Explanation.'},
    });

void testesEstados() {
  Future<void> abrir(WidgetTester t) async {
    final p = perguntaDeTeste();
    await t.pumpWidget(MaterialApp(theme: temaQuizlux(), home: EcraJogo(perguntas: [p], lingua: 'pt-PT', banco: Banco([p]), topico: null)));
  }

  testWidgets('resposta errada: a tua a vermelho, a certa a verde, as restantes a azul neutro', (t) async {
    await abrir(t);
    await t.tap(find.byKey(const Key('opcao_0')));
    await t.pumpAndSettle();
    expect(coresDaOpcao(t, 0).$2, Cores.errado);
    expect(coresDaOpcao(t, 2).$2, Cores.certo);
    for (final k in [1, 3]) {
      expect(coresDaOpcao(t, k).$1, Cores.azul.withValues(alpha: 0.08));
    }
    expect(find.text('A tua resposta'), findsOneWidget);
    expect(find.text('Certo'), findsOneWidget);
  });

  testWidgets('resposta certa: verde e as restantes a azul neutro', (t) async {
    await abrir(t);
    await t.tap(find.byKey(const Key('opcao_2')));
    await t.pumpAndSettle();
    expect(coresDaOpcao(t, 2).$2, Cores.certo);
    for (final k in [0, 1, 3]) {
      expect(coresDaOpcao(t, k).$1, Cores.azul.withValues(alpha: 0.08));
    }
    expect(find.text('A tua resposta'), findsNothing);
  });

  testWidgets('tempo esgotado: a certa a verde e as restantes a azul neutro', (t) async {
    await abrir(t);
    await t.pump(const Duration(seconds: 11));
    await t.pumpAndSettle();
    expect(find.text('Tempo esgotado'), findsOneWidget);
    expect(coresDaOpcao(t, 2).$2, Cores.certo);
    for (final k in [0, 1, 3]) {
      expect(coresDaOpcao(t, k).$1, Cores.azul.withValues(alpha: 0.08));
    }
  });

  testWidgets('cronómetro: impulso de urgência só nos últimos 3 segundos', (t) async {
    await abrir(t);
    await t.pump(const Duration(seconds: 6)); // restam 4
    expect(find.byKey(const ValueKey('urgencia_4')), findsNothing);
    await t.pump(const Duration(seconds: 1)); // restam 3
    expect(find.byKey(const ValueKey('urgencia_3')), findsOneWidget);
    await t.pump(const Duration(milliseconds: 100));
    final escala = t.widget<Transform>(find.descendant(of: find.byKey(const ValueKey('urgencia_3')), matching: find.byType(Transform)).first);
    expect(escala.transform.getMaxScaleOnAxis(), greaterThan(1.0));
    await t.pump(const Duration(seconds: 1)); // restam 2
    expect(find.byKey(const ValueKey('urgencia_2')), findsOneWidget);
    await t.pump(const Duration(seconds: 3));
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('pontuação em destaque: sobe até ao total depois de uma certa', (t) async {
    await abrir(t);
    expect(t.widget<Text>(find.byKey(const Key('pontos_valor'))).data, '0');
    await t.tap(find.byKey(const Key('opcao_2')));
    await t.pumpAndSettle();
    final n = int.parse(t.widget<Text>(find.byKey(const Key('pontos_valor'))).data!);
    expect(n, greaterThanOrEqualTo(100));
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('fonte fora do jogo; atribuição Open Trivia DB no ecrã Porquê', (t) async {
    final p = Pergunta('Q-otdb', 'Science', 1, 0, {
      'pt-PT': {'q': 'O que é H2O?', 'o': ['Água', 'Ar', 'Sal', 'Ferro'], 'e': ''},
      'en-US': {'q': 'What is H2O?', 'o': ['Water', 'Air', 'Salt', 'Iron'], 'e': ''},
    }, ['https://opentdb.com/']);
    await t.pumpWidget(MaterialApp(theme: temaQuizlux(), home: EcraJogo(perguntas: [p], lingua: 'pt-PT', banco: Banco([p]), topico: null)));
    await t.tap(find.byKey(const Key('opcao_0')));
    await t.pumpAndSettle();
    expect(find.textContaining('Fontes'), findsNothing);
    expect(find.textContaining('opentdb.com'), findsNothing);
    await t.tap(find.byKey(const Key('porque')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('atribuicao_opentdb')), findsOneWidget);
    expect(find.textContaining('CC BY-SA 4.0'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('pergunta verificada: fontes no ecrã Porquê, sem atribuição Open Trivia DB', (t) async {
    final p = Pergunta('Q-v', 'Science', 1, 2, {
      'pt-PT': {'q': 'Pergunta?', 'o': ['Um', 'Dois', 'Três', 'Quatro'], 'e': 'Explicação.'},
      'en-US': {'q': 'Question?', 'o': ['One', 'Two', 'Three', 'Four'], 'e': 'Explanation.'},
    }, ['https://www.nasa.gov/x']);
    await t.pumpWidget(MaterialApp(theme: temaQuizlux(), home: EcraJogo(perguntas: [p], lingua: 'pt-PT', banco: Banco([p]), topico: null)));
    await t.tap(find.byKey(const Key('opcao_2')));
    await t.pumpAndSettle();
    expect(find.textContaining('nasa.gov'), findsNothing);
    await t.tap(find.byKey(const Key('porque')));
    await t.pumpAndSettle();
    expect(find.text('Fontes: nasa.gov'), findsOneWidget);
    expect(find.byKey(const Key('atribuicao_opentdb')), findsNothing);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('créditos com a atribuição do Open Trivia DB nos dois idiomas', (t) async {
    for (final l in ['pt-PT', 'en-US']) {
      await t.pumpWidget(MaterialApp(theme: temaQuizlux(), home: EcraCreditos(lingua: l)));
      expect(find.textContaining('Open Trivia DB (opentdb.com)'), findsOneWidget);
      expect(find.textContaining('CC BY-SA 4.0'), findsOneWidget);
    }
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('a mudança de estado dura 200 ms', (t) async {
    await abrir(t);
    await t.tap(find.byKey(const Key('opcao_0')));
    await t.pump();
    expect(t.widget<AnimatedContainer>(find.byKey(const Key('estado_0'))).duration, const Duration(milliseconds: 200));
    // A meio da transição, a borda da tua resposta ainda não chegou ao vermelho.
    await t.pump(const Duration(milliseconds: 100));
    final meio = t.renderObject<RenderDecoratedBox>(
        find.descendant(of: find.byKey(const Key('estado_0')), matching: find.byType(DecoratedBox)).first);
    expect(((meio.decoration as BoxDecoration).border! as Border).top.color, isNot(Cores.errado));
    await t.pumpAndSettle();
    await t.pumpWidget(const SizedBox());
  });
}
