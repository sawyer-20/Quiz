import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'dados.dart';
import 'duelo.dart';
import 'main.dart';
import 'tema.dart';
import 'textos.dart';
import 'textos_duelo.dart';

/// Dá aos ecrãs o serviço do servidor (null = sem Firebase nesta versão ou sem rede ao abrir).
class Ligacao extends InheritedWidget {
  const Ligacao({super.key, required this.servico, required this.obter, required super.child});
  final ServicoJogo? servico;

  /// Tenta ligar outra vez (por exemplo, se a app abriu sem rede).
  final Future<ServicoJogo?> Function() obter;

  static Ligacao? of(BuildContext c) => c.dependOnInheritedWidgetOfExactType<Ligacao>();
  @override
  bool updateShouldNotify(Ligacao old) => old.servico != servico;
}

/// Como o EcraJogo joga um turno de duelo ou do Daily 10.
class ModoTurno {
  ModoTurno({
    required this.servico,
    required this.chave,
    required this.aoTerminar,
    this.inicio = 0,
    this.anteriores = const [],
    this.titulo,
    this.cabecalho,
    this.fantasma,
  });
  final ServicoJogo servico;
  final ChaveTurno chave;
  final int inicio;
  final List<RespostaTurno> anteriores;
  final String? titulo;

  /// Cabeçalho com os dois jogadores: recebe os meus pontos e quantas perguntas já respondi.
  final Widget Function(int meusPontos, int respondidas)? cabecalho;

  /// Duelo fantasma: o que o adversário fez na pergunta i.
  final InfoFantasma Function(int i)? fantasma;
  final void Function(BuildContext context, List<RespostaTurno> respostas) aoTerminar;

  /// Envia sem esperar pelo servidor (o Firestore mantém a ordem das escritas de cada telemóvel).
  void enviar(Future<void> Function() op) {
    unawaited(op().catchError((Object e) => debugPrint('QUIZLUX: escrita recusada: $e')));
  }
}

class InfoFantasma {
  const InfoFantasma(this.alcunha, this.resposta);
  final String alcunha;

  /// null = o adversário ainda não respondeu a esta pergunta.
  final RespostaTurno? resposta;
}

/// Linha do duelo fantasma, na caixa da explicação depois de responder.
class LinhaFantasma extends StatelessWidget {
  const LinhaFantasma({super.key, required this.info, required this.pergunta, required this.lingua});
  final InfoFantasma info;
  final Pergunta pergunta;
  final String lingua;
  @override
  Widget build(BuildContext context) {
    final t = T(lingua);
    final r = info.resposta;
    late final String texto;
    late final Color cor;
    late final IconData icone;
    if (r == null) {
      texto = t.aindaNaoJogou(info.alcunha);
      cor = Cores.textoSuave;
      icone = Icons.hourglass_empty_rounded;
    } else if (r.esgotada) {
      texto = t.fantasmaEsgotado(info.alcunha);
      cor = Cores.errado;
      icone = Icons.timer_off_rounded;
    } else {
      final certa = r.r == pergunta.certa;
      texto = t.fantasmaEscolheu(info.alcunha, String.fromCharCode(65 + r.r), t.segundos(r.ms));
      cor = certa ? Cores.certo : Cores.errado;
      icone = certa ? Icons.check_circle_rounded : Icons.cancel_rounded;
    }
    return Padding(
      key: const Key('fantasma'),
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icone, size: 18, color: cor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(color: cor, fontWeight: FontWeight.w800, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

Future<bool> confirmarSaida(BuildContext context, String lingua) async {
  final t = T(lingua);
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: Cores.superficie,
      title: Text(t.sairTurnoTitulo),
      content: Text(t.sairTurnoTexto),
      actions: [
        TextButton(onPressed: () => Navigator.of(c).pop(false), child: Text(t.continuar)),
        TextButton(key: const Key('confirmar_sair'), onPressed: () => Navigator.of(c).pop(true), child: Text(t.sair)),
      ],
    ),
  );
  return r ?? false;
}

/// Bandeira em cada pergunta: denúncia de erro (fica em `denuncias` para a triagem).
class BotaoDenuncia extends StatelessWidget {
  const BotaoDenuncia({super.key, required this.pergunta, required this.lingua});
  final Pergunta pergunta;
  final String lingua;
  @override
  Widget build(BuildContext context) {
    final t = T(lingua);
    return IconButton(
      key: const Key('denunciar'),
      tooltip: t.denunciar,
      icon: const Icon(Icons.outlined_flag_rounded, color: Cores.textoSuave),
      onPressed: () async {
        final lig = Ligacao.of(context);
        final motivo = await showModalBottomSheet<String>(
          context: context,
          backgroundColor: Cores.superficie,
          builder: (c) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Text(t.denunciaTitulo, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                for (final m in const ['errada', 'ambigua', 'desatualizada', 'traducao', 'outro'])
                  ListTile(key: Key('motivo_$m'), title: Text(t.motivo(m)), onTap: () => Navigator.of(c).pop(m)),
              ],
            ),
          ),
        );
        if (motivo == null || !context.mounted) return;
        final s = lig?.servico ?? await lig?.obter();
        if (!context.mounted) return;
        if (s == null) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.semLigacao)));
          return;
        }
        unawaited(s.denunciar(perguntaId: pergunta.id, motivo: motivo, lingua: lingua).catchError((Object _) {}));
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.denunciaObrigado)));
      },
    );
  }
}

/// Avatar de iniciais.
class Avatar extends StatelessWidget {
  const Avatar({super.key, required this.alcunha, this.cor = Cores.dourado, this.tamanho = 36});
  final String alcunha;
  final Color cor;
  final double tamanho;
  @override
  Widget build(BuildContext context) => Container(
    width: tamanho,
    height: tamanho,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: cor.withValues(alpha: 0.18),
      border: Border.all(color: cor, width: 1.5),
    ),
    child: Text(
      iniciais(alcunha),
      style: TextStyle(color: cor, fontWeight: FontWeight.w800, fontSize: tamanho * 0.36),
    ),
  );
}

/// Cabeçalho do duelo: alcunha, avatar, nível e pontuação dos dois.
class CabecalhoDuelo extends StatelessWidget {
  const CabecalhoDuelo({
    super.key,
    required this.servico,
    required this.duelo,
    required this.lingua,
    required this.meusPontos,
    required this.pontosDele,
  });
  final ServicoJogo servico;
  final Duelo duelo;
  final String lingua;
  final int meusPontos;

  /// null = sem adversário ainda.
  final int? pontosDele;

  @override
  Widget build(BuildContext context) {
    final t = T(lingua);
    final eu = servico.uid;
    final outro = duelo.adversarioDe(eu);
    Widget lado(String? uid, String nomeFixo, int? pontos, Color cor, bool direita) => Expanded(
      child: StreamBuilder<Perfil?>(
        stream: uid == null ? const Stream.empty() : servico.perfil(uid),
        builder: (c, s) {
          final alcunha = s.data?.alcunha ?? (uid == null ? '?' : duelo.alcunhaDe(uid));
          final nv = s.data?.nivelAtual ?? 1;
          final textos = Column(
            crossAxisAlignment: direita ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Text(
                nomeFixo.isEmpty ? alcunha : nomeFixo,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              Text(uid == null ? '—' : t.nivelCurto(nv), style: const TextStyle(color: Cores.textoSuave, fontSize: 11)),
            ],
          );
          final pts = Text(
            pontos == null ? '—' : '$pontos',
            key: Key(direita ? 'pontos_dele' : 'pontos_meus'),
            style: TextStyle(color: cor, fontWeight: FontWeight.w800, fontSize: 20),
          );
          final kids = <Widget>[
            Avatar(alcunha: alcunha, cor: cor),
            const SizedBox(width: 8),
            Flexible(child: textos),
            const SizedBox(width: 8),
            pts,
          ];
          return Row(
            mainAxisAlignment: direita ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: direita ? kids.reversed.toList() : kids,
          );
        },
      ),
    );
    return Container(
      key: const Key('cabecalho_duelo'),
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Cores.superficie,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Cores.linha),
      ),
      child: Row(
        children: [
          lado(eu, t.tu, meusPontos, Cores.douradoClaro, false),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              'VS',
              style: TextStyle(color: Cores.textoSuave, fontWeight: FontWeight.w800, fontSize: 11, letterSpacing: 1.2),
            ),
          ),
          lado(outro, '', pontosDele, Cores.azul, true),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// Entrada: garantir ligação e alcunha antes dos duelos e do Daily 10.

Future<ServicoJogo?> servicoComAlcunha(BuildContext context, String lingua) async {
  final t = T(lingua);
  final lig = Ligacao.of(context);
  if (lig == null) return null;
  final s = lig.servico ?? await lig.obter();
  if (!context.mounted) return null;
  if (s == null) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.semLigacao)));
    return null;
  }
  Perfil? p;
  try {
    p = await s.perfil(s.uid).first.timeout(const Duration(seconds: 10));
  } catch (_) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.semLigacao)));
    return null;
  }
  if (p != null || !context.mounted) return p == null ? null : s;
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute(
      builder: (_) => EcraAlcunha(servico: s, lingua: lingua),
    ),
  );
  return ok == true ? s : null;
}

class EcraAlcunha extends StatefulWidget {
  const EcraAlcunha({super.key, required this.servico, required this.lingua});
  final ServicoJogo servico;
  final String lingua;
  @override
  State<EcraAlcunha> createState() => _EcraAlcunhaState();
}

class _EcraAlcunhaState extends State<EcraAlcunha> {
  final _ctl = TextEditingController();
  String? _erro;
  bool _aGuardar = false;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final t = T(widget.lingua);
    if (!alcunhaValida(_ctl.text)) {
      setState(() => _erro = t.alcunhaInvalida);
      return;
    }
    setState(() => _aGuardar = true);
    try {
      await widget.servico.guardarAlcunha(_ctl.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _erro = t.semLigacao;
        _aGuardar = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = T(widget.lingua);
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(t.escolheAlcunha, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(t.alcunhaAjuda, style: const TextStyle(color: Cores.textoSuave)),
            const SizedBox(height: 18),
            TextField(
              key: const Key('campo_alcunha'),
              controller: _ctl,
              autofocus: true,
              maxLength: 16,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(errorText: _erro, border: const OutlineInputBorder()),
              onSubmitted: (_) => _guardar(),
            ),
            const SizedBox(height: 12),
            FilledButton(key: const Key('guardar_alcunha'), onPressed: _aGuardar ? null : _guardar, child: Text(t.guardar)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// Lista de duelos, novo duelo, entrar por código, partilha.

class EcraDuelos extends StatelessWidget {
  const EcraDuelos({super.key, required this.servico, required this.banco, required this.lingua});
  final ServicoJogo servico;
  final Banco banco;
  final String lingua;

  @override
  Widget build(BuildContext context) {
    final t = T(lingua);
    return Scaffold(
      appBar: AppBar(title: Text(t.duelos)),
      body: SafeArea(
        child: StreamBuilder<List<Duelo>>(
          stream: servico.meusDuelos(),
          builder: (c, s) => ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      key: const Key('novo_duelo'),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => EcraNovoDuelo(servico: servico, banco: banco, lingua: lingua),
                        ),
                      ),
                      icon: const Icon(Icons.bolt_rounded),
                      label: Text(t.novoDuelo),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const Key('tenho_codigo'),
                      style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), foregroundColor: Cores.douradoClaro),
                      onPressed: () => _entrarComCodigo(context),
                      icon: const Icon(Icons.vpn_key_rounded),
                      label: Text(t.tenhoCodigo),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (s.hasData && s.data!.isEmpty) Text(t.semDuelos, style: const TextStyle(color: Cores.textoSuave)),
              if (!s.hasData && !s.hasError)
                const Center(
                  child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
                ),
              if (s.hasError) Text(t.semLigacao, style: const TextStyle(color: Cores.textoSuave)),
              for (final d in s.data ?? const <Duelo>[]) _LinhaDuelo(servico: servico, banco: banco, lingua: lingua, duelo: d),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _entrarComCodigo(BuildContext context) async {
    final t = T(lingua);
    final ctl = TextEditingController();
    final codigo = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: Cores.superficie,
        title: Text(t.tenhoCodigo),
        content: TextField(
          key: const Key('campo_codigo'),
          controller: ctl,
          autofocus: true,
          maxLength: 7,
          textCapitalization: TextCapitalization.characters,
          decoration: InputDecoration(labelText: t.codigo, border: const OutlineInputBorder()),
          onSubmitted: (v) => Navigator.of(c).pop(v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(c).pop(), child: Text(t.cancelar)),
          TextButton(key: const Key('entrar_codigo'), onPressed: () => Navigator.of(c).pop(ctl.text), child: Text(t.entrar)),
        ],
      ),
    );
    if (codigo == null || codigo.trim().isEmpty || !context.mounted) return;
    try {
      final d = await servico.entrarDuelo(codigo);
      if (!context.mounted) return;
      await jogarTurnoDuelo(context, servico: servico, banco: banco, lingua: lingua, duelo: d);
    } on ErroDuelo catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.erroDuelo(e.motivo))));
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.semLigacao)));
    }
  }
}

class _LinhaDuelo extends StatelessWidget {
  const _LinhaDuelo({required this.servico, required this.banco, required this.lingua, required this.duelo});
  final ServicoJogo servico;
  final Banco banco;
  final String lingua;
  final Duelo duelo;
  @override
  Widget build(BuildContext context) {
    final t = T(lingua);
    final perguntas = resolverPerguntas(banco, duelo.perguntas);
    final outro = duelo.adversarioDe(servico.uid);
    final nome = outro == null ? t.codigoDoDuelo(duelo.id) : duelo.alcunhaDe(outro);
    return StreamBuilder<Map<String, Turno>>(
      stream: servico.turnos(ChaveTurno.duelo(duelo.id)),
      builder: (c, s) {
        final turnos = s.data ?? const <String, Turno>{};
        final e = perguntas == null ? null : estadoDuelo(duelo, servico.uid, turnos, perguntas);
        final placar = (perguntas == null || outro == null)
            ? ''
            : '${turnos[servico.uid]?.pontos(perguntas) ?? 0} – ${turnos[outro]?.pontos(perguntas) ?? 0}';
        final cor = switch (e) {
          EstadoDuelo.tuaVez => Cores.douradoClaro,
          EstadoDuelo.ganhaste => Cores.certo,
          EstadoDuelo.perdeste => Cores.errado,
          _ => Cores.textoSuave,
        };
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Cores.superficie,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              key: Key('duelo_${duelo.id}'),
              borderRadius: BorderRadius.circular(14),
              onTap: () => e == EstadoDuelo.tuaVez
                  ? jogarTurnoDuelo(context, servico: servico, banco: banco, lingua: lingua, duelo: duelo)
                  : Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EcraResultadoDuelo(servico: servico, banco: banco, lingua: lingua, dueloId: duelo.id),
                      ),
                    ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Avatar(alcunha: outro == null ? '?' : nome, cor: Cores.azul),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(nome, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(
                            '${duelo.topico == null ? t.misto : t.topico(duelo.topico!)} · ${e == null ? t.erroDuelo('versao') : t.estado(e, duelo.alcunhaDe(outro))}',
                            style: TextStyle(color: cor, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    if (placar.isNotEmpty) Text(placar, style: const TextStyle(fontWeight: FontWeight.w800)),
                    const Icon(Icons.chevron_right_rounded, color: Cores.textoSuave),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class EcraNovoDuelo extends StatefulWidget {
  const EcraNovoDuelo({super.key, required this.servico, required this.banco, required this.lingua});
  final ServicoJogo servico;
  final Banco banco;
  final String lingua;
  @override
  State<EcraNovoDuelo> createState() => _EcraNovoDueloState();
}

class _EcraNovoDueloState extends State<EcraNovoDuelo> {
  bool _aCriar = false;

  Future<void> _criar(String? topico) async {
    final t = T(widget.lingua);
    setState(() => _aCriar = true);
    try {
      final ids = widget.banco.sortear(topico: topico, n: perguntasPorDuelo).map((p) => p.id).toList();
      final d = await widget.servico.criarDuelo(perguntas: ids, topico: topico);
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => EcraPartilha(servico: widget.servico, banco: widget.banco, lingua: widget.lingua, duelo: d),
        ),
      );
    } catch (_) {
      if (mounted) {
        setState(() => _aCriar = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.semLigacao)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = T(widget.lingua);
    final topicos = widget.banco.topicos()..removeWhere((_, n) => n < perguntasPorDuelo);
    final nomes = topicos.keys.toList()..sort((a, b) => t.topico(a).compareTo(t.topico(b)));
    return Scaffold(
      appBar: AppBar(title: Text(t.escolheTemaDuelo)),
      body: SafeArea(
        child: _aCriar
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  ListTile(key: const Key('tema_misto'), title: Text(t.misto), onTap: () => _criar(null)),
                  for (final n in nomes) ListTile(key: Key('tema_$n'), title: Text(t.topico(n)), onTap: () => _criar(n)),
                ],
              ),
      ),
    );
  }
}

class EcraPartilha extends StatelessWidget {
  const EcraPartilha({super.key, required this.servico, required this.banco, required this.lingua, required this.duelo});
  final ServicoJogo servico;
  final Banco banco;
  final String lingua;
  final Duelo duelo;
  @override
  Widget build(BuildContext context) {
    final t = T(lingua);
    return Scaffold(
      appBar: AppBar(title: Text(t.novoDuelo)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              t.codigo.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: Cores.dourado, letterSpacing: 1.5, fontSize: 11, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            SelectableText(
              duelo.id,
              key: const Key('codigo_duelo'),
              textAlign: TextAlign.center,
              style: estiloMarca(tamanho: 56, cor: Cores.douradoClaro, peso: FontWeight.w700, espaco: 6),
            ),
            const SizedBox(height: 12),
            Text(
              t.partilhaExplica,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Cores.textoSuave, height: 1.4),
            ),
            const SizedBox(height: 22),
            FilledButton.icon(
              key: const Key('partilhar'),
              onPressed: () => SharePlus.instance.share(ShareParams(text: t.mensagemConvite(duelo.id))),
              icon: const Icon(Icons.share_rounded),
              label: Text(t.partilhar),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              key: const Key('jogar_minha_vez'),
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52), foregroundColor: Cores.douradoClaro),
              onPressed: () => jogarTurnoDuelo(context, servico: servico, banco: banco, lingua: lingua, duelo: duelo, substituir: true),
              child: Text(t.jogarMinhaVez),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------------------------
// Jogar um turno (duelo ou Daily 10), retomando se a app fechou a meio.

/// Prepara a retoma: devolve as respostas já dadas. Uma pergunta que ficou à vista sem resposta
/// conta como tempo esgotado (não se pode voltar a vê-la com o tempo a zero).
Future<List<RespostaTurno>?> _retomar(ServicoJogo s, ChaveTurno chave) async {
  final meu = (await s.turnos(chave).first.timeout(const Duration(seconds: 10)))[s.uid];
  if (meu == null) return const [];
  var anteriores = List<RespostaTurno>.of(meu.respostas);
  if (meu.vistaSemResposta) {
    await s.responder(chave, meu.vista, const RespostaTurno.esgotada(), anteriores: anteriores);
    anteriores = [...anteriores, const RespostaTurno.esgotada()];
  }
  return anteriores;
}

Future<void> jogarTurnoDuelo(
  BuildContext context, {
  required ServicoJogo servico,
  required Banco banco,
  required String lingua,
  required Duelo duelo,
  bool substituir = false,
}) async {
  final t = T(lingua);
  final nav = Navigator.of(context);
  final avisos = ScaffoldMessenger.of(context);
  final perguntas = resolverPerguntas(banco, duelo.perguntas);
  if (perguntas == null) {
    avisos.showSnackBar(SnackBar(content: Text(t.erroDuelo('versao'))));
    return;
  }
  final chave = ChaveTurno.duelo(duelo.id);
  List<RespostaTurno>? anteriores;
  try {
    anteriores = await _retomar(servico, chave);
  } catch (_) {
    avisos.showSnackBar(SnackBar(content: Text(t.semLigacao)));
    return;
  }
  Route<void> resultado() => MaterialPageRoute(
    builder: (_) => EcraResultadoDuelo(servico: servico, banco: banco, lingua: lingua, dueloId: duelo.id),
  );
  if (anteriores!.length >= perguntasPorDuelo) {
    substituir ? await nav.pushReplacement(resultado()) : await nav.push(resultado());
    return;
  }
  // Turnos ao vivo: para o duelo fantasma e para a pontuação do adversário no cabeçalho.
  var turnos = <String, Turno>{};
  final sub = servico.turnos(chave).listen((m) => turnos = m, onError: (Object _) {});
  final outro = duelo.adversarioDe(servico.uid);
  int? pontosDele(int respondidas) {
    final o = duelo.adversarioDe(servico.uid);
    final td = o == null ? null : turnos[o];
    if (o == null) return null;
    if (td == null) return 0;
    return Turno(uid: o, respostas: td.respostas.take(respondidas).toList(), vista: td.vista).pontos(perguntas);
  }

  final rota = MaterialPageRoute<void>(
    builder: (_) => EcraJogo(
      perguntas: perguntas,
      lingua: lingua,
      banco: banco,
      topico: duelo.topico,
      modo: ModoTurno(
        servico: servico,
        chave: chave,
        inicio: anteriores!.length,
        anteriores: anteriores,
        titulo:
            '${t.resultadoDuelo.toUpperCase()} · ${duelo.topico == null ? t.misto.toUpperCase() : t.topico(duelo.topico!).toUpperCase()}',
        cabecalho: (meus, respondidas) => StatefulBuilder(
          builder: (c, _) =>
              CabecalhoDuelo(servico: servico, duelo: duelo, lingua: lingua, meusPontos: meus, pontosDele: pontosDele(respondidas)),
        ),
        fantasma: outro == null
            ? null
            : (i) {
                final td = turnos[outro];
                return InfoFantasma(duelo.alcunhaDe(outro), td != null && i < td.respostas.length ? td.respostas[i] : null);
              },
        aoTerminar: (c, respostas) {
          servico.somarXp(Turno(uid: servico.uid, respostas: respostas, vista: 9).pontos(perguntas));
          Navigator.of(c).pushReplacement(resultado());
        },
      ),
    ),
  );
  try {
    substituir ? await nav.pushReplacement(rota) : await nav.push(rota);
  } finally {
    // A rota do jogo é substituída pela do resultado: espera um pouco antes de largar os turnos.
    unawaited(Future<void>.delayed(const Duration(seconds: 1), sub.cancel));
  }
}

Future<void> jogarDaily(BuildContext context, {required ServicoJogo servico, required Banco banco, required String lingua}) async {
  final t = T(lingua);
  final nav = Navigator.of(context);
  final avisos = ScaffoldMessenger.of(context);
  final dia = diaDaily(DateTime.now());
  final perguntas = perguntasDaily(banco, dia);
  final chave = ChaveTurno.daily(dia);
  List<RespostaTurno>? anteriores;
  try {
    anteriores = await _retomar(servico, chave);
  } catch (_) {
    avisos.showSnackBar(SnackBar(content: Text(t.semLigacao)));
    return;
  }
  Route<void> resultado(List<RespostaTurno> r) => MaterialPageRoute(
    builder: (_) => EcraResultadoDaily(perguntas: perguntas, respostas: r, lingua: lingua),
  );
  if (anteriores!.length >= perguntas.length) {
    await nav.push(resultado(anteriores));
    return;
  }
  await nav.push(
    MaterialPageRoute<void>(
      builder: (_) => EcraJogo(
        perguntas: perguntas,
        lingua: lingua,
        banco: banco,
        topico: null,
        modo: ModoTurno(
          servico: servico,
          chave: chave,
          inicio: anteriores!.length,
          anteriores: anteriores,
          titulo: 'DAILY 10 · ${t.hoje.toUpperCase()}',
          aoTerminar: (c, respostas) {
            servico.somarXp(Turno(uid: servico.uid, respostas: respostas, vista: 9).pontos(perguntas));
            Navigator.of(c).pushReplacement(resultado(respostas));
          },
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------------------------------------
// Resultados.

class EcraResultadoDuelo extends StatelessWidget {
  const EcraResultadoDuelo({super.key, required this.servico, required this.banco, required this.lingua, required this.dueloId});
  final ServicoJogo servico;
  final Banco banco;
  final String lingua;
  final String dueloId;

  @override
  Widget build(BuildContext context) {
    final t = T(lingua);
    return Scaffold(
      body: SafeArea(
        child: StreamBuilder<Duelo?>(
          stream: servico.duelo(dueloId),
          builder: (c, sd) {
            final d = sd.data;
            if (d == null) return const Center(child: CircularProgressIndicator());
            final perguntas = resolverPerguntas(banco, d.perguntas);
            if (perguntas == null) return Center(child: Text(t.erroDuelo('versao')));
            return StreamBuilder<Map<String, Turno>>(
              stream: servico.turnos(ChaveTurno.duelo(d.id)),
              builder: (c, st) {
                final turnos = st.data ?? const <String, Turno>{};
                final eu = servico.uid;
                final outro = d.adversarioDe(eu);
                final meu = turnos[eu];
                final dele = outro == null ? null : turnos[outro];
                final e = estadoDuelo(d, eu, turnos, perguntas);
                final fim = e == EstadoDuelo.ganhaste || e == EstadoDuelo.perdeste || e == EstadoDuelo.empate;
                final titulo = switch (e) {
                  EstadoDuelo.ganhaste => t.estado(e, ''),
                  EstadoDuelo.perdeste => t.estado(e, ''),
                  EstadoDuelo.empate => t.estado(e, ''),
                  _ => t.estado(e, d.alcunhaDe(outro)),
                };
                final explica = e == EstadoDuelo.semAdversario
                    ? t.semAdversarioTexto
                    : (e == EstadoDuelo.vezDoAdversario ? t.esperaTexto(d.alcunhaDe(outro)) : null);
                return ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.arrow_back_rounded, color: Cores.textoSuave),
                        ),
                        Text(
                          '${t.resultadoDuelo.toUpperCase()} · ${d.id}',
                          style: const TextStyle(fontSize: 11, letterSpacing: 1.5, color: Cores.dourado, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    CabecalhoDuelo(
                      servico: servico,
                      duelo: d,
                      lingua: lingua,
                      meusPontos: meu?.pontos(perguntas) ?? 0,
                      // Só se vê a pontuação final do adversário depois de acabar o próprio turno.
                      pontosDele: outro == null ? null : (meu?.completo ?? false ? dele?.pontos(perguntas) ?? 0 : null),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: Text(
                        titulo,
                        key: const Key('estado_duelo'),
                        style: estiloMarca(
                          tamanho: 40,
                          cor: e == EstadoDuelo.ganhaste ? Cores.certo : (e == EstadoDuelo.perdeste ? Cores.errado : Cores.douradoClaro),
                          peso: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (explica != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        explica,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Cores.textoSuave, height: 1.4),
                      ),
                    ],
                    const SizedBox(height: 18),
                    if (fim) ...[
                      FilledButton.icon(
                        key: const Key('desforra'),
                        onPressed: () => _desforra(context, d),
                        icon: const Icon(Icons.replay_rounded),
                        label: Text(t.desforra),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (e == EstadoDuelo.semAdversario) ...[
                      FilledButton.icon(
                        onPressed: () => SharePlus.instance.share(ShareParams(text: t.mensagemConvite(d.id))),
                        icon: const Icon(Icons.share_rounded),
                        label: Text(t.partilhar),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (e == EstadoDuelo.tuaVez) ...[
                      FilledButton(
                        onPressed: () =>
                            jogarTurnoDuelo(context, servico: servico, banco: banco, lingua: lingua, duelo: d, substituir: true),
                        child: Text(t.jogarMinhaVez),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 10),
                    if (meu?.completo ?? false) ...[
                      Text(
                        t.revisao.toUpperCase(),
                        style: const TextStyle(fontSize: 11, letterSpacing: 1.5, color: Cores.textoSuave, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 8),
                      for (var k = 0; k < perguntas.length; k++)
                        _LinhaComparacao(
                          pergunta: perguntas[k],
                          minha: meu!.respostas[k],
                          dele: dele != null && k < dele.respostas.length ? dele.respostas[k] : null,
                          lingua: lingua,
                        ),
                    ],
                    TextButton(
                      onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                      style: TextButton.styleFrom(foregroundColor: Cores.textoSuave, minimumSize: const Size.fromHeight(52)),
                      child: Text(t.voltarInicio, style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  /// Desforra: um duelo novo com o mesmo adversário e o mesmo tema, perguntas novas; quem pede joga já.
  Future<void> _desforra(BuildContext context, Duelo d) async {
    final t = T(lingua);
    try {
      final usadas = d.perguntas.toSet();
      final novas = [
        ...banco.sortear(topico: d.topico, n: perguntasPorDuelo * 3).where((p) => !usadas.contains(p.id)),
        ...banco.sortear(topico: d.topico, n: perguntasPorDuelo),
      ].map((p) => p.id).toSet().take(perguntasPorDuelo).toList();
      final novo = await servico.criarDuelo(perguntas: novas, topico: d.topico, desforraDe: d);
      if (!context.mounted) return;
      await jogarTurnoDuelo(context, servico: servico, banco: banco, lingua: lingua, duelo: novo, substituir: true);
    } catch (_) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.semLigacao)));
    }
  }
}

class _LinhaComparacao extends StatelessWidget {
  const _LinhaComparacao({required this.pergunta, required this.minha, required this.dele, required this.lingua});
  final Pergunta pergunta;
  final RespostaTurno minha;
  final RespostaTurno? dele;
  final String lingua;
  @override
  Widget build(BuildContext context) {
    Widget marca(RespostaTurno? r) {
      if (r == null) return const Icon(Icons.remove_rounded, color: Cores.textoSuave, size: 20);
      final ok = r.r == pergunta.certa;
      return Icon(ok ? Icons.check_circle_rounded : Icons.cancel_rounded, color: ok ? Cores.certo : Cores.errado, size: 20);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Cores.superficie,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => mostrarPorque(context, pergunta, lingua),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                marca(minha),
                const SizedBox(width: 10),
                Expanded(child: Text(pergunta.enunciado(lingua), style: const TextStyle(fontSize: 13, height: 1.3))),
                const SizedBox(width: 10),
                marca(dele),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EcraResultadoDaily extends StatelessWidget {
  const EcraResultadoDaily({super.key, required this.perguntas, required this.respostas, required this.lingua});
  final List<Pergunta> perguntas;
  final List<RespostaTurno> respostas;
  final String lingua;
  @override
  Widget build(BuildContext context) {
    final t = T(lingua);
    final turno = Turno(uid: '', respostas: respostas, vista: 9);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
          children: [
            Text(
              'DAILY 10 · ${t.hoje.toUpperCase()}',
              style: const TextStyle(fontSize: 11, letterSpacing: 1.5, color: Cores.dourado, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                '${turno.pontos(perguntas)}',
                key: const Key('pontos_daily'),
                style: estiloMarca(tamanho: 84, cor: Cores.douradoClaro, peso: FontWeight.w700),
              ),
            ),
            Center(
              child: Text(t.acertos(turno.certas(perguntas), perguntas.length), style: const TextStyle(color: Cores.textoSuave)),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(t.dailyFeito, style: const TextStyle(color: Cores.textoSuave, fontSize: 12)),
            ),
            const SizedBox(height: 18),
            for (var k = 0; k < perguntas.length && k < respostas.length; k++)
              LinhaRevisao(pergunta: perguntas[k], certa: respostas[k].r == perguntas[k].certa, lingua: lingua),
            TextButton(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              style: TextButton.styleFrom(foregroundColor: Cores.textoSuave, minimumSize: const Size.fromHeight(52)),
              child: Text(t.voltarInicio, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
}
