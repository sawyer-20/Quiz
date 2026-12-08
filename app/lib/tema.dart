import 'package:material_ui/material_ui.dart';

/// Paleta oficial do QUIZLUX (indicada pelo Andre em 19/11/2026).
/// Tokens e boards em design/ (ver design/LEIAME.md).
class Cores {
  static const fundo = Color(0xFF0B1428);
  static const superficie = Color(0xFF152747);
  static const superficie2 = Color(0xFF1C345A);
  static const dourado = Color(0xFFC6A45A);
  static const douradoClaro = Color(0xFFE5CD8F);
  static const azul = Color(0xFF4389D9);
  static const texto = Color(0xFFF5F5F2);
  static const textoSuave = Color(0xFFAABBD5);
  static const linha = Color(0xFF26426B);
  static const certo = Color(0xFF4CC38A);
  static const errado = Color(0xFFE26D6D);

  /// Compatibilidade com o código anterior: o destaque é o dourado.
  static const destaque = dourado;
}

/// Manrope na interface; Cormorant Garamond só nos momentos de marca.
const fonteInterface = 'Manrope';
const fonteMarca = 'CormorantGaramond';

TextStyle estiloMarca({double tamanho = 28, Color cor = Cores.douradoClaro, FontWeight peso = FontWeight.w600, double espaco = 0}) =>
    TextStyle(fontFamily: fonteMarca, fontSize: tamanho, color: cor, fontWeight: peso, letterSpacing: espaco);

ThemeData temaQuizlux() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fonteInterface,
      scaffoldBackgroundColor: Cores.fundo,
      colorScheme: const ColorScheme.dark(
        primary: Cores.dourado,
        onPrimary: Cores.fundo,
        secondary: Cores.azul,
        surface: Cores.superficie,
        onSurface: Cores.texto,
        outline: Cores.linha,
      ),
      cardTheme: CardThemeData(
        color: Cores.superficie,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Cores.linha)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: Cores.dourado,
          foregroundColor: Cores.fundo,
          minimumSize: const Size.fromHeight(52),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      appBarTheme: const AppBarTheme(backgroundColor: Cores.fundo, foregroundColor: Cores.texto, elevation: 0),
    );

/// Ícone e cor de cada tema (cartões do ecrã inicial). Cores escolhidas para se lerem sobre a superfície #152747
/// sem competir com o dourado da marca, que fica para o «Misto».
class VisualTema {
  const VisualTema(this.icone, this.cor);
  final IconData icone;
  final Color cor;

  static const misto = VisualTema(Icons.shuffle_rounded, Cores.dourado);
  static const _porTema = {
    'General Knowledge': VisualTema(Icons.lightbulb_rounded, Color(0xFFE5CD8F)),
    'Geography': VisualTema(Icons.public_rounded, Color(0xFF4CC3B0)),
    'World History': VisualTema(Icons.account_balance_rounded, Color(0xFFD9925A)),
    'Science': VisualTema(Icons.science_rounded, Color(0xFF5B9FE8)),
    'Technology': VisualTema(Icons.memory_rounded, Color(0xFF7FA7C9)),
    'Space': VisualTema(Icons.rocket_launch_rounded, Color(0xFF9B8CF0)),
    'Movies': VisualTema(Icons.movie_rounded, Color(0xFFE2708F)),
    'Music': VisualTema(Icons.music_note_rounded, Color(0xFFC98CE6)),
    'Football': VisualTema(Icons.sports_soccer_rounded, Color(0xFF4CC38A)),
    'Sports': VisualTema(Icons.emoji_events_rounded, Color(0xFFE89B4C)),
    'Video Games': VisualTema(Icons.sports_esports_rounded, Color(0xFF5AC8E6)),
    'Nature & Animals': VisualTema(Icons.pets_rounded, Color(0xFF9BC75A)),
  };
  static VisualTema de(String tema) => _porTema[tema] ?? const VisualTema(Icons.quiz_rounded, Cores.azul);
}
