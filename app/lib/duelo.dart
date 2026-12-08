import 'dart:async';
import 'dart:math';

import 'dados.dart';

/// Regras do duelo e do Daily 10 que não dependem do Firebase: códigos, escolha de perguntas,
/// pontuação, níveis e o modelo de dados que as regras do Firestore (firestore.rules) validam.
///
/// Sem Cloud Functions (só existem no plano pago), o servidor não escolhe nem corrige as perguntas.
/// Por isso: cada cliente guarda só as respostas (opção e tempo), uma de cada vez e uma só vez, e a
/// pontuação é sempre calculada a partir delas, com o banco que vem dentro da app.

const msPorPergunta = 10000;
const perguntasPorDuelo = 10;

/// Letras sem ambiguidade ao ditar ou ler (sem I, L, O, 0, 1). As regras usam a mesma expressão.
const alfabetoCodigo = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
final expressaoCodigo = RegExp(r'^[A-HJKMNP-Z2-9]{6}$');

String novoCodigo([Random? rng]) {
  final r = rng ?? Random.secure();
  return List.generate(6, (_) => alfabetoCodigo[r.nextInt(alfabetoCodigo.length)]).join();
}

/// Normaliza o que o jogador escreve: maiúsculas, sem espaços nem hífenes.
String normalizarCodigo(String s) => s.toUpperCase().replaceAll(RegExp(r'[\s\-]'), '');

/// Alcunha: 2 a 16 caracteres (letras, algarismos, espaço, ponto, hífen, sublinhado).
final expressaoAlcunha = RegExp(r"^[\p{L}\p{N}][\p{L}\p{N} ._\-]{0,14}[\p{L}\p{N}.]$", unicode: true);
bool alcunhaValida(String s) => expressaoAlcunha.hasMatch(s.trim());

/// Iniciais para o avatar: duas palavras dão duas iniciais; uma palavra dá as duas primeiras letras.
String iniciais(String alcunha) {
  final partes = alcunha.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
  if (partes.isEmpty) return '?';
  if (partes.length == 1) {
    final p = partes.first.runes.toList();
    return String.fromCharCodes(p.take(2)).toUpperCase();
  }
  return (String.fromCharCode(partes[0].runes.first) + String.fromCharCode(partes[1].runes.first)).toUpperCase();
}

/// Nível simples: sobe a cada 1000 pontos de XP (a XP é a soma dos pontos dos turnos acabados).
int nivel(int xp) => 1 + max(0, xp) ~/ 1000;

/// O mesmo critério do jogo a solo: 100 pontos pela certa e até 100 de bónus pela rapidez.
int pontosResposta(bool certa, int ms) => certa ? 100 + (msPorPergunta - ms.clamp(0, msPorPergunta)) * 100 ~/ msPorPergunta : 0;

/// Uma resposta guardada: opção escolhida (-1 = tempo esgotado) e milissegundos gastos.
class RespostaTurno {
  const RespostaTurno(this.r, this.ms);
  const RespostaTurno.esgotada() : r = -1, ms = msPorPergunta;
  final int r;
  final int ms;
  bool get esgotada => r < 0;
  Map<String, Object> paraMapa() => {'r': r, 'ms': ms};
  static RespostaTurno deMapa(Map m) => RespostaTurno((m['r'] as num).toInt(), (m['ms'] as num).toInt());
  @override
  bool operator ==(Object other) => other is RespostaTurno && other.r == r && other.ms == ms;
  @override
  int get hashCode => Object.hash(r, ms);
}

/// O turno de um jogador num duelo ou no Daily 10.
/// `vista` é a pergunta que o jogador tem à frente (as regras exigem respostas.length == vista ao responder).
class Turno {
  const Turno({required this.uid, required this.respostas, required this.vista});
  final String uid;
  final List<RespostaTurno> respostas;
  final int vista;
  bool get completo => respostas.length >= perguntasPorDuelo;

  /// A pergunta já foi mostrada e ainda não tem resposta (a app fechou a meio).
  bool get vistaSemResposta => vista == respostas.length && !completo;

  int pontos(List<Pergunta> perguntas) {
    var s = 0;
    for (var i = 0; i < respostas.length && i < perguntas.length; i++) {
      s += pontosResposta(respostas[i].r == perguntas[i].certa, respostas[i].ms);
    }
    return s;
  }

  int certas(List<Pergunta> perguntas) {
    var s = 0;
    for (var i = 0; i < respostas.length && i < perguntas.length; i++) {
      if (respostas[i].r == perguntas[i].certa) s++;
    }
    return s;
  }
}

class Perfil {
  const Perfil({required this.uid, required this.alcunha, this.xp = 0});
  final String uid;
  final String alcunha;
  final int xp;
  int get nivelAtual => nivel(xp);
}

class Duelo {
  const Duelo({
    required this.id,
    required this.criador,
    required this.convidado,
    required this.perguntas,
    required this.topico,
    required this.alcunhas,
    this.desforraDe,
    this.criadoEm,
  });
  final String id;
  final String criador;
  final String? convidado;
  final List<String> perguntas;
  final String? topico;
  final Map<String, String> alcunhas;
  final String? desforraDe;
  final DateTime? criadoEm;

  List<String> get participantes => [criador, ?convidado];
  String? adversarioDe(String uid) => uid == criador ? convidado : criador;
  String alcunhaDe(String? uid) => (uid == null ? null : alcunhas[uid]) ?? '?';
}

/// Em que ponto está um duelo, visto por um dos jogadores.
enum EstadoDuelo { semAdversario, tuaVez, vezDoAdversario, ganhaste, perdeste, empate }

EstadoDuelo estadoDuelo(Duelo d, String eu, Map<String, Turno> turnos, List<Pergunta> perguntas) {
  final meu = turnos[eu];
  final outro = d.adversarioDe(eu);
  final dele = outro == null ? null : turnos[outro];
  if (meu == null || !meu.completo) return EstadoDuelo.tuaVez;
  if (outro == null) return EstadoDuelo.semAdversario;
  if (dele == null || !dele.completo) return EstadoDuelo.vezDoAdversario;
  final a = meu.pontos(perguntas), b = dele.pontos(perguntas);
  return a > b ? EstadoDuelo.ganhaste : (a < b ? EstadoDuelo.perdeste : EstadoDuelo.empate);
}

/// As perguntas de um duelo, pela ordem guardada. Devolve null se faltar alguma (versões diferentes da app).
List<Pergunta>? resolverPerguntas(Banco banco, List<String> ids) {
  final porId = {for (final p in banco.perguntas) p.id: p};
  final r = <Pergunta>[];
  for (final id in ids) {
    final p = porId[id];
    if (p == null) return null;
    r.add(p);
  }
  return r;
}

// ---------------------------------------------------------------------------------------------
// Daily 10: as mesmas 10 perguntas para todos no mesmo dia, sem servidor.

/// Dia do Daily 10 em UTC, no formato aaaammdd (as regras comparam com request.time em UTC).
/// Em dezembro, Portugal continental está em UTC+0, por isso o dia muda à meia-noite de Lisboa.
String diaDaily(DateTime agora) {
  final u = agora.toUtc();
  return '${u.year.toString().padLeft(4, '0')}${u.month.toString().padLeft(2, '0')}${u.day.toString().padLeft(2, '0')}';
}

/// Gerador pseudoaleatório fixo (mulberry32): a mesma semente dá a mesma ordem em qualquer
/// telemóvel e versão do Dart, ao contrário de Random(seed).
class GeradorFixo {
  GeradorFixo(int semente) : _s = semente & 0xFFFFFFFF;
  int _s;
  int proximo() {
    _s = (_s + 0x6D2B79F5) & 0xFFFFFFFF;
    var t = _s;
    t = _mul32(t ^ (t >> 15), t | 1);
    t ^= (t + _mul32(t ^ (t >> 7), t | 61)) & 0xFFFFFFFF;
    return (t ^ (t >> 14)) & 0xFFFFFFFF;
  }

  static int _mul32(int a, int b) => ((a & 0xFFFFFFFF) * (b & 0xFFFFFFFF)) & 0xFFFFFFFF;
  int abaixoDe(int n) => proximo() % n;
}

/// Perguntas do Daily 10 de um dia: as elegíveis (verificadas, `daily: true`) numa ordem fixa,
/// percorridas 10 a 10 por dia. Só se repetem depois de todas terem saído.
List<Pergunta> perguntasDaily(Banco banco, String dia) {
  final elegiveis = banco.perguntas.where((p) => p.daily).toList()..sort((a, b) => a.id.compareTo(b.id));
  if (elegiveis.isEmpty) return const [];
  final g = GeradorFixo(20261216);
  for (var i = elegiveis.length - 1; i > 0; i--) {
    final j = g.abaixoDe(i + 1);
    final x = elegiveis[i];
    elegiveis[i] = elegiveis[j];
    elegiveis[j] = x;
  }
  final ano = int.parse(dia.substring(0, 4)), mes = int.parse(dia.substring(4, 6)), d = int.parse(dia.substring(6, 8));
  final indice = DateTime.utc(ano, mes, d).difference(DateTime.utc(2026, 1, 1)).inDays;
  final n = min(perguntasPorDuelo, elegiveis.length);
  return List.generate(n, (k) => elegiveis[(indice * n + k) % elegiveis.length]);
}

// ---------------------------------------------------------------------------------------------
// Serviço: o que a app pede ao servidor. A versão Firestore está em servico_firestore.dart;
// a versão em memória serve os testes e o modo sem rede.

/// Onde fica um turno: duelos/{id}/turnos/{uid} ou daily/{dia}/jogadas/{uid}.
class ChaveTurno {
  const ChaveTurno.duelo(this.id) : daily = false;
  const ChaveTurno.daily(this.id) : daily = true;
  final String id;
  final bool daily;
  @override
  bool operator ==(Object other) => other is ChaveTurno && other.id == id && other.daily == daily;
  @override
  int get hashCode => Object.hash(id, daily);
}

class ErroDuelo implements Exception {
  const ErroDuelo(this.motivo);

  /// naoExiste, cheio, proprio, rede
  final String motivo;
  @override
  String toString() => 'ErroDuelo($motivo)';
}

abstract class ServicoJogo {
  /// Identificador do jogador (conta anónima).
  String get uid;
  Future<void> entrar();

  Stream<Perfil?> perfil(String uid);
  Future<void> guardarAlcunha(String alcunha);
  Future<void> somarXp(int pontos);

  Future<Duelo> criarDuelo({required List<String> perguntas, String? topico, Duelo? desforraDe});
  Future<Duelo> entrarDuelo(String codigo);
  Stream<List<Duelo>> meusDuelos();
  Stream<Duelo?> duelo(String id);
  Stream<Map<String, Turno>> turnos(ChaveTurno chave);

  /// Mostra a pergunta i (i == 0 cria o turno).
  Future<void> abrirPergunta(ChaveTurno chave, int i);

  /// `anteriores`: as respostas já dadas neste turno (a lista é escrita inteira).
  Future<void> responder(ChaveTurno chave, int i, RespostaTurno r, {required List<RespostaTurno> anteriores});

  Future<void> denunciar({required String perguntaId, required String motivo, required String lingua});

  /// Marca o jogador como ativo hoje (D1/D7 do teste fechado).
  Future<void> registarDia();
}

/// Implementação em memória, com as mesmas verificações que as regras do Firestore fazem.
class ServicoMemoria implements ServicoJogo {
  ServicoMemoria({this.uid = 'eu', Random? rng}) : _rng = rng ?? Random(1);
  @override
  final String uid;
  final Random _rng;
  final _perfis = <String, Perfil>{};
  final _duelos = <String, Duelo>{};
  final _turnos = <ChaveTurno, Map<String, Turno>>{};
  final denuncias = <Map<String, String>>[];
  final dias = <String>{};
  final _mudou = StreamController<void>.broadcast();

  /// Outro jogador a usar o mesmo «servidor» (para testes de duelo entre dois).
  ServicoMemoria comoJogador(String outroUid) => _Partilhado(this, outroUid);

  Stream<T> _observar<T>(T Function() ler) async* {
    yield ler();
    await for (final _ in _mudou.stream) {
      yield ler();
    }
  }

  void _avisar() => _mudou.add(null);

  @override
  Future<void> entrar() async {}

  @override
  Stream<Perfil?> perfil(String u) => _observar(() => _perfis[u]);

  Future<void> _guardarAlcunha(String u, String alcunha) async {
    if (!alcunhaValida(alcunha)) throw const ErroDuelo('alcunha');
    _perfis[u] = Perfil(uid: u, alcunha: alcunha.trim(), xp: _perfis[u]?.xp ?? 0);
    _avisar();
  }

  @override
  Future<void> guardarAlcunha(String alcunha) => _guardarAlcunha(uid, alcunha);

  Future<void> _somarXp(String u, int pontos) async {
    final p = _perfis[u];
    if (p == null || pontos <= 0) return;
    _perfis[u] = Perfil(uid: u, alcunha: p.alcunha, xp: p.xp + min(pontos, 2000));
    _avisar();
  }

  @override
  Future<void> somarXp(int pontos) => _somarXp(uid, pontos);

  Future<Duelo> _criar(String u, List<String> perguntas, String? topico, Duelo? desforraDe) async {
    if (perguntas.length != perguntasPorDuelo) throw const ErroDuelo('perguntas');
    String id;
    do {
      id = novoCodigo(_rng);
    } while (_duelos.containsKey(id));
    final outro = desforraDe?.adversarioDe(u);
    final d = Duelo(
      id: id,
      criador: u,
      convidado: outro,
      perguntas: List.unmodifiable(perguntas),
      topico: topico,
      alcunhas: {u: _perfis[u]?.alcunha ?? '?', ?outro: desforraDe!.alcunhaDe(outro)},
      desforraDe: desforraDe?.id,
      criadoEm: DateTime.now(),
    );
    _duelos[id] = d;
    _avisar();
    return d;
  }

  @override
  Future<Duelo> criarDuelo({required List<String> perguntas, String? topico, Duelo? desforraDe}) =>
      _criar(uid, perguntas, topico, desforraDe);

  Future<Duelo> _entrar(String u, String codigo) async {
    final d = _duelos[normalizarCodigo(codigo)];
    if (d == null) throw const ErroDuelo('naoExiste');
    if (d.criador == u || d.convidado == u) return d;
    if (d.convidado != null) throw const ErroDuelo('cheio');
    final novo = Duelo(
      id: d.id,
      criador: d.criador,
      convidado: u,
      perguntas: d.perguntas,
      topico: d.topico,
      alcunhas: {...d.alcunhas, u: _perfis[u]?.alcunha ?? '?'},
      desforraDe: d.desforraDe,
      criadoEm: d.criadoEm,
    );
    _duelos[d.id] = novo;
    _avisar();
    return novo;
  }

  @override
  Future<Duelo> entrarDuelo(String codigo) => _entrar(uid, codigo);

  Stream<List<Duelo>> _meus(String u) => _observar(() {
    final l = _duelos.values.where((d) => d.participantes.contains(u)).toList()
      ..sort((a, b) => (b.criadoEm ?? DateTime(0)).compareTo(a.criadoEm ?? DateTime(0)));
    return l;
  });

  @override
  Stream<List<Duelo>> meusDuelos() => _meus(uid);

  @override
  Stream<Duelo?> duelo(String id) => _observar(() => _duelos[id]);

  @override
  Stream<Map<String, Turno>> turnos(ChaveTurno chave) => _observar(() => Map.of(_turnos[chave] ?? const {}));

  Future<void> _abrir(String u, ChaveTurno chave, int i) async {
    final m = _turnos.putIfAbsent(chave, () => {});
    final t = m[u];
    if (i == 0) {
      if (t != null) throw const ErroDuelo('repetido');
      if (!chave.daily && !(_duelos[chave.id]?.participantes.contains(u) ?? false)) throw const ErroDuelo('naoParticipa');
      m[u] = Turno(uid: u, respostas: const [], vista: 0);
    } else {
      if (t == null || i != t.vista + 1 || t.respostas.length != i || i >= perguntasPorDuelo) throw const ErroDuelo('ordem');
      m[u] = Turno(uid: u, respostas: t.respostas, vista: i);
    }
    _avisar();
  }

  @override
  Future<void> abrirPergunta(ChaveTurno chave, int i) => _abrir(uid, chave, i);

  Future<void> _responder(String u, ChaveTurno chave, int i, RespostaTurno r) async {
    final t = _turnos[chave]?[u];
    if (t == null || t.vista != i || t.respostas.length != i) throw const ErroDuelo('ordem');
    if (r.r < -1 || r.r > 3 || r.ms < 0 || r.ms > msPorPergunta) throw const ErroDuelo('valor');
    _turnos[chave]![u] = Turno(uid: u, respostas: List.unmodifiable([...t.respostas, r]), vista: t.vista);
    _avisar();
  }

  @override
  Future<void> responder(ChaveTurno chave, int i, RespostaTurno r, {List<RespostaTurno> anteriores = const []}) =>
      _responder(uid, chave, i, r);

  @override
  Future<void> denunciar({required String perguntaId, required String motivo, required String lingua}) async {
    denuncias.add({'pergunta': perguntaId, 'motivo': motivo, 'lingua': lingua, 'uid': uid});
  }

  @override
  Future<void> registarDia() async => dias.add('$uid/${diaDaily(DateTime.now())}');
}

class _Partilhado extends ServicoMemoria {
  _Partilhado(this._base, String uid) : super(uid: uid);
  final ServicoMemoria _base;
  @override
  Stream<Perfil?> perfil(String u) => _base.perfil(u);
  @override
  Future<void> guardarAlcunha(String alcunha) => _base._guardarAlcunha(uid, alcunha);
  @override
  Future<void> somarXp(int pontos) => _base._somarXp(uid, pontos);
  @override
  Future<Duelo> criarDuelo({required List<String> perguntas, String? topico, Duelo? desforraDe}) =>
      _base._criar(uid, perguntas, topico, desforraDe);
  @override
  Future<Duelo> entrarDuelo(String codigo) => _base._entrar(uid, codigo);
  @override
  Stream<List<Duelo>> meusDuelos() => _base._meus(uid);
  @override
  Stream<Duelo?> duelo(String id) => _base.duelo(id);
  @override
  Stream<Map<String, Turno>> turnos(ChaveTurno chave) => _base.turnos(chave);
  @override
  Future<void> abrirPergunta(ChaveTurno chave, int i) => _base._abrir(uid, chave, i);
  @override
  Future<void> responder(ChaveTurno chave, int i, RespostaTurno r, {List<RespostaTurno> anteriores = const []}) =>
      _base._responder(uid, chave, i, r);
  @override
  Future<void> denunciar({required String perguntaId, required String motivo, required String lingua}) async =>
      _base.denuncias.add({'pergunta': perguntaId, 'motivo': motivo, 'lingua': lingua, 'uid': uid});
}
