/// Textos da interface nos dois idiomas. As perguntas vêm do banco, já nos dois idiomas.
class T {
  T(this.l);
  final String l; // 'pt-PT' ou 'en-US'
  bool get pt => l == 'pt-PT';

  String get titulo => 'QUIZLUX';
  String get escolhaTopico => pt ? 'Escolhe um tópico' : 'Pick a topic';
  String get misto => pt ? 'Misto (todos os tópicos)' : 'Mixed (all topics)';
  String perguntas(int n) => pt ? '$n perguntas' : '$n questions';
  /// Perguntas disponíveis no tema (o jogo sorteia 10 delas).
  String disponiveis(int n) => pt ? '$n perguntas disponíveis' : '$n questions available';
  String progresso(int i, int n) => pt ? 'Pergunta $i de $n' : 'Question $i of $n';
  String get pontos => pt ? 'pontos' : 'points';
  String get tempoEsgotado => pt ? 'Tempo esgotado' : "Time's up";
  String get certo => pt ? 'Certo!' : 'Correct!';
  String get errado => pt ? 'Errado' : 'Wrong';
  String get seguinte => pt ? 'Seguinte' : 'Next';
  String get verResultado => pt ? 'Ver resultado' : 'See result';
  String get resultado => pt ? 'Resultado' : 'Result';
  String acertos(int a, int n) => pt ? '$a de $n certas' : '$a of $n correct';
  String get jogarOutra => pt ? 'Jogar outra vez' : 'Play again';
  String get inicio => pt ? 'Início' : 'Home';
  String get revisao => pt ? 'Revisão' : 'Review';
  String get tuaResposta => pt ? 'A tua resposta' : 'Your answer';
  String get tempoMedio => pt ? 'Tempo médio' : 'Avg. time';
  String get melhorSerie => pt ? 'Melhor série' : 'Best streak';
  String get certasRotulo => pt ? 'Certas' : 'Correct';
  String get fontes => pt ? 'Fontes' : 'Sources';
  String get voltarInicio => pt ? 'Voltar ao início' : 'Back to home';
  String get proximaPergunta => pt ? 'Seguinte' : 'Next';
  String get porque => pt ? 'Porquê?' : 'Why?';
  String get respostaCerta => pt ? 'Resposta certa' : 'Correct answer';
  String get semExplicacao => pt ? 'Esta pergunta não tem explicação.' : 'This question has no explanation.';
  String get creditos => pt ? 'Créditos' : 'Credits';
  String get fechar => pt ? 'Fechar' : 'Close';
  /// Atribuição exigida pela CC BY-SA 4.0 (título/origem, autor, licença e indicação de alterações).
  /// Licença confirmada em opentdb.com/api_config.php a 07/12/2026: «All data provided by the API is available
  /// under the Creative Commons Attribution-ShareAlike 4.0 International License».
  String get atribuicaoOpenTdb => pt
      ? 'Pergunta do Open Trivia DB (opentdb.com), dos seus contribuidores, com licença CC BY-SA 4.0 '
          '(creativecommons.org/licenses/by-sa/4.0). Traduzida automaticamente e adaptada pelo QUIZLUX.'
      : 'Question from Open Trivia DB (opentdb.com), by its contributors, licensed under CC BY-SA 4.0 '
          '(creativecommons.org/licenses/by-sa/4.0). Adapted by QUIZLUX.';
  List<String> get textoCreditos => pt
      ? [
          'Perguntas do Open Trivia DB (opentdb.com), criadas pelos seus contribuidores e disponíveis com a licença '
              'Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0, '
              'creativecommons.org/licenses/by-sa/4.0). O QUIZLUX traduziu-as automaticamente para pt-PT, '
              'adaptou-as e auditou-as por amostra. As adaptações são partilhadas na mesma licença.',
          'Perguntas geradas a partir do Wikidata (wikidata.org), com dados em domínio público (CC0).',
          'Perguntas verificadas pelo QUIZLUX, com as fontes indicadas no ecrã «Porquê».',
        ]
      : [
          'Questions from Open Trivia DB (opentdb.com), created by its contributors and available under the '
              'Creative Commons Attribution-ShareAlike 4.0 International licence (CC BY-SA 4.0, '
              'creativecommons.org/licenses/by-sa/4.0). QUIZLUX machine-translated them into pt-PT, adapted them '
              'and audited them by sample. The adaptations are shared under the same licence.',
          'Questions generated from Wikidata (wikidata.org), with data in the public domain (CC0).',
          'Questions verified by QUIZLUX, with their sources shown on the «Why?» screen.',
        ];
  String get tagline => 'THE GAME OF KNOWLEDGE';
  String perguntaDe(int i, int n) => pt ? 'PERGUNTA $i DE $n' : 'QUESTION $i OF $n';
  String get idioma => pt ? 'Idioma' : 'Language';
  String get avisoBanco => pt
      ? 'Versão de demonstração. Inclui perguntas do Open Trivia DB (opentdb.com, licença CC BY-SA 4.0), '
          'traduzidas automaticamente e auditadas por amostra, e perguntas geradas a partir do Wikidata (CC0).'
      : 'Demo version. Includes questions from Open Trivia DB (opentdb.com, CC BY-SA 4.0 licence), '
          'machine-translated and sample-audited, and questions generated from Wikidata (CC0).';

  String topico(String t) {
    const pt_ = {
      'General Knowledge': 'Cultura geral',
      'Geography': 'Geografia',
      'World History': 'História',
      'Science': 'Ciência',
      'Technology': 'Tecnologia',
      'Space': 'Espaço',
      'Movies': 'Cinema',
      'Music': 'Música',
      'Football': 'Futebol',
      'Sports': 'Desporto',
      'Video Games': 'Videojogos',
      'Nature & Animals': 'Natureza e animais',
    };
    return pt ? (pt_[t] ?? t) : t;
  }
}
