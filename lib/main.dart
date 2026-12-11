import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:sqflite/sqflite.dart';

import 'package:path/path.dart' as p;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0xFF0B1712),
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const MarketplaceApp());
}

class LocalDB {
  static Future<Database> get db async {
    return openDatabase(
      p.join(await getDatabasesPath(), 'marketplace_pro.db'),
      version: 2,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE historico (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            produto TEXT,
            plataforma TEXT,
            custo REAL,
            venda REAL,
            lucro REAL,
            margem REAL,
            data TEXT,
            comissao_percentual REAL NOT NULL DEFAULT 0,
            tarifa_fixa REAL NOT NULL DEFAULT 0,
            frete REAL NOT NULL DEFAULT 0,
            embalagem REAL NOT NULL DEFAULT 0,
            valor_comissao REAL NOT NULL DEFAULT 0
          )
        ''');
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await database.execute('ALTER TABLE historico ADD COLUMN comissao_percentual REAL NOT NULL DEFAULT 0');

          await database.execute('ALTER TABLE historico ADD COLUMN tarifa_fixa REAL NOT NULL DEFAULT 0');

          await database.execute('ALTER TABLE historico ADD COLUMN frete REAL NOT NULL DEFAULT 0');

          await database.execute('ALTER TABLE historico ADD COLUMN embalagem REAL NOT NULL DEFAULT 0');

          await database.execute('ALTER TABLE historico ADD COLUMN valor_comissao REAL NOT NULL DEFAULT 0');
        }
      },
    );
  }

  static Future<void> salvar(Map<String, dynamic> dados) async {
    final database = await db;

    await database.insert('historico', dados);
  }

  static Future<List<Map<String, dynamic>>> listar() async {
    final database = await db;

    return database.query('historico', orderBy: 'id DESC');
  }
}

/// Paleta do tema escuro premium (verde profundo + esmeralda + dourado).
class Pal {
  static const fundoTopo = Color(0xFF0C2118);
  static const fundoMeio = Color(0xFF0A120E);
  static const fundoBase = Color(0xFF070B09);
  static const cartao = Color(0xFF14231B);
  static const cartaoClaro = Color(0xFF1B2F24);
  static const campo = Color(0xFF16241C);
  static const borda = Color(0x1FFFFFFF);
  static const esmeralda = Color(0xFF2ECC8F);
  static const esmeraldaClaro = Color(0xFF35D99A);
  static const esmeraldaEscuro = Color(0xFF137A55);
  static const dourado = Color(0xFFE8C468);
  static const vermelho = Color(0xFFFF7A7A);
  static const texto = Color(0xFFF2F7F4);
  static const textoSuave = Color(0xFF9DB8AB);
  static const navFundo = Color(0xFF0B1712);
}

/// Cor da marca de cada plataforma.
Color corPlataforma(String plataforma) {
  switch (plataforma) {
    case 'Mercado Livre':
      return const Color(0xFFFFE600);
    case 'Shopee':
      return const Color(0xFFEE4D2D);
    case 'TikTok Shop':
      return const Color(0xFF25F4EE);
    default:
      return Pal.esmeralda;
  }
}

IconData iconePlataforma(String plataforma) {
  switch (plataforma) {
    case 'Mercado Livre':
      return Icons.handshake_outlined;
    case 'Shopee':
      return Icons.shopping_bag_outlined;
    case 'TikTok Shop':
      return Icons.music_note;
    default:
      return Icons.storefront_outlined;
  }
}

Color corIconePlataforma(String plataforma) {
  switch (plataforma) {
    case 'Mercado Livre':
      return const Color(0xFF2D3277);
    case 'Shopee':
      return Colors.white;
    case 'TikTok Shop':
      return const Color(0xFF25F4EE);
    default:
      return Colors.white;
  }
}

/// Quadrado arredondado com a cor e o ícone da plataforma.
Widget avatarPlataforma(String plataforma, {double tamanho = 48}) {
  final tiktok = plataforma == 'TikTok Shop';

  return Container(
    width: tamanho,
    height: tamanho,
    decoration: BoxDecoration(
      color: tiktok ? Colors.black : corPlataforma(plataforma),
      borderRadius: BorderRadius.circular(14),
      border: tiktok
          ? Border.all(color: const Color(0xFF25F4EE), width: 1.4)
          : null,
    ),
    child: Icon(
      iconePlataforma(plataforma),
      color: corIconePlataforma(plataforma),
      size: tamanho * 0.52,
    ),
  );
}

/// Decoração padrão dos cartões escuros.
BoxDecoration decoracaoCartao({Color? cor, Color? corBorda}) {
  return BoxDecoration(
    color: cor ?? Pal.cartao,
    borderRadius: BorderRadius.circular(22),
    border: Border.all(color: corBorda ?? Pal.borda),
    boxShadow: [
      BoxShadow(
        color: Colors.black.withAlpha(80),
        blurRadius: 18,
        offset: const Offset(0, 8),
      ),
    ],
  );
}

/// Rótulo pequeno em caixa alta usado nos títulos de seção.
Widget rotuloSecao(String texto) {
  return Text(
    texto,
    style: const TextStyle(
      color: Pal.textoSuave,
      fontSize: 12,
      fontWeight: FontWeight.w700,
      letterSpacing: 1.6,
    ),
  );
}

/// Fundo rico do app: gradiente verde profundo com brilhos suaves.
class FundoApp extends StatelessWidget {
  const FundoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Pal.fundoTopo, Pal.fundoMeio, Pal.fundoBase],
          stops: [0, 0.45, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -130,
            right: -90,
            child: _Brilho(cor: Color(0x382ECC8F), tamanho: 330),
          ),
          Positioned(
            top: 190,
            left: -150,
            child: _Brilho(cor: Color(0x1FE8C468), tamanho: 310),
          ),
          Positioned(
            bottom: -160,
            right: -110,
            child: _Brilho(cor: Color(0x24137A55), tamanho: 340),
          ),
        ],
      ),
    );
  }
}

class _Brilho extends StatelessWidget {
  final Color cor;
  final double tamanho;

  const _Brilho({required this.cor, required this.tamanho});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: tamanho,
        height: tamanho,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [cor, cor.withAlpha(0)],
          ),
        ),
      ),
    );
  }
}

/// Estado vazio bonito, usado no Histórico e no Resumo.
Widget estadoVazio({
  required IconData icone,
  required String titulo,
  required String texto,
}) {
  return ListView(
    padding: const EdgeInsets.all(28),
    children: [
      const SizedBox(height: 110),
      Center(
        child: Container(
          width: 96,
          height: 96,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Pal.cartaoClaro, Pal.cartao],
            ),
            border: Border.all(color: Pal.borda),
            boxShadow: [
              BoxShadow(
                color: Pal.esmeralda.withAlpha(45),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Icon(icone, size: 44, color: Pal.esmeralda),
        ),
      ),
      const SizedBox(height: 22),
      Text(
        titulo,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Pal.texto,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 8),
      Text(
        texto,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Pal.textoSuave, fontSize: 14.5, height: 1.45),
      ),
    ],
  );
}

class MarketplaceApp extends StatelessWidget {
  const MarketplaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Marketplace PRO',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Pal.esmeraldaEscuro,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: Pal.fundoBase,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: Pal.texto,
            fontSize: 23,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
          iconTheme: IconThemeData(color: Pal.texto),
        ),
        navigationBarTheme: NavigationBarThemeData(
          backgroundColor: Pal.navFundo,
          surfaceTintColor: Colors.transparent,
          indicatorColor: Pal.esmeralda.withAlpha(56),
          height: 72,
          iconTheme: WidgetStateProperty.resolveWith(
            (states) => IconThemeData(
              color: states.contains(WidgetState.selected)
                  ? Pal.esmeralda
                  : Pal.textoSuave,
              size: 26,
            ),
          ),
          labelTextStyle: WidgetStateProperty.resolveWith(
            (states) => TextStyle(
              color: states.contains(WidgetState.selected)
                  ? Pal.texto
                  : Pal.textoSuave,
              fontSize: 12.5,
              fontWeight: states.contains(WidgetState.selected)
                  ? FontWeight.w700
                  : FontWeight.w500,
            ),
          ),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: Pal.cartaoClaro,
          contentTextStyle: const TextStyle(
            color: Pal.texto,
            fontSize: 14.5,
            fontWeight: FontWeight.w600,
          ),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Pal.borda),
          ),
        ),
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: Pal.esmeralda,
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int pagina = 0;

  int versaoHistorico = 0;

  int versaoResumo = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: FundoApp()),
          IndexedStack(
            index: pagina,
            children: [
              const CalculatorPage(),
              HistoryPage(key: ValueKey(versaoHistorico)),
              SummaryPage(key: ValueKey(versaoResumo)),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Pal.borda)),
        ),
        child: NavigationBar(
          selectedIndex: pagina,
          onDestinationSelected: (value) {
            setState(() {
              pagina = value;

              if (value == 1) versaoHistorico++;

              if (value == 2) versaoResumo++;
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.calculate_outlined),
              selectedIcon: Icon(Icons.calculate),
              label: 'Calculadora',
            ),
            NavigationDestination(
              icon: Icon(Icons.history),
              label: 'Histórico',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Resumo',
            ),
          ],
        ),
      ),
    );
  }
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  final produto = TextEditingController();

  final custo = TextEditingController();

  final venda = TextEditingController();

  final taxa = TextEditingController(text: '15');

  final tarifa = TextEditingController(text: '4');

  final frete = TextEditingController(text: '0');

  final embalagem = TextEditingController(text: '0');

  final _rolagem = ScrollController();

  String plataforma = 'Mercado Livre';

  double lucro = 0;

  double margem = 0;

  double comissao = 0;

  bool calculado = false;

  int _versaoResultado = 0;

  static const plataformas = ['Mercado Livre', 'Shopee', 'TikTok Shop'];

  double numero(TextEditingController c) {
    return double.tryParse(c.text.replaceAll(',', '.')) ?? 0;
  }

  String dinheiro(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  Future<void> calcular() async {
    final c = numero(custo);

    final v = numero(venda);

    final t = numero(taxa);

    final f = numero(tarifa);

    final fr = numero(frete);

    final e = numero(embalagem);

    if (produto.text.trim().isEmpty ||
        c < 0 || v <= 0 || t < 0 || t >= 100 ||
        f < 0 || fr < 0 || e < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Confira o produto e os valores informados.'),
        ),
      );

      return;
    }

    setState(() {
      comissao = v * t / 100;

      lucro = v - c - comissao - f - fr - e;

      margem = lucro / v * 100;

      calculado = true;

      _versaoResultado++;
    });

    // Salva cada cálculo automaticamente no banco local.
    await salvar();

    // Rola a tela até o cartão de resultado.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_rolagem.hasClients) {
        _rolagem.animateTo(
          _rolagem.position.maxScrollExtent,
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> salvar() async {
    await LocalDB.salvar({
      'produto': produto.text.trim(),
      'plataforma': plataforma,
      'custo': numero(custo),
      'venda': numero(venda),
      'lucro': lucro,
      'margem': margem,
      'data': DateTime.now().toIso8601String(),
      'comissao_percentual': numero(taxa),
      'tarifa_fixa': numero(tarifa),
      'frete': numero(frete),
      'embalagem': numero(embalagem),
      'valor_comissao': comissao,
    });

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cálculo salvo automaticamente no histórico!'),
      ),
    );
  }

  InputDecoration decoracaoCampo({
    required String titulo,
    required IconData icone,
    String? prefixo,
    String? sufixo,
  }) {
    OutlineInputBorder borda(Color cor, double largura) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: cor, width: largura),
      );
    }

    return InputDecoration(
      labelText: titulo,
      labelStyle: const TextStyle(color: Pal.textoSuave, fontSize: 15),
      floatingLabelStyle: const TextStyle(
        color: Pal.esmeralda,
        fontWeight: FontWeight.w700,
      ),
      prefixIcon: Icon(icone, color: Pal.textoSuave, size: 22),
      prefixText: prefixo,
      prefixStyle: const TextStyle(color: Pal.textoSuave, fontSize: 16),
      suffixText: sufixo,
      suffixStyle: const TextStyle(color: Pal.textoSuave, fontSize: 16),
      filled: true,
      fillColor: Pal.campo,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      border: borda(Pal.borda, 1),
      enabledBorder: borda(Pal.borda, 1),
      focusedBorder: borda(Pal.esmeralda, 1.8),
    );
  }

  Widget campo(
    String titulo,
    TextEditingController controller,
    IconData icone, {
    String prefixo = 'R\$ ',
    String? sufixo,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
        ),
        cursorColor: Pal.esmeralda,
        style: const TextStyle(
          color: Pal.texto,
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
        decoration: decoracaoCampo(
          titulo: titulo,
          icone: icone,
          prefixo: prefixo.isEmpty ? null : prefixo,
          sufixo: sufixo,
        ),
        onChanged: (_) => setState(() => calculado = false),
      ),
    );
  }

  /// Seletor visual de plataforma: três cartões tocáveis com a cor da marca.
  Widget seletorPlataforma() {
    return Row(
      children: [
        for (var i = 0; i < plataformas.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: _opcaoPlataforma(plataformas[i])),
        ],
      ],
    );
  }

  Widget _opcaoPlataforma(String nome) {
    final selecionada = plataforma == nome;
    final cor = corPlataforma(nome);
    final nomeCurto = nome.replaceAll(' ', '\n');

    return GestureDetector(
      onTap: () {
        setState(() {
          plataforma = nome;

          calculado = false;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        height: 92,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
        decoration: BoxDecoration(
          color: selecionada ? cor.withAlpha(38) : Pal.campo,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selecionada ? cor : Pal.borda,
            width: selecionada ? 2 : 1,
          ),
          boxShadow: selecionada
              ? [
                  BoxShadow(
                    color: cor.withAlpha(70),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            avatarPlataforma(nome, tamanho: 36),
            const SizedBox(height: 7),
            Text(
              nomeCurto,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                color: selecionada ? Pal.texto : Pal.textoSuave,
                fontSize: 12.5,
                height: 1.15,
                fontWeight:
                    selecionada ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget cartaoResultado() {
    final positivo = lucro >= 0;
    final corDestaque = positivo ? Pal.dourado : Pal.vermelho;

    return TweenAnimationBuilder<double>(
      key: ValueKey(_versaoResultado),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 26 * (1 - t)),
            child: child,
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: positivo
                ? const [Color(0xFF123B2A), Color(0xFF0D2A1E)]
                : const [Color(0xFF3D2024), Color(0xFF2A1518)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: (positivo ? Pal.esmeralda : Pal.vermelho).withAlpha(90),
          ),
          boxShadow: [
            BoxShadow(
              color: (positivo ? Pal.esmeralda : Pal.vermelho).withAlpha(45),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  positivo ? Icons.trending_up : Icons.trending_down,
                  color: corDestaque,
                  size: 20,
                ),
                const SizedBox(width: 8),
                const Text(
                  'RESULTADO DA VENDA',
                  style: TextStyle(
                    color: Pal.textoSuave,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: lucro),
              duration: const Duration(milliseconds: 750),
              curve: Curves.easeOutCubic,
              builder: (context, valor, _) {
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    dinheiro(valor),
                    style: TextStyle(
                      color: corDestaque,
                      fontSize: 46,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 2),
            const Text(
              'Lucro líquido estimado',
              style: TextStyle(color: Pal.textoSuave, fontSize: 14),
            ),
            const SizedBox(height: 16),
            const Divider(color: Pal.borda, height: 1),
            const SizedBox(height: 14),
            _linhaResultado('Comissão', dinheiro(comissao)),
            const SizedBox(height: 8),
            _linhaResultado(
              'Margem de lucro',
              '${margem.toStringAsFixed(2).replaceAll('.', ',')}%',
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(Icons.check_circle, color: Pal.esmeralda, size: 19),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Cálculo salvo automaticamente no histórico',
                    style: TextStyle(
                      color: Pal.esmeralda,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _linhaResultado(String rotulo, String valor) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          rotulo,
          style: const TextStyle(color: Pal.textoSuave, fontSize: 15),
        ),
        Text(
          valor,
          style: const TextStyle(
            color: Pal.texto,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget botaoCalcular() {
    return Container(
      height: 60,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Pal.esmeraldaClaro, Color(0xFF159A68)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Pal.esmeralda.withAlpha(95),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: calcular,
          borderRadius: BorderRadius.circular(18),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.calculate, color: Color(0xFF052E1F), size: 24),
              SizedBox(width: 10),
              Text(
                'CALCULAR MEU LUCRO',
                style: TextStyle(
                  color: Color(0xFF052E1F),
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    produto.dispose();

    custo.dispose();

    venda.dispose();

    taxa.dispose();

    tarifa.dispose();

    frete.dispose();

    embalagem.dispose();

    _rolagem.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: botaoCalcular(),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          controller: _rolagem,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          children: [
            Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Pal.esmeraldaClaro, Pal.esmeraldaEscuro],
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Pal.esmeralda.withAlpha(90),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.trending_up,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                            color: Pal.texto,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                          ),
                          children: [
                            TextSpan(text: 'Marketplace '),
                            TextSpan(
                              text: 'PRO',
                              style: TextStyle(color: Pal.dourado),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Controle seus custos e descubra seu lucro.',
                        style: TextStyle(color: Pal.textoSuave, fontSize: 13.5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            rotuloSecao('CALCULADORA DE VENDAS'),
            const SizedBox(height: 14),
            TextField(
              controller: produto,
              textCapitalization: TextCapitalization.words,
              cursorColor: Pal.esmeralda,
              style: const TextStyle(
                color: Pal.texto,
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
              decoration: decoracaoCampo(
                titulo: 'Nome do produto',
                icone: Icons.inventory_2_outlined,
              ),
            ),
            const SizedBox(height: 18),
            rotuloSecao('MARKETPLACE'),
            const SizedBox(height: 10),
            seletorPlataforma(),
            const SizedBox(height: 20),
            campo('Custo de compra do produto', custo, Icons.shopping_cart_outlined),
            campo('Preço de venda', venda, Icons.sell_outlined),
            campo(
              'Comissão da plataforma (%)',
              taxa,
              Icons.percent,
              prefixo: '',
              sufixo: '%',
            ),
            campo('Tarifa fixa', tarifa, Icons.receipt_long_outlined),
            campo('Frete pago por você', frete, Icons.local_shipping_outlined),
            campo('Embalagem', embalagem, Icons.inventory_outlined),
            if (calculado) ...[
              const SizedBox(height: 8),
              cartaoResultado(),
            ],
            const SizedBox(height: 22),
            const Text(
              'Cálculos realizados localmente no aparelho.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Pal.textoSuave, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late Future<List<Map<String, dynamic>>> _historico;

  @override
  void initState() {
    super.initState();

    _historico = LocalDB.listar();
  }

  Future<void> _atualizar() async {
    setState(() => _historico = LocalDB.listar());

    await _historico;
  }

  String dinheiro(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  Widget _botaoAtualizar() {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: IconButton(
        tooltip: 'Atualizar histórico',
        onPressed: _atualizar,
        style: IconButton.styleFrom(
          backgroundColor: Pal.cartao,
          side: const BorderSide(color: Pal.borda),
        ),
        icon: const Icon(Icons.refresh, color: Pal.esmeralda),
      ),
    );
  }

  Widget _itemHistorico(Map<String, dynamic> item) {
    final valorLucro = (item['lucro'] as num).toDouble();
    final plataforma = item['plataforma'].toString();
    final margem = (item['margem'] as num).toStringAsFixed(2).replaceAll('.', ',');

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: decoracaoCartao(),
      child: Row(
        children: [
          avatarPlataforma(plataforma, tamanho: 50),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['produto'].toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Pal.texto,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$plataforma • Margem: $margem%',
                  style: const TextStyle(
                    color: Pal.textoSuave,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                dinheiro(valorLucro),
                style: TextStyle(
                  color: valorLucro >= 0 ? Pal.dourado : Pal.vermelho,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'lucro',
                style: TextStyle(color: Pal.textoSuave, fontSize: 11.5),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Histórico de vendas'),
        actions: [_botaoAtualizar()],
      ),
      body: RefreshIndicator(
        onRefresh: _atualizar,
        color: Pal.esmeralda,
        backgroundColor: Pal.cartaoClaro,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _historico,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return estadoVazio(
                icone: Icons.error_outline,
                titulo: 'Erro ao carregar o histórico.',
                texto: 'Puxe a tela para baixo para tentar de novo.',
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final itens = snapshot.data!;

            if (itens.isEmpty) {
              return estadoVazio(
                icone: Icons.history,
                titulo: 'Nenhuma simulação salva ainda.',
                texto:
                    'Faça um cálculo na aba Calculadora e ele aparece aqui automaticamente.',
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              itemCount: itens.length,
              itemBuilder: (context, index) {
                return _itemHistorico(itens[index]);
              },
            );
          },
        ),
      ),
    );
  }
}

class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key});

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
  late Future<List<Map<String, dynamic>>> _historico;

  static const plataformas = ['Mercado Livre', 'Shopee', 'TikTok Shop'];

  @override
  void initState() {
    super.initState();

    _historico = LocalDB.listar();
  }

  Future<void> _atualizar() async {
    setState(() => _historico = LocalDB.listar());

    await _historico;
  }

  String dinheiro(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  String porcentagem(double valor) {
    return '${valor.toStringAsFixed(2).replaceAll('.', ',')}%';
  }

  double soma(List<Map<String, dynamic>> itens, String coluna) {
    var total = 0.0;

    for (final item in itens) {
      total += (item[coluna] as num?)?.toDouble() ?? 0;
    }

    return total;
  }

  double margemMedia(List<Map<String, dynamic>> itens) {
    if (itens.isEmpty) return 0;

    return soma(itens, 'margem') / itens.length;
  }

  Widget _botaoAtualizar() {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: IconButton(
        tooltip: 'Atualizar resumo',
        onPressed: _atualizar,
        style: IconButton.styleFrom(
          backgroundColor: Pal.cartao,
          side: const BorderSide(color: Pal.borda),
        ),
        icon: const Icon(Icons.refresh, color: Pal.esmeralda),
      ),
    );
  }

  Widget linha(String rotulo, String valor, {Color? corValor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            rotulo,
            style: const TextStyle(color: Pal.textoSuave, fontSize: 14.5),
          ),
          Text(
            valor,
            style: TextStyle(
              color: corValor ?? Pal.texto,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _estatistica(String rotulo, String valor) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              valor,
              style: const TextStyle(
                color: Pal.texto,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            rotulo.toUpperCase(),
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Pal.textoSuave,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cartaoLucroTotal(List<Map<String, dynamic>> itens) {
    final lucroTotal = soma(itens, 'lucro');
    final positivo = lucroTotal >= 0;

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: positivo
              ? const [Color(0xFF0F5C3E), Color(0xFF093D29)]
              : const [Color(0xFF4A2328), Color(0xFF33161A)],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: (positivo ? Pal.esmeralda : Pal.vermelho).withAlpha(90),
        ),
        boxShadow: [
          BoxShadow(
            color: (positivo ? Pal.esmeralda : Pal.vermelho).withAlpha(55),
            blurRadius: 30,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned(
              top: -70,
              right: -50,
              child: _Brilho(
                cor: (positivo ? Pal.dourado : Pal.vermelho).withAlpha(46),
                tamanho: 210,
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.account_balance_wallet_outlined,
                        color: positivo ? Pal.dourado : Pal.vermelho,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'LUCRO TOTAL',
                        style: TextStyle(
                          color: Pal.textoSuave,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      dinheiro(lucroTotal),
                      style: TextStyle(
                        color: positivo ? Pal.dourado : Pal.vermelho,
                        fontSize: 48,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Divider(color: Pal.borda, height: 1),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      _estatistica('Vendas', '${itens.length}'),
                      Container(
                        width: 1,
                        height: 36,
                        color: Pal.borda,
                      ),
                      _estatistica(
                        'Faturamento',
                        dinheiro(soma(itens, 'venda')),
                      ),
                      Container(
                        width: 1,
                        height: 36,
                        color: Pal.borda,
                      ),
                      _estatistica(
                        'Margem média',
                        porcentagem(margemMedia(itens)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget cartaoPlataforma(
    String plataforma,
    List<Map<String, dynamic>> itens,
  ) {
    final lucroTotal = soma(itens, 'lucro');
    final cor = corPlataforma(plataforma);

    return Container(
      decoration: decoracaoCartao(),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: cor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          avatarPlataforma(plataforma, tamanho: 42),
                          const SizedBox(width: 12),
                          Text(
                            plataforma,
                            style: const TextStyle(
                              color: Pal.texto,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      linha('Vendas', '${itens.length}'),
                      linha(
                        'Lucro total',
                        dinheiro(lucroTotal),
                        corValor:
                            lucroTotal >= 0 ? Pal.dourado : Pal.vermelho,
                      ),
                      linha('Faturamento', dinheiro(soma(itens, 'venda'))),
                      linha(
                        'Margem média',
                        porcentagem(margemMedia(itens)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cartaoMaisLucrativo(Map<String, dynamic> item) {
    final lucroItem = (item['lucro'] as num?)?.toDouble() ?? 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: decoracaoCartao(corBorda: Pal.dourado.withAlpha(80)),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF2D98C), Color(0xFFC9A227)],
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Pal.dourado.withAlpha(80),
                  blurRadius: 16,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: const Icon(
              Icons.emoji_events,
              color: Color(0xFF4A3803),
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['produto'].toString(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Pal.texto,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${item['plataforma']}',
                  style: const TextStyle(
                    color: Pal.textoSuave,
                    fontSize: 13.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            dinheiro(lucroItem),
            style: TextStyle(
              color: lucroItem >= 0 ? Pal.dourado : Pal.vermelho,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Resumo de vendas'),
        actions: [_botaoAtualizar()],
      ),
      body: RefreshIndicator(
        onRefresh: _atualizar,
        color: Pal.esmeralda,
        backgroundColor: Pal.cartaoClaro,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _historico,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return estadoVazio(
                icone: Icons.error_outline,
                titulo: 'Erro ao carregar o resumo.',
                texto: 'Puxe a tela para baixo para tentar de novo.',
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final itens = snapshot.data!;

            if (itens.isEmpty) {
              return estadoVazio(
                icone: Icons.bar_chart,
                titulo: 'Nenhum cálculo salvo ainda.',
                texto:
                    'Faça um cálculo na aba Calculadora e o resumo '
                    'das suas vendas aparece aqui.',
              );
            }

            var maisLucrativo = itens.first;

            for (final item in itens) {
              final lucroItem = (item['lucro'] as num?)?.toDouble() ?? 0;

              final lucroAtual =
                  (maisLucrativo['lucro'] as num?)?.toDouble() ?? 0;

              if (lucroItem > lucroAtual) {
                maisLucrativo = item;
              }
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                _cartaoLucroTotal(itens),
                const SizedBox(height: 26),
                rotuloSecao('LUCRO POR PLATAFORMA'),
                const SizedBox(height: 12),
                for (final plataforma in plataformas) ...[
                  cartaoPlataforma(
                    plataforma,
                    itens
                        .where((item) => item['plataforma'] == plataforma)
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 14),
                rotuloSecao('PRODUTO MAIS LUCRATIVO'),
                const SizedBox(height: 12),
                _cartaoMaisLucrativo(maisLucrativo),
              ],
            );
          },
        ),
      ),
    );
  }
}
