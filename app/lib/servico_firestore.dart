import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'duelo.dart';

/// O ServicoJogo sobre o Firestore. Cada escrita corresponde a um caso das regras em
/// firebase/firestore.rules (testadas no emulador em firebase/teste/regras.test.mjs).
class ServicoFirestore implements ServicoJogo {
  ServicoFirestore({FirebaseFirestore? db, FirebaseAuth? auth})
    : _db = db ?? FirebaseFirestore.instance,
      _auth = auth ?? FirebaseAuth.instance;
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  @override
  String get uid => _auth.currentUser!.uid;

  @override
  Future<void> entrar() async {
    if (_auth.currentUser == null) await _auth.signInAnonymously();
  }

  DocumentReference<Map<String, dynamic>> _jogador(String u) => _db.doc('jogadores/$u');

  @override
  Stream<Perfil?> perfil(String u) => _jogador(u).snapshots().map((s) {
    final m = s.data();
    if (m == null) return null;
    return Perfil(uid: u, alcunha: m['alcunha'] as String? ?? '?', xp: (m['xp'] as num?)?.toInt() ?? 0);
  });

  @override
  Future<void> guardarAlcunha(String alcunha) async {
    final a = alcunha.trim();
    if (!alcunhaValida(a)) throw const ErroDuelo('alcunha');
    final ref = _jogador(uid);
    final atual = await ref.get();
    if (atual.exists) {
      await ref.update({'alcunha': a});
    } else {
      await ref.set({'alcunha': a, 'xp': 0, 'xpEm': FieldValue.serverTimestamp(), 'criadoEm': FieldValue.serverTimestamp()});
    }
  }

  @override
  Future<void> somarXp(int pontos) async {
    if (pontos <= 0) return;
    // As regras limitam a 2000 por soma e a uma soma a cada 10 s; se falhar, a XP fica por somar.
    try {
      await _jogador(uid).update({'xp': FieldValue.increment(pontos > 2000 ? 2000 : pontos), 'xpEm': FieldValue.serverTimestamp()});
    } on FirebaseException catch (_) {}
  }

  Duelo _dueloDe(DocumentSnapshot<Map<String, dynamic>> s) {
    final m = s.data()!;
    return Duelo(
      id: s.id,
      criador: m['criador'] as String,
      convidado: m['convidado'] as String?,
      perguntas: List<String>.from(m['perguntas'] as List),
      topico: m['topico'] as String?,
      alcunhas: Map<String, String>.from((m['alcunhas'] as Map?) ?? const {}),
      desforraDe: m['desforraDe'] as String?,
      criadoEm: (m['criadoEm'] as Timestamp?)?.toDate(),
    );
  }

  Future<String> _minhaAlcunha() async => ((await _jogador(uid).get()).data()?['alcunha'] as String?) ?? '?';

  @override
  Future<Duelo> criarDuelo({required List<String> perguntas, String? topico, Duelo? desforraDe}) async {
    final eu = uid;
    final alcunha = await _minhaAlcunha();
    final outro = desforraDe?.adversarioDe(eu);
    for (var tentativa = 0; tentativa < 5; tentativa++) {
      final ref = _db.collection('duelos').doc(novoCodigo());
      try {
        await _db.runTransaction((tx) async {
          if ((await tx.get(ref)).exists) throw const ErroDuelo('ocupado');
          tx.set(ref, {
            'criador': eu,
            'convidado': outro,
            'participantes': [eu, ?outro],
            'perguntas': perguntas,
            'topico': topico,
            'alcunhas': {eu: alcunha, ?outro: desforraDe!.alcunhaDe(outro)},
            'desforraDe': desforraDe?.id,
            'criadoEm': FieldValue.serverTimestamp(),
          });
        });
        return _dueloDe(await ref.get());
      } on ErroDuelo catch (e) {
        if (e.motivo != 'ocupado') rethrow;
      }
    }
    throw const ErroDuelo('rede');
  }

  @override
  Future<Duelo> entrarDuelo(String codigo) async {
    final c = normalizarCodigo(codigo);
    if (!expressaoCodigo.hasMatch(c)) throw const ErroDuelo('naoExiste');
    final ref = _db.collection('duelos').doc(c);
    final eu = uid;
    final alcunha = await _minhaAlcunha();
    return _db.runTransaction((tx) async {
      final s = await tx.get(ref);
      if (!s.exists) throw const ErroDuelo('naoExiste');
      final d = _dueloDe(s);
      if (d.participantes.contains(eu)) return d;
      if (d.convidado != null) throw const ErroDuelo('cheio');
      tx.update(ref, {
        'convidado': eu,
        'participantes': [d.criador, eu],
        'alcunhas.$eu': alcunha,
      });
      return Duelo(
        id: d.id,
        criador: d.criador,
        convidado: eu,
        perguntas: d.perguntas,
        topico: d.topico,
        alcunhas: {...d.alcunhas, eu: alcunha},
        desforraDe: d.desforraDe,
        criadoEm: d.criadoEm,
      );
    });
  }

  @override
  Stream<List<Duelo>> meusDuelos() => _db
      .collection('duelos')
      .where('participantes', arrayContains: uid)
      .snapshots()
      .map((q) => q.docs.map(_dueloDe).toList()..sort((a, b) => (b.criadoEm ?? DateTime(9999)).compareTo(a.criadoEm ?? DateTime(9999))));

  @override
  Stream<Duelo?> duelo(String id) => _db.doc('duelos/$id').snapshots().map((s) => s.exists ? _dueloDe(s) : null);

  CollectionReference<Map<String, dynamic>> _colecao(ChaveTurno c) =>
      c.daily ? _db.collection('daily/${c.id}/jogadas') : _db.collection('duelos/${c.id}/turnos');

  @override
  Stream<Map<String, Turno>> turnos(ChaveTurno chave) {
    // No Daily 10 só interessa o próprio turno (e não se descarregam os dos outros).
    if (chave.daily) {
      return _colecao(chave).doc(uid).snapshots().map((s) => s.exists ? {uid: _turnoDe(s.id, s.data()!)} : <String, Turno>{});
    }
    return _colecao(chave).snapshots().map((q) => {for (final d in q.docs) d.id: _turnoDe(d.id, d.data())});
  }

  Turno _turnoDe(String u, Map<String, dynamic> m) => Turno(
    uid: u,
    respostas: ((m['respostas'] as List?) ?? const []).map((e) => RespostaTurno.deMapa(e as Map)).toList(),
    vista: (m['vista'] as num?)?.toInt() ?? 0,
  );

  @override
  Future<void> abrirPergunta(ChaveTurno chave, int i) async {
    final ref = _colecao(chave).doc(uid);
    if (i == 0) {
      await ref.set({'respostas': <Object>[], 'vista': 0, 'vistaEm': FieldValue.serverTimestamp(), 'inicio': FieldValue.serverTimestamp()});
    } else {
      await ref.update({'vista': i, 'vistaEm': FieldValue.serverTimestamp()});
    }
  }

  @override
  Future<void> responder(ChaveTurno chave, int i, RespostaTurno r, {required List<RespostaTurno> anteriores}) async {
    final ref = _colecao(chave).doc(uid);
    // Escreve a lista inteira, sem ler antes (arrayUnion juntaria duas respostas iguais numa só,
    // e uma leitura atrasaria a escrita e trocaria a ordem com a abertura da pergunta seguinte).
    final antes = anteriores;
    if (antes.length != i) throw const ErroDuelo('ordem');
    List<Map<String, Object>> com(RespostaTurno x) => [...antes.map((a) => a.paraMapa()), x.paraMapa()];
    try {
      await ref.update({'respostas': com(r)});
    } on FirebaseException catch (e) {
      // Recusada (por exemplo, a resposta chegou ao servidor muito depois por falta de rede):
      // fica como tempo esgotado, que as regras aceitam sempre.
      if (e.code != 'permission-denied' || r.esgotada) rethrow;
      await ref.update({'respostas': com(const RespostaTurno.esgotada())});
    }
  }

  @override
  Future<void> denunciar({required String perguntaId, required String motivo, required String lingua}) => _db.collection('denuncias').add({
    'pergunta': perguntaId,
    'motivo': motivo,
    'lingua': lingua,
    'uid': uid,
    'em': FieldValue.serverTimestamp(),
  });

  @override
  Future<void> registarDia() async {
    try {
      await _db.doc('atividade/$uid/dias/${diaDaily(DateTime.now())}').set({'em': FieldValue.serverTimestamp()});
    } on FirebaseException catch (_) {
      // Já registado hoje (a regra só deixa criar uma vez).
    }
  }
}
