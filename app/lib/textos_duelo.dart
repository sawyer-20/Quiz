import 'duelo.dart';
import 'textos.dart';

/// Textos do duelo, do Daily 10 e da denúncia, nos dois idiomas.
extension TextosDuelo on T {
  String get duelos => pt ? 'Duelos' : 'Duels';
  String get duelosSub => pt
      ? 'Desafia um amigo: as mesmas 10 perguntas, cada um no seu tempo'
      : 'Challenge a friend: same 10 questions, each in their own time';
  String get daily => 'Daily 10';
  String get dailySub => pt ? 'As mesmas 10 perguntas para todos, uma vez por dia' : 'The same 10 questions for everyone, once a day';
  String get dailyFeito => pt ? 'Já jogaste o Daily 10 de hoje' : "You've played today's Daily 10";
  String get semLigacao => pt
      ? 'Os duelos e o Daily 10 precisam de internet. Verifica a ligação e tenta outra vez.'
      : 'Duels and the Daily 10 need an internet connection. Check it and try again.';
  String get semFirebase => pt ? 'Os duelos ainda não estão ligados nesta versão.' : 'Duels are not switched on in this version yet.';
  String get escolheAlcunha => pt ? 'Como te chamam?' : 'What do friends call you?';
  String get alcunhaAjuda =>
      pt ? 'A alcunha que os teus amigos vão ver (2 a 16 caracteres).' : 'The nickname your friends will see (2 to 16 characters).';
  String get alcunhaInvalida => pt ? 'Usa 2 a 16 letras ou algarismos.' : 'Use 2 to 16 letters or digits.';
  String get guardar => pt ? 'Guardar' : 'Save';
  String get novoDuelo => pt ? 'Novo duelo' : 'New duel';
  String get tenhoCodigo => pt ? 'Tenho um código' : 'I have a code';
  String get codigo => pt ? 'Código' : 'Code';
  String get entrar => pt ? 'Entrar' : 'Join';
  String get cancelar => pt ? 'Cancelar' : 'Cancel';
  String get semDuelos =>
      pt ? 'Ainda não tens duelos. Cria um e manda o código a um amigo.' : 'No duels yet. Create one and send the code to a friend.';
  String get escolheTemaDuelo => pt ? 'Tema do duelo' : 'Duel topic';
  String get partilhar => pt ? 'Partilhar código' : 'Share code';
  String get jogarMinhaVez => pt ? 'Jogar a minha vez' : 'Play my turn';
  String get verDuelo => pt ? 'Ver duelo' : 'See duel';
  String codigoDoDuelo(String c) => pt ? 'Código do duelo: $c' : 'Duel code: $c';
  String get partilhaExplica => pt
      ? 'Manda este código a um amigo. Ele abre o QUIZLUX, toca em Duelos › Tenho um código e escreve-o.'
      : 'Send this code to a friend. They open QUIZLUX, tap Duels › I have a code and type it in.';
  String mensagemConvite(String c) => pt
      ? 'Desafio-te para um duelo no QUIZLUX! Abre a app, toca em Duelos › Tenho um código e escreve: $c'
      : 'I challenge you to a QUIZLUX duel! Open the app, tap Duels › I have a code and type: $c';
  String erroDuelo(String motivo) => switch (motivo) {
    'naoExiste' => pt ? 'Não há nenhum duelo com esse código.' : 'There is no duel with that code.',
    'cheio' => pt ? 'Esse duelo já tem dois jogadores.' : 'That duel already has two players.',
    'versao' =>
      pt
          ? 'Este duelo tem perguntas que a tua versão da app não tem. Atualiza o QUIZLUX.'
          : 'This duel has questions your app version lacks. Update QUIZLUX.',
    _ => semLigacao,
  };
  String estado(EstadoDuelo e, String outro) => switch (e) {
    EstadoDuelo.semAdversario => pt ? 'À espera de adversário' : 'Waiting for an opponent',
    EstadoDuelo.tuaVez => pt ? 'É a tua vez' : 'Your turn',
    EstadoDuelo.vezDoAdversario => pt ? 'Vez de $outro' : "$outro's turn",
    EstadoDuelo.ganhaste => pt ? 'Ganhaste' : 'You won',
    EstadoDuelo.perdeste => pt ? 'Perdeste' : 'You lost',
    EstadoDuelo.empate => pt ? 'Empate' : 'Draw',
  };
  String get tu => pt ? 'Tu' : 'You';
  String nivelCurto(int n) => pt ? 'Nv. $n' : 'Lv. $n';
  String get desforra => pt ? 'Desforra' : 'Rematch';
  String get voltarDuelos => pt ? 'Voltar aos duelos' : 'Back to duels';
  String aindaNaoJogou(String a) => pt ? '$a ainda não respondeu a esta.' : "$a hasn't answered this one yet.";
  String fantasmaEsgotado(String a) => pt ? '$a: tempo esgotado' : '$a: time ran out';
  String fantasmaEscolheu(String a, String letra, String seg) => pt ? '$a escolheu $letra em $seg s' : '$a picked $letra in $seg s';
  String segundos(int ms) => (ms / 1000).toStringAsFixed(1).replaceAll('.', pt ? ',' : '.');
  String get sairTurnoTitulo => pt ? 'Sair do duelo?' : 'Leave the duel?';
  String get sairTurnoTexto => pt
      ? 'Podes continuar depois, mas a pergunta que tens à frente conta como tempo esgotado.'
      : 'You can carry on later, but the question in front of you counts as time ran out.';
  String get sair => pt ? 'Sair' : 'Leave';
  String get continuar => pt ? 'Continuar' : 'Keep playing';
  String get denunciar => pt ? 'Denunciar erro' : 'Report a mistake';
  String get denunciaTitulo => pt ? 'O que está mal nesta pergunta?' : "What's wrong with this question?";
  String motivo(String m) => switch (m) {
    'errada' => pt ? 'A resposta certa está errada' : 'The correct answer is wrong',
    'ambigua' => pt ? 'Há mais de uma resposta certa' : 'More than one answer is correct',
    'desatualizada' => pt ? 'Está desatualizada' : "It's out of date",
    'traducao' => pt ? 'O texto ou a tradução está mal' : 'The wording or translation is wrong',
    _ => pt ? 'Outro problema' : 'Something else',
  };
  String get denunciaObrigado => pt ? 'Obrigado. Vamos rever esta pergunta.' : "Thanks. We'll review this question.";
  String get resultadoDuelo => pt ? 'Duelo' : 'Duel';
  String get semAdversarioTexto =>
      pt ? 'Ainda ninguém entrou neste duelo. Manda o código a um amigo.' : 'Nobody has joined this duel yet. Send the code to a friend.';
  String esperaTexto(String a) => pt ? 'Quando $a jogar, o resultado aparece aqui.' : 'When $a plays, the result shows up here.';
  String get hoje => pt ? 'Hoje' : 'Today';
}
