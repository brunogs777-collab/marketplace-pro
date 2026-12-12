import 'dart:math' as math;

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

  static Future<void> excluir(int id) async {
    final database = await db;

    await database.delete('historico', where: 'id = ?', whereArgs: [id]);
  }

  /// Cálculo mais recente de uma plataforma (para reaproveitar as taxas).
  static Future<Map<String, dynamic>?> ultimoDaPlataforma(
    String plataforma,
  ) async {
    final database = await db;

    final linhas = await database.query(
      'historico',
      where: 'plataforma = ?',
      whereArgs: [plataforma],
      orderBy: 'id DESC',
      limit: 1,
    );

    return linhas.isEmpty ? null : linhas.first;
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

const plataformasApp = ['Mercado Livre', 'Shopee', 'TikTok Shop'];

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

/// Nome curto da plataforma, para caber nos gráficos e chips.
String nomeCurtoPlataforma(String plataforma) {
  switch (plataforma) {
    case 'Mercado Livre':
      return 'Merc. Livre';
    case 'TikTok Shop':
      return 'TikTok';
    default:
      return plataforma;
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

// ---------------------------------------------------------------------------
// Formatação e contas compartilhadas
// ---------------------------------------------------------------------------

String dinheiro(double valor) {
  return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
}

/// Valor curto para os gráficos: R$ 350, R$ 1,2 mil.
String dinheiroCurto(double valor) {
  final sinal = valor < 0 ? '-' : '';
  final absoluto = valor.abs();

  if (absoluto >= 1000) {
    final mil = absoluto / 1000;
    final texto = mil == mil.roundToDouble()
        ? mil.toStringAsFixed(0)
        : mil.toStringAsFixed(1).replaceAll('.', ',');

    return '${sinal}R\$ $texto mil';
  }

  return '${sinal}R\$ ${absoluto.toStringAsFixed(0)}';
}

String porcentagem(double valor) {
  return '${valor.toStringAsFixed(2).replaceAll('.', ',')}%';
}

/// Número para preencher os campos: 15, 4,50 (sem zeros sobrando).
String numeroParaCampo(double valor) {
  if (valor == valor.roundToDouble()) {
    return valor.toStringAsFixed(0);
  }

  return valor.toStringAsFixed(2).replaceAll('.', ',');
}

double numeroDe(Map<String, dynamic> item, String coluna) {
  return (item[coluna] as num?)?.toDouble() ?? 0;
}

double somaColuna(List<Map<String, dynamic>> itens, String coluna) {
  var total = 0.0;

  for (final item in itens) {
    total += numeroDe(item, coluna);
  }

  return total;
}

double margemMediaDe(List<Map<String, dynamic>> itens) {
  if (itens.isEmpty) return 0;

  return somaColuna(itens, 'margem') / itens.length;
}

String dataFormatada(Map<String, dynamic> item) {
  final data = DateTime.tryParse(item['data']?.toString() ?? '');

  if (data == null) return '';

  String dois(int n) => n.toString().padLeft(2, '0');

  return '${dois(data.day)}/${dois(data.month)}/${data.year} '
      'às ${dois(data.hour)}:${dois(data.minute)}';
}

/// Lucro somado de um mês, para os gráficos.
class MesLucro {
  final String rotulo;
  final double total;
  final bool atual;

  const MesLucro(this.rotulo, this.total, this.atual);
}

/// Lucro dos últimos 6 meses (incluindo o mês atual).
List<MesLucro> lucroUltimosMeses(List<Map<String, dynamic>> itens) {
  const nomes = [
    'jan', 'fev', 'mar', 'abr', 'mai', 'jun',
    'jul', 'ago', 'set', 'out', 'nov', 'dez',
  ];

  final agora = DateTime.now();
  final meses = <MesLucro>[];

  for (var i = 5; i >= 0; i--) {
    final referencia = DateTime(agora.year, agora.month - i);
    var total = 0.0;

    for (final item in itens) {
      final data = DateTime.tryParse(item['data']?.toString() ?? '');

      if (data != null &&
          data.year == referencia.year &&
          data.month == referencia.month) {
        total += numeroDe(item, 'lucro');
      }
    }

    meses.add(MesLucro(nomes[referencia.month - 1], total, i == 0));
  }

  return meses;
}

Future<void> copiarTexto(
  BuildContext context,
  String texto,
  String mensagem,
) async {
  await Clipboard.setData(ClipboardData(text: texto));

  if (!context.mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(mensagem)),
  );
}

/// Texto de um cálculo, pronto para colar no WhatsApp.
String textoDoCalculo(Map<String, dynamic> item) {
  final lucro = numeroDe(item, 'lucro');

  return '📦 ${item['produto']}\n'
      'Plataforma: ${item['plataforma']}\n'
      'Custo: ${dinheiro(numeroDe(item, 'custo'))}\n'
      'Preço de venda: ${dinheiro(numeroDe(item, 'venda'))}\n'
      'Comissão: ${dinheiro(numeroDe(item, 'valor_comissao'))} '
      '(${numeroParaCampo(numeroDe(item, 'comissao_percentual'))}%)\n'
      'Tarifa fixa: ${dinheiro(numeroDe(item, 'tarifa_fixa'))}\n'
      'Frete: ${dinheiro(numeroDe(item, 'frete'))}\n'
      'Embalagem: ${dinheiro(numeroDe(item, 'embalagem'))}\n'
      '💰 Lucro: ${dinheiro(lucro)} '
      '(margem de ${porcentagem(numeroDe(item, 'margem'))})';
}

// ---------------------------------------------------------------------------
// Fundo, estados vazios e animações
// ---------------------------------------------------------------------------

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

/// Animação de entrada suave (sobe e aparece), com atraso pela posição.
class EntradaAnimada extends StatelessWidget {
  final Widget child;
  final int indice;

  const EntradaAnimada({super.key, required this.child, this.indice = 0});

  @override
  Widget build(BuildContext context) {
    final atraso = math.min(indice, 8) * 55;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 480 + atraso),
      curve: Curves.easeOutCubic,
      builder: (context, t, filho) {
        final visivel = ((t * (480 + atraso) - atraso) / 480).clamp(0.0, 1.0);

        return Opacity(
          opacity: visivel,
          child: Transform.translate(
            offset: Offset(0, 22 * (1 - visivel)),
            child: filho,
          ),
        );
      },
      child: child,
    );
  }
}

/// Estado vazio bonito, usado nas telas sem dados.
Widget estadoVazio({
  required IconData icone,
  required String titulo,
  required String texto,
}) {
  return ListView(
    padding: const EdgeInsets.all(28),
    children: [
      const SizedBox(height: 90),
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

/// Botão de atualizar usado nos cabeçalhos das telas.
Widget botaoAtualizar(VoidCallback aoTocar, String dica) {
  return Padding(
    padding: const EdgeInsets.only(right: 10),
    child: IconButton(
      tooltip: dica,
      onPressed: aoTocar,
      style: IconButton.styleFrom(
        backgroundColor: Pal.cartao,
        side: const BorderSide(color: Pal.borda),
      ),
      icon: const Icon(Icons.refresh, color: Pal.esmeralda),
    ),
  );
}

// ---------------------------------------------------------------------------
// Gráfico de barras (desenhado à mão, sem dependência nova)
// ---------------------------------------------------------------------------

class BarraGrafico {
  final String rotulo;
  final double valor;
  final Color cor;
  final bool destaque;

  const BarraGrafico({
    required this.rotulo,
    required this.valor,
    required this.cor,
    this.destaque = false,
  });
}

class GraficoBarras extends StatelessWidget {
  final List<BarraGrafico> barras;
  final double altura;

  const GraficoBarras({super.key, required this.barras, this.altura = 196});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 850),
      curve: Curves.easeOutCubic,
      builder: (context, progresso, _) {
        return SizedBox(
          height: altura,
          width: double.infinity,
          child: CustomPaint(
            painter: _PintorBarras(barras, progresso),
          ),
        );
      },
    );
  }
}

class _PintorBarras extends CustomPainter {
  final List<BarraGrafico> barras;
  final double progresso;

  _PintorBarras(this.barras, this.progresso);

  void _texto(
    Canvas canvas,
    String texto,
    Offset centro,
    TextStyle estilo,
  ) {
    final pintor = TextPainter(
      text: TextSpan(text: texto, style: estilo),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    pintor.paint(
      canvas,
      Offset(centro.dx - pintor.width / 2, centro.dy - pintor.height / 2),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (barras.isEmpty) return;

    const espacoValor = 24.0;
    const espacoRotulo = 24.0;
    final alturaGrafico = size.height - espacoValor - espacoRotulo;

    var maior = 0.0;
    var menor = 0.0;

    for (final barra in barras) {
      maior = math.max(maior, barra.valor);
      menor = math.min(menor, barra.valor);
    }

    var faixa = maior - menor;

    if (faixa <= 0) faixa = 1;

    final yBase = espacoValor + alturaGrafico * (maior / faixa);
    final larguraFaixa = size.width / barras.length;
    final larguraBarra = math.min(larguraFaixa * 0.52, 46.0);

    // Linha da base.
    canvas.drawLine(
      Offset(0, yBase),
      Offset(size.width, yBase),
      Paint()
        ..color = Pal.borda
        ..strokeWidth = 1,
    );

    for (var i = 0; i < barras.length; i++) {
      final barra = barras[i];
      final centroX = larguraFaixa * i + larguraFaixa / 2;
      final alturaBarra =
          (barra.valor.abs() / faixa) * alturaGrafico * progresso;
      final negativo = barra.valor < 0;
      final cor = negativo ? Pal.vermelho : barra.cor;

      final topo = negativo ? yBase : yBase - alturaBarra;

      if (alturaBarra > 0.5) {
        final retangulo = RRect.fromRectAndCorners(
          Rect.fromLTWH(
            centroX - larguraBarra / 2,
            topo,
            larguraBarra,
            alturaBarra,
          ),
          topLeft: const Radius.circular(8),
          topRight: const Radius.circular(8),
          bottomLeft: Radius.circular(negativo ? 8 : 2),
          bottomRight: Radius.circular(negativo ? 8 : 2),
        );

        canvas.drawRRect(
          retangulo,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                cor,
                Color.lerp(cor, Colors.black, 0.35) ?? cor,
              ],
            ).createShader(retangulo.outerRect),
        );
      } else {
        // Barra zerada: um risquinho na base para não sumir.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(centroX - larguraBarra / 2, yBase - 3, larguraBarra, 3),
            const Radius.circular(2),
          ),
          Paint()..color = Pal.textoSuave.withAlpha(90),
        );
      }

      // Valor em cima (ou embaixo, se for prejuízo).
      final yValor = negativo
          ? yBase + alturaBarra + 11
          : yBase - alturaBarra - 11;

      _texto(
        canvas,
        dinheiroCurto(barra.valor),
        Offset(centroX, yValor),
        TextStyle(
          color: barra.destaque ? Pal.dourado : Pal.textoSuave,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      );

      // Rótulo embaixo.
      _texto(
        canvas,
        barra.rotulo,
        Offset(centroX, size.height - espacoRotulo / 2),
        TextStyle(
          color: barra.destaque ? Pal.texto : Pal.textoSuave,
          fontSize: 11.5,
          fontWeight: barra.destaque ? FontWeight.w800 : FontWeight.w600,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(_PintorBarras antigo) {
    return antigo.progresso != progresso || antigo.barras != barras;
  }
}

// ---------------------------------------------------------------------------
// Cartões compartilhados: item de cálculo, herói de lucro, detalhes
// ---------------------------------------------------------------------------

/// Linha de um cálculo salvo (usada no Início e no Histórico).
Widget itemCalculo(
  Map<String, dynamic> item, {
  required VoidCallback aoTocar,
}) {
  final valorLucro = numeroDe(item, 'lucro');
  final plataforma = item['plataforma'].toString();
  final margem = porcentagem(numeroDe(item, 'margem'));

  return Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: aoTocar,
      borderRadius: BorderRadius.circular(22),
      child: Container(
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
                    '$plataforma • Margem: $margem',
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
            const SizedBox(width: 4),
            const Icon(
              Icons.chevron_right,
              color: Pal.textoSuave,
              size: 20,
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _estatisticaHeroi(String rotulo, String valor) {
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

/// Cartão herói com o lucro total e as estatísticas gerais.
Widget cartaoLucroTotal(List<Map<String, dynamic>> itens) {
  final lucroTotal = somaColuna(itens, 'lucro');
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
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: lucroTotal),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (context, valor, _) {
                    return FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        dinheiro(valor),
                        style: TextStyle(
                          color: positivo ? Pal.dourado : Pal.vermelho,
                          fontSize: 48,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                const Divider(color: Pal.borda, height: 1),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _estatisticaHeroi('Vendas', '${itens.length}'),
                    Container(width: 1, height: 36, color: Pal.borda),
                    _estatisticaHeroi(
                      'Faturamento',
                      dinheiro(somaColuna(itens, 'venda')),
                    ),
                    Container(width: 1, height: 36, color: Pal.borda),
                    _estatisticaHeroi(
                      'Margem média',
                      porcentagem(margemMediaDe(itens)),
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

/// Cartão com título e gráfico de barras dentro.
Widget cartaoGrafico({
  required String titulo,
  required IconData icone,
  required List<BarraGrafico> barras,
}) {
  return Container(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
    decoration: decoracaoCartao(),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icone, color: Pal.esmeralda, size: 19),
            const SizedBox(width: 8),
            rotuloSecao(titulo),
          ],
        ),
        const SizedBox(height: 14),
        GraficoBarras(barras: barras),
      ],
    ),
  );
}

/// Barras do lucro dos últimos 6 meses (mês atual em dourado).
List<BarraGrafico> barrasDosMeses(List<Map<String, dynamic>> itens) {
  return [
    for (final mes in lucroUltimosMeses(itens))
      BarraGrafico(
        rotulo: mes.rotulo,
        valor: mes.total,
        cor: mes.atual ? Pal.dourado : Pal.esmeralda,
        destaque: mes.atual,
      ),
  ];
}

Future<bool> confirmarExclusao(BuildContext context, String produto) async {
  final resposta = await showDialog<bool>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: Pal.cartaoClaro,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: Pal.borda),
        ),
        title: const Text(
          'Excluir cálculo?',
          style: TextStyle(color: Pal.texto, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'O cálculo de "$produto" sai do histórico para sempre.',
          style: const TextStyle(color: Pal.textoSuave, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Pal.textoSuave, fontSize: 15),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Pal.vermelho,
              foregroundColor: const Color(0xFF3D0A0A),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Excluir',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ),
        ],
      );
    },
  );

  return resposta ?? false;
}

Widget _linhaDetalhe(String rotulo, String valor, {Color? corValor}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          rotulo,
          style: const TextStyle(color: Pal.textoSuave, fontSize: 15),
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

/// Folha de detalhes de um cálculo, com editar, copiar e excluir.
Future<void> mostrarDetalhesCalculo(
  BuildContext context,
  Map<String, dynamic> item, {
  required VoidCallback aoEditar,
  required Future<void> Function() aoExcluir,
}) {
  final plataforma = item['plataforma'].toString();
  final lucro = numeroDe(item, 'lucro');
  final data = dataFormatada(item);

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (contextoFolha) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF12261C), Color(0xFF0A120E)],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: Pal.borda)),
        ),
        padding: EdgeInsets.fromLTRB(
          22,
          12,
          22,
          22 + MediaQuery.of(contextoFolha).padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Pal.textoSuave.withAlpha(110),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                avatarPlataforma(plataforma, tamanho: 54),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item['produto'].toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Pal.texto,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        data.isEmpty ? plataforma : '$plataforma • $data',
                        style: const TextStyle(
                          color: Pal.textoSuave,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: decoracaoCartao(),
              child: Column(
                children: [
                  _linhaDetalhe('Custo de compra', dinheiro(numeroDe(item, 'custo'))),
                  _linhaDetalhe('Preço de venda', dinheiro(numeroDe(item, 'venda'))),
                  _linhaDetalhe(
                    'Comissão (${numeroParaCampo(numeroDe(item, 'comissao_percentual'))}%)',
                    dinheiro(numeroDe(item, 'valor_comissao')),
                  ),
                  _linhaDetalhe('Tarifa fixa', dinheiro(numeroDe(item, 'tarifa_fixa'))),
                  _linhaDetalhe('Frete', dinheiro(numeroDe(item, 'frete'))),
                  _linhaDetalhe('Embalagem', dinheiro(numeroDe(item, 'embalagem'))),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(color: Pal.borda, height: 1),
                  ),
                  _linhaDetalhe(
                    'Lucro',
                    dinheiro(lucro),
                    corValor: lucro >= 0 ? Pal.dourado : Pal.vermelho,
                  ),
                  _linhaDetalhe(
                    'Margem de lucro',
                    porcentagem(numeroDe(item, 'margem')),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(contextoFolha);

                        aoEditar();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: Pal.esmeralda,
                        foregroundColor: const Color(0xFF052E1F),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.edit_outlined, size: 20),
                      label: const Text(
                        'Editar',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        copiarTexto(
                          contextoFolha,
                          textoDoCalculo(item),
                          'Resumo copiado! É só colar no WhatsApp.',
                        );
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Pal.texto,
                        side: const BorderSide(color: Pal.borda),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.copy_outlined, size: 20),
                      label: const Text(
                        'Copiar resumo',
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: TextButton.icon(
                onPressed: () async {
                  final confirmou = await confirmarExclusao(
                    contextoFolha,
                    item['produto'].toString(),
                  );

                  if (!confirmou || !contextoFolha.mounted) return;

                  Navigator.pop(contextoFolha);

                  await aoExcluir();
                },
                style: TextButton.styleFrom(foregroundColor: Pal.vermelho),
                icon: const Icon(Icons.delete_outline, size: 20),
                label: const Text(
                  'Excluir do histórico',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

// ---------------------------------------------------------------------------
// App e navegação principal (4 abas)
// ---------------------------------------------------------------------------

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

  int versaoInicio = 0;

  int versaoHistorico = 0;

  int versaoResumo = 0;

  final _chaveCalculadora = GlobalKey<_CalculatorPageState>();

  void _irPara(int destino) {
    setState(() {
      pagina = destino;

      if (destino == 0) versaoInicio++;

      if (destino == 2) versaoHistorico++;

      if (destino == 3) versaoResumo++;
    });
  }

  /// Abre a Calculadora já preenchida com um cálculo do histórico.
  void _editarNaCalculadora(Map<String, dynamic> item) {
    _irPara(1);

    _chaveCalculadora.currentState?.carregarItem(item);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: FundoApp()),
          IndexedStack(
            index: pagina,
            children: [
              InicioPage(
                key: ValueKey(versaoInicio),
                aoNovoCalculo: () => _irPara(1),
                aoVerResumo: () => _irPara(3),
                aoEditar: _editarNaCalculadora,
              ),
              CalculatorPage(key: _chaveCalculadora),
              HistoryPage(
                key: ValueKey(versaoHistorico),
                aoEditar: _editarNaCalculadora,
              ),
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
          onDestinationSelected: _irPara,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Início',
            ),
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

// ---------------------------------------------------------------------------
// Início (painel com lucro total, gráfico, atalhos e últimos cálculos)
// ---------------------------------------------------------------------------

class InicioPage extends StatefulWidget {
  final VoidCallback aoNovoCalculo;
  final VoidCallback aoVerResumo;
  final void Function(Map<String, dynamic> item) aoEditar;

  const InicioPage({
    super.key,
    required this.aoNovoCalculo,
    required this.aoVerResumo,
    required this.aoEditar,
  });

  @override
  State<InicioPage> createState() => _InicioPageState();
}

class _InicioPageState extends State<InicioPage> {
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

  String get _saudacao {
    final hora = DateTime.now().hour;

    if (hora < 12) return 'Bom dia! Boas vendas hoje.';

    if (hora < 18) return 'Boa tarde! Boas vendas hoje.';

    return 'Boa noite! Boas vendas hoje.';
  }

  Widget _cabecalho() {
    return Row(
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
              Text(
                _saudacao,
                style: const TextStyle(color: Pal.textoSuave, fontSize: 13.5),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _atalho({
    required IconData icone,
    required String titulo,
    required String texto,
    required VoidCallback aoTocar,
    bool destaque = false,
  }) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: aoTocar,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            height: 104,
            padding: const EdgeInsets.all(16),
            decoration: destaque
                ? BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Pal.esmeraldaClaro, Color(0xFF159A68)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Pal.esmeralda.withAlpha(80),
                        blurRadius: 20,
                        offset: const Offset(0, 9),
                      ),
                    ],
                  )
                : decoracaoCartao(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icone,
                  size: 26,
                  color: destaque ? const Color(0xFF052E1F) : Pal.esmeralda,
                ),
                const SizedBox(height: 8),
                Text(
                  titulo,
                  style: TextStyle(
                    color: destaque ? const Color(0xFF052E1F) : Pal.texto,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: destaque
                        ? const Color(0xFF0A4A33)
                        : Pal.textoSuave,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _atalhos() {
    return Row(
      children: [
        _atalho(
          icone: Icons.add_circle_outline,
          titulo: 'Novo cálculo',
          texto: 'Descubra seu lucro',
          aoTocar: widget.aoNovoCalculo,
          destaque: true,
        ),
        const SizedBox(width: 12),
        _atalho(
          icone: Icons.bar_chart,
          titulo: 'Ver resumo',
          texto: 'Lucro por plataforma',
          aoTocar: widget.aoVerResumo,
        ),
      ],
    );
  }

  Widget _boasVindas() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F5C3E), Color(0xFF093D29)],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Pal.esmeralda.withAlpha(90)),
        boxShadow: [
          BoxShadow(
            color: Pal.esmeralda.withAlpha(50),
            blurRadius: 28,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.rocket_launch_outlined,
            color: Pal.dourado,
            size: 34,
          ),
          const SizedBox(height: 14),
          const Text(
            'Vamos descobrir seu lucro?',
            style: TextStyle(
              color: Pal.texto,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Faça seu primeiro cálculo e veja quanto sobra de verdade '
            'em cada venda, já descontando comissão, tarifa, frete '
            'e embalagem.',
            style: TextStyle(
              color: Pal.textoSuave,
              fontSize: 14.5,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.icon(
              onPressed: widget.aoNovoCalculo,
              style: FilledButton.styleFrom(
                backgroundColor: Pal.dourado,
                foregroundColor: const Color(0xFF4A3803),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(Icons.calculate, size: 21),
              label: const Text(
                'Fazer meu primeiro cálculo',
                style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
              ),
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
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _atualizar,
          color: Pal.esmeralda,
          backgroundColor: Pal.cartaoClaro,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _historico,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
                  children: [
                    _cabecalho(),
                    const SizedBox(height: 40),
                    const Text(
                      'Erro ao carregar seus dados. '
                      'Puxe a tela para baixo para tentar de novo.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Pal.textoSuave, fontSize: 15),
                    ),
                  ],
                );
              }

              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final itens = snapshot.data!;
              final recentes = itens.take(5).toList();

              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                children: [
                  EntradaAnimada(child: _cabecalho()),
                  const SizedBox(height: 24),
                  if (itens.isEmpty) ...[
                    EntradaAnimada(indice: 1, child: _boasVindas()),
                    const SizedBox(height: 16),
                    EntradaAnimada(indice: 2, child: _atalhos()),
                  ] else ...[
                    EntradaAnimada(
                      indice: 1,
                      child: cartaoLucroTotal(itens),
                    ),
                    const SizedBox(height: 16),
                    EntradaAnimada(indice: 2, child: _atalhos()),
                    const SizedBox(height: 16),
                    EntradaAnimada(
                      indice: 3,
                      child: cartaoGrafico(
                        titulo: 'LUCRO DOS ÚLTIMOS 6 MESES',
                        icone: Icons.show_chart,
                        barras: barrasDosMeses(itens),
                      ),
                    ),
                    const SizedBox(height: 26),
                    rotuloSecao('ÚLTIMOS CÁLCULOS'),
                    const SizedBox(height: 12),
                    for (var i = 0; i < recentes.length; i++) ...[
                      EntradaAnimada(
                        indice: 4 + i,
                        child: itemCalculo(
                          recentes[i],
                          aoTocar: () => mostrarDetalhesCalculo(
                            context,
                            recentes[i],
                            aoEditar: () => widget.aoEditar(recentes[i]),
                            aoExcluir: () async {
                              await LocalDB.excluir(
                                (recentes[i]['id'] as num).toInt(),
                              );

                              await _atualizar();

                              if (!context.mounted) return;

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Cálculo excluído.'),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Calculadora (lucro + preço ideal, com taxas que aprendem com o histórico)
// ---------------------------------------------------------------------------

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

  final lucroDesejado = TextEditingController();

  final margemDesejada = TextEditingController();

  final _rolagem = ScrollController();

  String plataforma = 'Mercado Livre';

  /// false = calcular lucro; true = calcular preço ideal.
  bool modoPrecoIdeal = false;

  /// No preço ideal: false = quero lucrar R$ X; true = quero margem de X%.
  bool querMargem = false;

  double lucro = 0;

  double margem = 0;

  double comissao = 0;

  bool calculado = false;

  double precoIdeal = 0;

  double comissaoIdeal = 0;

  double lucroIdeal = 0;

  bool precoIdealCalculado = false;

  int _versaoResultado = 0;

  @override
  void initState() {
    super.initState();

    _aplicarTaxasDaPlataforma(plataforma);
  }

  double numero(TextEditingController c) {
    return double.tryParse(c.text.replaceAll(',', '.')) ?? 0;
  }

  /// Preenche comissão e tarifa com as do último cálculo da plataforma.
  Future<void> _aplicarTaxasDaPlataforma(String nome) async {
    final ultimo = await LocalDB.ultimoDaPlataforma(nome);

    if (!mounted || ultimo == null || plataforma != nome) return;

    setState(() {
      taxa.text = numeroParaCampo(numeroDe(ultimo, 'comissao_percentual'));

      tarifa.text = numeroParaCampo(numeroDe(ultimo, 'tarifa_fixa'));
    });
  }

  /// Carrega um cálculo do histórico para editar na calculadora.
  void carregarItem(Map<String, dynamic> item) {
    setState(() {
      modoPrecoIdeal = false;

      calculado = false;

      precoIdealCalculado = false;

      plataforma = item['plataforma'].toString();

      produto.text = item['produto'].toString();

      custo.text = numeroParaCampo(numeroDe(item, 'custo'));

      venda.text = numeroParaCampo(numeroDe(item, 'venda'));

      taxa.text = numeroParaCampo(numeroDe(item, 'comissao_percentual'));

      tarifa.text = numeroParaCampo(numeroDe(item, 'tarifa_fixa'));

      frete.text = numeroParaCampo(numeroDe(item, 'frete'));

      embalagem.text = numeroParaCampo(numeroDe(item, 'embalagem'));
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_rolagem.hasClients) {
        _rolagem.animateTo(
          0,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
        );
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Cálculo carregado! Ajuste os valores e calcule de novo.'),
      ),
    );
  }

  void _aviso(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem)),
    );
  }

  void _rolarAteResultado() {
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
      _aviso('Confira o produto e os valores informados.');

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

    _rolarAteResultado();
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

    _aviso('Cálculo salvo automaticamente no histórico!');
  }

  void calcularPrecoIdeal() {
    final c = numero(custo);

    final t = numero(taxa);

    final f = numero(tarifa);

    final fr = numero(frete);

    final e = numero(embalagem);

    final base = c + f + fr + e;

    if (c < 0 || t < 0 || t >= 100 || f < 0 || fr < 0 || e < 0) {
      _aviso('Confira os valores informados.');

      return;
    }

    double preco;

    if (querMargem) {
      final m = numero(margemDesejada);

      if (margemDesejada.text.trim().isEmpty || m < 0) {
        _aviso('Informe a margem que você quer ter.');

        return;
      }

      final denominador = 1 - t / 100 - m / 100;

      if (denominador <= 0.001) {
        _aviso(
          'Com essa comissão e essa margem não dá para fechar a conta. '
          'Diminua a margem desejada.',
        );

        return;
      }

      preco = base / denominador;
    } else {
      if (lucroDesejado.text.trim().isEmpty || numero(lucroDesejado) < 0) {
        _aviso('Informe quanto você quer lucrar.');

        return;
      }

      preco = (base + numero(lucroDesejado)) / (1 - t / 100);
    }

    setState(() {
      precoIdeal = preco;

      comissaoIdeal = preco * t / 100;

      lucroIdeal = preco - base - comissaoIdeal;

      precoIdealCalculado = true;

      _versaoResultado++;
    });

    _rolarAteResultado();
  }

  void _usarPrecoIdeal() {
    setState(() {
      venda.text = numeroParaCampo(
        double.parse(precoIdeal.toStringAsFixed(2)),
      );

      modoPrecoIdeal = false;

      calculado = false;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_rolagem.hasClients) {
        _rolagem.animateTo(
          0,
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
        );
      }
    });

    _aviso('Preço preenchido! Confira e toque em "Calcular meu lucro".');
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
        onChanged: (_) {
          setState(() {
            calculado = false;

            precoIdealCalculado = false;
          });
        },
      ),
    );
  }

  /// Seletor dos dois modos: calcular lucro ou preço ideal.
  Widget seletorModo() {
    Widget opcao({
      required bool ativo,
      required IconData icone,
      required String titulo,
      required VoidCallback aoTocar,
    }) {
      return Expanded(
        child: GestureDetector(
          onTap: aoTocar,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: 52,
            decoration: BoxDecoration(
              gradient: ativo
                  ? const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [Pal.esmeraldaClaro, Color(0xFF159A68)],
                    )
                  : null,
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icone,
                  size: 20,
                  color: ativo ? const Color(0xFF052E1F) : Pal.textoSuave,
                ),
                const SizedBox(width: 7),
                Text(
                  titulo,
                  style: TextStyle(
                    color: ativo ? const Color(0xFF052E1F) : Pal.textoSuave,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Pal.campo,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: Pal.borda),
      ),
      child: Row(
        children: [
          opcao(
            ativo: !modoPrecoIdeal,
            icone: Icons.calculate,
            titulo: 'Calcular lucro',
            aoTocar: () => setState(() => modoPrecoIdeal = false),
          ),
          const SizedBox(width: 5),
          opcao(
            ativo: modoPrecoIdeal,
            icone: Icons.sell,
            titulo: 'Preço ideal',
            aoTocar: () => setState(() => modoPrecoIdeal = true),
          ),
        ],
      ),
    );
  }

  /// Seletor visual de plataforma: três cartões tocáveis com a cor da marca.
  Widget seletorPlataforma() {
    return Row(
      children: [
        for (var i = 0; i < plataformasApp.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(child: _opcaoPlataforma(plataformasApp[i])),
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

          precoIdealCalculado = false;
        });

        _aplicarTaxasDaPlataforma(nome);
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

  /// Escolha do preço ideal: lucrar um valor em R$ ou uma margem em %.
  Widget seletorDesejo() {
    Widget chip(String titulo, bool ativo, VoidCallback aoTocar) {
      return Expanded(
        child: GestureDetector(
          onTap: aoTocar,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: ativo ? Pal.dourado.withAlpha(40) : Pal.campo,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: ativo ? Pal.dourado : Pal.borda,
                width: ativo ? 1.8 : 1,
              ),
            ),
            child: Text(
              titulo,
              style: TextStyle(
                color: ativo ? Pal.dourado : Pal.textoSuave,
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        chip('Quero lucrar em R\$', !querMargem, () {
          setState(() {
            querMargem = false;

            precoIdealCalculado = false;
          });
        }),
        const SizedBox(width: 10),
        chip('Quero margem em %', querMargem, () {
          setState(() {
            querMargem = true;

            precoIdealCalculado = false;
          });
        }),
      ],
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

  Widget _cartaoAnimado(Widget filho) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(_versaoResultado),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (context, t, crianca) {
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 26 * (1 - t)),
            child: crianca,
          ),
        );
      },
      child: filho,
    );
  }

  Widget cartaoResultado() {
    final positivo = lucro >= 0;
    final corDestaque = positivo ? Pal.dourado : Pal.vermelho;

    return _cartaoAnimado(
      Container(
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
            _linhaResultado('Margem de lucro', porcentagem(margem)),
            const SizedBox(height: 16),
            const Row(
              children: [
                Icon(Icons.check_circle, color: Pal.esmeralda, size: 19),
                SizedBox(width: 8),
                Expanded(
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

  Widget cartaoPrecoIdeal() {
    final margemResultante =
        precoIdeal > 0 ? lucroIdeal / precoIdeal * 100 : 0.0;

    return _cartaoAnimado(
      Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3A2F10), Color(0xFF241C08)],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Pal.dourado.withAlpha(100)),
          boxShadow: [
            BoxShadow(
              color: Pal.dourado.withAlpha(45),
              blurRadius: 26,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.sell, color: Pal.dourado, size: 20),
                SizedBox(width: 8),
                Text(
                  'PREÇO IDEAL DE VENDA',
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
              tween: Tween(begin: 0, end: precoIdeal),
              duration: const Duration(milliseconds: 750),
              curve: Curves.easeOutCubic,
              builder: (context, valor, _) {
                return FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    dinheiro(valor),
                    style: const TextStyle(
                      color: Pal.dourado,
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
              'Anuncie por esse preço para atingir sua meta',
              style: TextStyle(color: Pal.textoSuave, fontSize: 14),
            ),
            const SizedBox(height: 16),
            const Divider(color: Pal.borda, height: 1),
            const SizedBox(height: 14),
            _linhaResultado(
              'Comissão estimada',
              dinheiro(comissaoIdeal),
            ),
            const SizedBox(height: 8),
            _linhaResultado('Você lucra', dinheiro(lucroIdeal)),
            const SizedBox(height: 8),
            _linhaResultado(
              'Margem resultante',
              porcentagem(margemResultante),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton.icon(
                onPressed: _usarPrecoIdeal,
                style: FilledButton.styleFrom(
                  backgroundColor: Pal.dourado,
                  foregroundColor: const Color(0xFF4A3803),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                icon: const Icon(Icons.check_circle_outline, size: 21),
                label: const Text(
                  'Usar esse preço',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget botaoPrincipal() {
    final ideal = modoPrecoIdeal;

    return Container(
      height: 60,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: ideal
              ? const [Color(0xFFF2D98C), Color(0xFFC9A227)]
              : const [Pal.esmeraldaClaro, Color(0xFF159A68)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: (ideal ? Pal.dourado : Pal.esmeralda).withAlpha(95),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: ideal ? calcularPrecoIdeal : calcular,
          borderRadius: BorderRadius.circular(18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                ideal ? Icons.sell : Icons.calculate,
                color: ideal
                    ? const Color(0xFF4A3803)
                    : const Color(0xFF052E1F),
                size: 24,
              ),
              const SizedBox(width: 10),
              Text(
                ideal ? 'CALCULAR PREÇO IDEAL' : 'CALCULAR MEU LUCRO',
                style: TextStyle(
                  color: ideal
                      ? const Color(0xFF4A3803)
                      : const Color(0xFF052E1F),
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

    lucroDesejado.dispose();

    margemDesejada.dispose();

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
          child: botaoPrincipal(),
        ),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          controller: _rolagem,
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
          children: [
            const Text(
              'Calculadora',
              style: TextStyle(
                color: Pal.texto,
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              modoPrecoIdeal
                  ? 'Descubra por quanto vender para lucrar o que você quer.'
                  : 'Controle seus custos e descubra seu lucro.',
              style: const TextStyle(color: Pal.textoSuave, fontSize: 14),
            ),
            const SizedBox(height: 20),
            seletorModo(),
            const SizedBox(height: 22),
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
                titulo: modoPrecoIdeal
                    ? 'Nome do produto (opcional)'
                    : 'Nome do produto',
                icone: Icons.inventory_2_outlined,
              ),
            ),
            const SizedBox(height: 18),
            rotuloSecao('MARKETPLACE'),
            const SizedBox(height: 10),
            seletorPlataforma(),
            const SizedBox(height: 20),
            campo(
              'Custo de compra do produto',
              custo,
              Icons.shopping_cart_outlined,
            ),
            if (!modoPrecoIdeal)
              campo('Preço de venda', venda, Icons.sell_outlined),
            if (modoPrecoIdeal) ...[
              rotuloSecao('QUANTO VOCÊ QUER GANHAR?'),
              const SizedBox(height: 10),
              seletorDesejo(),
              const SizedBox(height: 14),
              if (querMargem)
                campo(
                  'Margem desejada (%)',
                  margemDesejada,
                  Icons.pie_chart_outline,
                  prefixo: '',
                  sufixo: '%',
                )
              else
                campo(
                  'Lucro desejado',
                  lucroDesejado,
                  Icons.savings_outlined,
                ),
            ],
            campo(
              'Comissão da plataforma (%)',
              taxa,
              Icons.percent,
              prefixo: '',
              sufixo: '%',
            ),
            campo('Tarifa fixa', tarifa, Icons.receipt_long_outlined),
            campo(
              'Frete pago por você',
              frete,
              Icons.local_shipping_outlined,
            ),
            campo('Embalagem', embalagem, Icons.inventory_outlined),
            if (!modoPrecoIdeal && calculado) ...[
              const SizedBox(height: 8),
              cartaoResultado(),
            ],
            if (modoPrecoIdeal && precoIdealCalculado) ...[
              const SizedBox(height: 8),
              cartaoPrecoIdeal(),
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

// ---------------------------------------------------------------------------
// Histórico (busca, filtro por plataforma, detalhes, editar e excluir)
// ---------------------------------------------------------------------------

class HistoryPage extends StatefulWidget {
  final void Function(Map<String, dynamic> item) aoEditar;

  const HistoryPage({super.key, required this.aoEditar});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late Future<List<Map<String, dynamic>>> _historico;

  final _busca = TextEditingController();

  String _filtro = 'Todas';

  @override
  void initState() {
    super.initState();

    _historico = LocalDB.listar();
  }

  @override
  void dispose() {
    _busca.dispose();

    super.dispose();
  }

  Future<void> _atualizar() async {
    setState(() => _historico = LocalDB.listar());

    await _historico;
  }

  Future<void> _excluir(Map<String, dynamic> item) async {
    await LocalDB.excluir((item['id'] as num).toInt());

    await _atualizar();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cálculo excluído.')),
    );
  }

  Widget _campoBusca() {
    OutlineInputBorder borda(Color cor, double largura) {
      return OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: cor, width: largura),
      );
    }

    return TextField(
      controller: _busca,
      cursorColor: Pal.esmeralda,
      style: const TextStyle(color: Pal.texto, fontSize: 16),
      decoration: InputDecoration(
        hintText: 'Buscar produto...',
        hintStyle: const TextStyle(color: Pal.textoSuave, fontSize: 15.5),
        prefixIcon: const Icon(Icons.search, color: Pal.textoSuave),
        suffixIcon: _busca.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Limpar busca',
                onPressed: () {
                  setState(() => _busca.clear());
                },
                icon: const Icon(Icons.close, color: Pal.textoSuave),
              ),
        filled: true,
        fillColor: Pal.campo,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: borda(Pal.borda, 1),
        enabledBorder: borda(Pal.borda, 1),
        focusedBorder: borda(Pal.esmeralda, 1.8),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _chipFiltro(String nome) {
    final ativo = _filtro == nome;
    final cor = nome == 'Todas' ? Pal.esmeralda : corPlataforma(nome);

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _filtro = nome),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: ativo ? cor.withAlpha(42) : Pal.campo,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: ativo ? cor : Pal.borda,
              width: ativo ? 1.8 : 1,
            ),
          ),
          child: Text(
            nome == 'Todas' ? 'Todas' : nomeCurtoPlataforma(nome),
            style: TextStyle(
              color: ativo ? Pal.texto : Pal.textoSuave,
              fontSize: 14,
              fontWeight: ativo ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _filtros() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _chipFiltro('Todas'),
          for (final plataforma in plataformasApp) _chipFiltro(plataforma),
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
        actions: [botaoAtualizar(_atualizar, 'Atualizar histórico')],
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

            final termo = _busca.text.trim().toLowerCase();

            final filtrados = itens.where((item) {
              final daPlataforma =
                  _filtro == 'Todas' || item['plataforma'] == _filtro;

              final doTermo = termo.isEmpty ||
                  item['produto'].toString().toLowerCase().contains(termo);

              return daPlataforma && doTermo;
            }).toList();

            final lucroFiltrado = somaColuna(filtrados, 'lucro');

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
              children: [
                _campoBusca(),
                const SizedBox(height: 12),
                _filtros(),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      filtrados.length == 1
                          ? '1 cálculo'
                          : '${filtrados.length} cálculos',
                      style: const TextStyle(
                        color: Pal.textoSuave,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Lucro: ${dinheiro(lucroFiltrado)}',
                      style: TextStyle(
                        color:
                            lucroFiltrado >= 0 ? Pal.dourado : Pal.vermelho,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (filtrados.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(26),
                    decoration: decoracaoCartao(),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.search_off,
                          color: Pal.textoSuave,
                          size: 40,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Nada encontrado.',
                          style: TextStyle(
                            color: Pal.texto,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Tente outro nome ou limpe o filtro da plataforma.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Pal.textoSuave,
                            fontSize: 14,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  for (var i = 0; i < filtrados.length; i++) ...[
                    EntradaAnimada(
                      indice: i,
                      child: itemCalculo(
                        filtrados[i],
                        aoTocar: () => mostrarDetalhesCalculo(
                          context,
                          filtrados[i],
                          aoEditar: () => widget.aoEditar(filtrados[i]),
                          aoExcluir: () => _excluir(filtrados[i]),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Resumo (gráficos por plataforma e por mês, cartões e copiar resumo)
// ---------------------------------------------------------------------------

class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key});

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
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

  List<Map<String, dynamic>> _daPlataforma(
    List<Map<String, dynamic>> itens,
    String plataforma,
  ) {
    return itens.where((item) => item['plataforma'] == plataforma).toList();
  }

  Widget _linha(String rotulo, String valor, {Color? corValor}) {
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

  Widget _cartaoPlataforma(
    String plataforma,
    List<Map<String, dynamic>> itens,
  ) {
    final lucroTotal = somaColuna(itens, 'lucro');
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
                      _linha('Vendas', '${itens.length}'),
                      _linha(
                        'Lucro total',
                        dinheiro(lucroTotal),
                        corValor:
                            lucroTotal >= 0 ? Pal.dourado : Pal.vermelho,
                      ),
                      _linha(
                        'Faturamento',
                        dinheiro(somaColuna(itens, 'venda')),
                      ),
                      _linha(
                        'Margem média',
                        porcentagem(margemMediaDe(itens)),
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
    final lucroItem = numeroDe(item, 'lucro');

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

  String _textoResumo(
    List<Map<String, dynamic>> itens,
    Map<String, dynamic> maisLucrativo,
  ) {
    final linhas = <String>[
      '📊 Resumo Marketplace PRO',
      'Lucro total: ${dinheiro(somaColuna(itens, 'lucro'))}',
      'Vendas: ${itens.length}',
      'Faturamento: ${dinheiro(somaColuna(itens, 'venda'))}',
      'Margem média: ${porcentagem(margemMediaDe(itens))}',
      '',
    ];

    for (final plataforma in plataformasApp) {
      final daPlataforma = _daPlataforma(itens, plataforma);

      linhas.add(
        '$plataforma: ${daPlataforma.length} vendas, '
        'lucro de ${dinheiro(somaColuna(daPlataforma, 'lucro'))}',
      );
    }

    linhas.add('');
    linhas.add(
      '🏆 Produto mais lucrativo: ${maisLucrativo['produto']} '
      '(${dinheiro(numeroDe(maisLucrativo, 'lucro'))})',
    );

    return linhas.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Resumo de vendas'),
        actions: [botaoAtualizar(_atualizar, 'Atualizar resumo')],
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
              if (numeroDe(item, 'lucro') >
                  numeroDe(maisLucrativo, 'lucro')) {
                maisLucrativo = item;
              }
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                EntradaAnimada(child: cartaoLucroTotal(itens)),
                const SizedBox(height: 16),
                EntradaAnimada(
                  indice: 1,
                  child: cartaoGrafico(
                    titulo: 'LUCRO POR PLATAFORMA',
                    icone: Icons.bar_chart,
                    barras: [
                      for (final plataforma in plataformasApp)
                        BarraGrafico(
                          rotulo: nomeCurtoPlataforma(plataforma),
                          valor: somaColuna(
                            _daPlataforma(itens, plataforma),
                            'lucro',
                          ),
                          cor: corPlataforma(plataforma),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                EntradaAnimada(
                  indice: 2,
                  child: cartaoGrafico(
                    titulo: 'LUCRO DOS ÚLTIMOS 6 MESES',
                    icone: Icons.show_chart,
                    barras: barrasDosMeses(itens),
                  ),
                ),
                const SizedBox(height: 26),
                rotuloSecao('DETALHE POR PLATAFORMA'),
                const SizedBox(height: 12),
                for (var i = 0; i < plataformasApp.length; i++) ...[
                  EntradaAnimada(
                    indice: 3 + i,
                    child: _cartaoPlataforma(
                      plataformasApp[i],
                      _daPlataforma(itens, plataformasApp[i]),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 14),
                rotuloSecao('PRODUTO MAIS LUCRATIVO'),
                const SizedBox(height: 12),
                EntradaAnimada(
                  indice: 6,
                  child: _cartaoMaisLucrativo(maisLucrativo),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: OutlinedButton.icon(
                    onPressed: () => copiarTexto(
                      context,
                      _textoResumo(itens, maisLucrativo),
                      'Resumo copiado! É só colar no WhatsApp.',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Pal.esmeralda,
                      side: BorderSide(
                        color: Pal.esmeralda.withAlpha(140),
                        width: 1.4,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: const Icon(Icons.copy_outlined, size: 21),
                    label: const Text(
                      'Copiar resumo para o WhatsApp',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
