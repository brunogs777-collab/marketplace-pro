import 'dart:convert';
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
  static const _colunasExtrasHistorico = <String, String>{
    'imposto_percentual': 'REAL NOT NULL DEFAULT 0',
    'ads_percentual': 'REAL NOT NULL DEFAULT 0',
    'afiliado_percentual': 'REAL NOT NULL DEFAULT 0',
    'devolucao_percentual': 'REAL NOT NULL DEFAULT 0',
    'cupom': 'REAL NOT NULL DEFAULT 0',
    'valor_imposto': 'REAL NOT NULL DEFAULT 0',
    'valor_ads': 'REAL NOT NULL DEFAULT 0',
    'valor_afiliado': 'REAL NOT NULL DEFAULT 0',
    'valor_devolucao': 'REAL NOT NULL DEFAULT 0',
  };

  static const colunasHistorico = <String>[
    'id',
    'produto',
    'plataforma',
    'custo',
    'venda',
    'lucro',
    'margem',
    'data',
    'comissao_percentual',
    'tarifa_fixa',
    'frete',
    'embalagem',
    'valor_comissao',
    'imposto_percentual',
    'ads_percentual',
    'afiliado_percentual',
    'devolucao_percentual',
    'cupom',
    'valor_imposto',
    'valor_ads',
    'valor_afiliado',
    'valor_devolucao',
  ];

  static const colunasCatalogo = <String>[
    'id',
    'nome',
    'sku',
    'custo',
    'plataforma',
    'preco',
    'comissao_percentual',
    'tarifa_fixa',
    'frete',
    'embalagem',
    'imposto_percentual',
    'ads_percentual',
    'afiliado_percentual',
    'devolucao_percentual',
    'cupom',
    'lucro',
    'margem',
    'kit_itens',
    'criado_em',
    'atualizado_em',
  ];

  static const colunasTaxas = <String>[
    'plataforma',
    'comissao_percentual',
    'tarifa_fixa',
    'limite_degrau',
    'atualizado_em',
  ];

  static Future<Database> get db async {
    return openDatabase(
      p.join(await getDatabasesPath(), 'marketplace_pro.db'),
      version: 3,
      onCreate: (database, version) async {
        await _criarHistorico(database);
        await _criarTabelasV3(database);
        await _semearTaxas(database);
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _adicionarColunasSeFaltarem(database, 'historico', const {
            'comissao_percentual': 'REAL NOT NULL DEFAULT 0',
            'tarifa_fixa': 'REAL NOT NULL DEFAULT 0',
            'frete': 'REAL NOT NULL DEFAULT 0',
            'embalagem': 'REAL NOT NULL DEFAULT 0',
            'valor_comissao': 'REAL NOT NULL DEFAULT 0',
          });
        }

        if (oldVersion < 3) {
          // Migração somente aditiva: a tabela historico e suas linhas
          // existentes são preservadas integralmente.
          await _adicionarColunasSeFaltarem(
            database,
            'historico',
            _colunasExtrasHistorico,
          );
          await _criarTabelasV3(database);
          await _semearTaxas(database, aproveitarHistorico: true);
        }
      },
    );
  }

  static Future<void> _criarHistorico(Database database) async {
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
        valor_comissao REAL NOT NULL DEFAULT 0,
        imposto_percentual REAL NOT NULL DEFAULT 0,
        ads_percentual REAL NOT NULL DEFAULT 0,
        afiliado_percentual REAL NOT NULL DEFAULT 0,
        devolucao_percentual REAL NOT NULL DEFAULT 0,
        cupom REAL NOT NULL DEFAULT 0,
        valor_imposto REAL NOT NULL DEFAULT 0,
        valor_ads REAL NOT NULL DEFAULT 0,
        valor_afiliado REAL NOT NULL DEFAULT 0,
        valor_devolucao REAL NOT NULL DEFAULT 0
      )
    ''');
  }

  static Future<void> _criarTabelasV3(Database database) async {
    await database.execute('''
      CREATE TABLE IF NOT EXISTS catalogo (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL DEFAULT '',
        sku TEXT NOT NULL DEFAULT '',
        custo REAL NOT NULL DEFAULT 0,
        plataforma TEXT NOT NULL DEFAULT 'Mercado Livre',
        preco REAL NOT NULL DEFAULT 0,
        comissao_percentual REAL NOT NULL DEFAULT 0,
        tarifa_fixa REAL NOT NULL DEFAULT 0,
        frete REAL NOT NULL DEFAULT 0,
        embalagem REAL NOT NULL DEFAULT 0,
        imposto_percentual REAL NOT NULL DEFAULT 0,
        ads_percentual REAL NOT NULL DEFAULT 0,
        afiliado_percentual REAL NOT NULL DEFAULT 0,
        devolucao_percentual REAL NOT NULL DEFAULT 0,
        cupom REAL NOT NULL DEFAULT 0,
        lucro REAL NOT NULL DEFAULT 0,
        margem REAL NOT NULL DEFAULT 0,
        kit_itens TEXT NOT NULL DEFAULT '',
        criado_em TEXT NOT NULL DEFAULT '',
        atualizado_em TEXT NOT NULL DEFAULT ''
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS taxas_plataforma (
        plataforma TEXT PRIMARY KEY,
        comissao_percentual REAL NOT NULL DEFAULT 15,
        tarifa_fixa REAL NOT NULL DEFAULT 4,
        limite_degrau REAL NOT NULL DEFAULT 79,
        atualizado_em TEXT NOT NULL DEFAULT ''
      )
    ''');

    await database.execute('''
      CREATE TABLE IF NOT EXISTS configuracoes (
        chave TEXT PRIMARY KEY,
        valor REAL NOT NULL DEFAULT 0
      )
    ''');
  }

  static Future<void> _adicionarColunasSeFaltarem(
    Database database,
    String tabela,
    Map<String, String> colunas,
  ) async {
    final existentes = await database.rawQuery('PRAGMA table_info($tabela)');
    final nomes = existentes.map((linha) => linha['name'].toString()).toSet();

    for (final entrada in colunas.entries) {
      if (!nomes.contains(entrada.key)) {
        await database.execute(
          'ALTER TABLE $tabela ADD COLUMN ${entrada.key} ${entrada.value}',
        );
      }
    }
  }

  static Future<void> _semearTaxas(
    Database database, {
    bool aproveitarHistorico = false,
  }) async {
    for (final plataforma in plataformasApp) {
      var comissao = 15.0;
      var tarifa = 4.0;
      var atualizadoEm = '';

      if (aproveitarHistorico) {
        final linhas = await database.query(
          'historico',
          where: 'plataforma = ?',
          whereArgs: [plataforma],
          orderBy: 'id DESC',
          limit: 1,
        );

        if (linhas.isNotEmpty) {
          comissao =
              (linhas.first['comissao_percentual'] as num?)?.toDouble() ?? 15;
          tarifa = (linhas.first['tarifa_fixa'] as num?)?.toDouble() ?? 4;
          atualizadoEm = linhas.first['data']?.toString() ?? '';
        }
      }

      await database.insert('taxas_plataforma', {
        'plataforma': plataforma,
        'comissao_percentual': comissao,
        'tarifa_fixa': tarifa,
        'limite_degrau': 79,
        'atualizado_em': atualizadoEm,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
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

  static Future<List<Map<String, dynamic>>> listarTaxas() async {
    final database = await db;
    final linhas = await database.query('taxas_plataforma');
    final porPlataforma = {
      for (final linha in linhas) linha['plataforma'].toString(): linha,
    };

    return [
      for (final plataforma in plataformasApp)
        porPlataforma[plataforma] ??
            {
              'plataforma': plataforma,
              'comissao_percentual': 15.0,
              'tarifa_fixa': 4.0,
              'limite_degrau': 79.0,
              'atualizado_em': '',
            },
    ];
  }

  static Future<Map<String, dynamic>?> taxaDaPlataforma(
    String plataforma,
  ) async {
    final taxas = await listarTaxas();

    for (final taxa in taxas) {
      if (taxa['plataforma'] == plataforma) return taxa;
    }

    return null;
  }

  static Future<void> salvarTaxa(Map<String, dynamic> dados) async {
    final database = await db;

    await database.insert(
      'taxas_plataforma',
      dados,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<double> lerConfiguracao(String chave) async {
    final database = await db;
    final linhas = await database.query(
      'configuracoes',
      where: 'chave = ?',
      whereArgs: [chave],
      limit: 1,
    );

    if (linhas.isEmpty) return 0;

    return (linhas.first['valor'] as num?)?.toDouble() ?? 0;
  }

  static Future<void> salvarConfiguracao(String chave, double valor) async {
    final database = await db;

    await database.insert('configuracoes', {
      'chave': chave,
      'valor': valor,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<List<Map<String, dynamic>>> listarCatalogo() async {
    final database = await db;

    return database.query('catalogo', orderBy: 'nome COLLATE NOCASE ASC');
  }

  static Future<int> salvarProdutoCatalogo(Map<String, dynamic> dados) async {
    final database = await db;
    final copia = Map<String, dynamic>.from(dados);
    final id = (copia.remove('id') as num?)?.toInt();

    if (id == null) {
      return database.insert('catalogo', copia);
    }

    await database.update('catalogo', copia, where: 'id = ?', whereArgs: [id]);

    return id;
  }

  static Future<void> excluirProdutoCatalogo(int id) async {
    final database = await db;

    await database.delete('catalogo', where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> duplicarProdutoCatalogo(
    Map<String, dynamic> produto,
  ) async {
    final database = await db;
    final copia = Map<String, dynamic>.from(produto)..remove('id');
    final agora = DateTime.now().toIso8601String();

    copia['nome'] = '${copia['nome']} (cópia)';
    copia['criado_em'] = agora;
    copia['atualizado_em'] = agora;

    await database.insert('catalogo', copia);
  }

  static Future<Map<String, dynamic>> dadosBackup() async {
    final database = await db;

    return {
      'app': 'Marketplace PRO',
      'versaoBanco': 3,
      'exportadoEm': DateTime.now().toIso8601String(),
      'historico': await database.query('historico', orderBy: 'id ASC'),
      'catalogo': await database.query('catalogo', orderBy: 'id ASC'),
      'taxas': await database.query('taxas_plataforma'),
      'configuracoes': await database.query('configuracoes'),
    };
  }

  static Map<String, dynamic> _filtrarColunas(
    Map<dynamic, dynamic> origem,
    List<String> colunas,
  ) {
    final resultado = <String, dynamic>{};

    for (final coluna in colunas) {
      if (!origem.containsKey(coluna)) continue;

      final valor = origem[coluna];

      if (valor == null || valor is num || valor is String) {
        resultado[coluna] = valor;
      }
    }

    return resultado;
  }

  /// Substitui os dados locais pelo backup já validado pela tela.
  /// Tudo acontece numa transação: se algo falhar, nada é apagado.
  static Future<void> restaurarBackup(Map<String, dynamic> backup) async {
    final database = await db;

    List<dynamic> lista(String chave) {
      final valor = backup[chave];
      return valor is List ? valor : const [];
    }

    await database.transaction((transacao) async {
      await transacao.delete('historico');
      await transacao.delete('catalogo');
      await transacao.delete('taxas_plataforma');
      await transacao.delete('configuracoes');

      for (final item in lista('historico')) {
        if (item is Map) {
          await transacao.insert(
            'historico',
            _filtrarColunas(item, colunasHistorico),
          );
        }
      }

      for (final item in lista('catalogo')) {
        if (item is Map) {
          await transacao.insert(
            'catalogo',
            _filtrarColunas(item, colunasCatalogo),
          );
        }
      }

      for (final item in lista('taxas')) {
        if (item is Map) {
          final taxa = _filtrarColunas(item, colunasTaxas);

          if (taxa['plataforma'] != null) {
            await transacao.insert(
              'taxas_plataforma',
              taxa,
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }
      }

      for (final item in lista('configuracoes')) {
        if (item is Map && item['chave'] != null) {
          await transacao.insert('configuracoes', {
            'chave': item['chave'].toString(),
            'valor': (item['valor'] as num?)?.toDouble() ?? 0,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
    });

    // Garante as três plataformas mesmo se o backup for antigo/incompleto.
    await _semearTaxas(database);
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
  return FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Text(
      texto,
      maxLines: 1,
      style: const TextStyle(
        color: Pal.textoSuave,
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.6,
      ),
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

/// Todos os valores que entram numa conta de venda.
///
/// Percentuais (comissão, imposto, Ads, afiliado e devolução) incidem sobre
/// o preço de venda. Tarifa, frete, embalagem e cupom são valores fixos.
class EntradaCalculo {
  final double custo;
  final double venda;
  final double comissaoPercentual;
  final double tarifaFixa;
  final double frete;
  final double embalagem;
  final double impostoPercentual;
  final double adsPercentual;
  final double afiliadoPercentual;
  final double devolucaoPercentual;
  final double cupom;

  const EntradaCalculo({
    required this.custo,
    required this.venda,
    required this.comissaoPercentual,
    required this.tarifaFixa,
    required this.frete,
    required this.embalagem,
    this.impostoPercentual = 0,
    this.adsPercentual = 0,
    this.afiliadoPercentual = 0,
    this.devolucaoPercentual = 0,
    this.cupom = 0,
  });

  double get percentualTotal =>
      comissaoPercentual +
      impostoPercentual +
      adsPercentual +
      afiliadoPercentual +
      devolucaoPercentual;

  double get custosFixos => custo + tarifaFixa + frete + embalagem + cupom;

  bool get valoresValidos =>
      custo >= 0 &&
      venda > 0 &&
      comissaoPercentual >= 0 &&
      tarifaFixa >= 0 &&
      frete >= 0 &&
      embalagem >= 0 &&
      impostoPercentual >= 0 &&
      adsPercentual >= 0 &&
      afiliadoPercentual >= 0 &&
      devolucaoPercentual >= 0 &&
      cupom >= 0 &&
      percentualTotal < 100;

  ResultadoCalculo calcular() => ResultadoCalculo(this);

  EntradaCalculo comVenda(double novaVenda) {
    return EntradaCalculo(
      custo: custo,
      venda: novaVenda,
      comissaoPercentual: comissaoPercentual,
      tarifaFixa: tarifaFixa,
      frete: frete,
      embalagem: embalagem,
      impostoPercentual: impostoPercentual,
      adsPercentual: adsPercentual,
      afiliadoPercentual: afiliadoPercentual,
      devolucaoPercentual: devolucaoPercentual,
      cupom: cupom,
    );
  }

  EntradaCalculo comTaxas(double comissao, double tarifa) {
    return EntradaCalculo(
      custo: custo,
      venda: venda,
      comissaoPercentual: comissao,
      tarifaFixa: tarifa,
      frete: frete,
      embalagem: embalagem,
      impostoPercentual: impostoPercentual,
      adsPercentual: adsPercentual,
      afiliadoPercentual: afiliadoPercentual,
      devolucaoPercentual: devolucaoPercentual,
      cupom: cupom,
    );
  }
}

class ResultadoCalculo {
  final EntradaCalculo entrada;

  const ResultadoCalculo(this.entrada);

  double _percentual(double percentual) => entrada.venda * percentual / 100;

  double get comissao => _percentual(entrada.comissaoPercentual);
  double get imposto => _percentual(entrada.impostoPercentual);
  double get ads => _percentual(entrada.adsPercentual);
  double get afiliado => _percentual(entrada.afiliadoPercentual);
  double get devolucao => _percentual(entrada.devolucaoPercentual);

  double get lucro =>
      entrada.venda -
      entrada.custosFixos -
      comissao -
      imposto -
      ads -
      afiliado -
      devolucao;

  double get margem => entrada.venda <= 0 ? 0 : lucro / entrada.venda * 100;

  /// Preço em que o lucro fica exatamente zero.
  double? get precoMinimo {
    final denominador = 1 - entrada.percentualTotal / 100;

    if (denominador <= 0.001) return null;

    return entrada.custosFixos / denominador;
  }

  /// Maior desconto sobre o preço atual sem entrar no prejuízo.
  double get descontoMaximo {
    final minimo = precoMinimo;

    if (minimo == null || entrada.venda <= 0 || lucro <= 0) return 0;

    return math.max(0, (1 - minimo / entrada.venda) * 100);
  }

  double get markup => entrada.custo <= 0 ? 0 : entrada.venda / entrada.custo;

  /// Maior custo de compra que ainda mantém a margem alvo no preço atual.
  double custoMaximoParaMargem(double margemAlvo) {
    final outrosFixos =
        entrada.tarifaFixa + entrada.frete + entrada.embalagem + entrada.cupom;

    return entrada.venda * (1 - (entrada.percentualTotal + margemAlvo) / 100) -
        outrosFixos;
  }

  ResultadoCalculo simularDesconto(double descontoPercentual) {
    final novoPreco = entrada.venda * (1 - descontoPercentual / 100);

    return entrada.comVenda(math.max(0, novoPreco)).calcular();
  }

  /// Teto total de anúncio por venda antes de zerar o lucro.
  /// Se já existe Ads % na conta, ele entra nesse teto.
  double get gastoMaximoAnuncio => math.max(0, lucro + ads);

  double get acosMaximo =>
      entrada.venda <= 0 ? 0 : gastoMaximoAnuncio / entrada.venda * 100;

  double? get roasMinimo =>
      gastoMaximoAnuncio <= 0 ? null : entrada.venda / gastoMaximoAnuncio;

  int? unidadesParaCobrir(double custosFixosMes) {
    if (custosFixosMes <= 0 || lucro <= 0) return null;

    return (custosFixosMes / lucro).ceil();
  }
}

/// Preço necessário para atingir lucro desejado ou margem desejada,
/// já considerando comissão e todos os custos percentuais/fixos.
double? precoParaMeta({
  required EntradaCalculo base,
  double? lucroDesejado,
  double? margemDesejada,
}) {
  final denominador =
      1 - base.percentualTotal / 100 - (margemDesejada ?? 0) / 100;

  if (denominador <= 0.001) return null;

  return (base.custosFixos + (lucroDesejado ?? 0)) / denominador;
}

/// Sugestões ,90 e ,99 próximas do preço informado.
List<double> precosPsicologicos(double preco) {
  if (preco <= 0) return const [];

  double maisPerto(double centavos) {
    final inteiro = preco.floorToDouble();
    final candidatos = <double>[
      inteiro - 1 + centavos,
      inteiro + centavos,
      inteiro + 1 + centavos,
    ].where((valor) => valor > 0).toList();

    candidatos.sort((a, b) => (a - preco).abs().compareTo((b - preco).abs()));

    return candidatos.first;
  }

  final sugestoes = <double>[maisPerto(0.90), maisPerto(0.99)];
  sugestoes.sort();

  return sugestoes;
}

String dataCurta(String? iso) {
  final data = DateTime.tryParse(iso ?? '');

  if (data == null) return '';

  String dois(int n) => n.toString().padLeft(2, '0');

  return '${dois(data.day)}/${dois(data.month)}/${data.year}';
}

bool taxasEstaoVelhas(String? iso) {
  final data = DateTime.tryParse(iso ?? '');

  if (data == null) return true;

  return DateTime.now().difference(data).inDays > 60;
}

double numeroDigitado(String texto) {
  var limpo = texto.trim().replaceAll('R\$', '').replaceAll('%', '').trim();

  // Aceita 1.234,56 e também 1234.56.
  if (limpo.contains(',') && limpo.contains('.')) {
    limpo = limpo.replaceAll('.', '').replaceAll(',', '.');
  } else {
    limpo = limpo.replaceAll(',', '.');
  }

  return double.tryParse(limpo) ?? 0;
}

String numeroCsv(Object? valor) {
  final numero = (valor as num?)?.toDouble() ?? 0;

  return numero.toStringAsFixed(2).replaceAll('.', ',');
}

String campoCsv(Object? valor) {
  final texto = valor?.toString() ?? '';

  if (texto.contains(';') || texto.contains('"') || texto.contains('\n')) {
    return '"${texto.replaceAll('"', '""')}"';
  }

  return texto;
}

/// Decoração dos campos nas telas novas (Catálogo, Taxas e Backup).
InputDecoration decoracaoCampoPremium({
  required String titulo,
  required IconData icone,
  String? prefixo,
  String? sufixo,
  String? ajuda,
}) {
  OutlineInputBorder borda(Color cor, double largura) {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: cor, width: largura),
    );
  }

  return InputDecoration(
    labelText: titulo,
    helperText: ajuda,
    helperStyle: const TextStyle(color: Pal.textoSuave, fontSize: 12.5),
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

Widget campoNumericoPremium({
  required String titulo,
  required TextEditingController controller,
  required IconData icone,
  String prefixo = 'R\$ ',
  String? sufixo,
  String? ajuda,
  ValueChanged<String>? aoMudar,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      cursorColor: Pal.esmeralda,
      style: const TextStyle(
        color: Pal.texto,
        fontSize: 17,
        fontWeight: FontWeight.w600,
      ),
      decoration: decoracaoCampoPremium(
        titulo: titulo,
        icone: icone,
        prefixo: prefixo.isEmpty ? null : prefixo,
        sufixo: sufixo,
        ajuda: ajuda,
      ),
      onChanged: aoMudar,
    ),
  );
}

Widget campoTextoPremium({
  required String titulo,
  required TextEditingController controller,
  required IconData icone,
  String? ajuda,
  int linhas = 1,
  TextCapitalization capitalizacao = TextCapitalization.words,
  ValueChanged<String>? aoMudar,
}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: controller,
      maxLines: linhas,
      textCapitalization: capitalizacao,
      cursorColor: Pal.esmeralda,
      style: const TextStyle(
        color: Pal.texto,
        fontSize: 16.5,
        fontWeight: FontWeight.w600,
      ),
      decoration: decoracaoCampoPremium(
        titulo: titulo,
        icone: icone,
        ajuda: ajuda,
      ),
      onChanged: aoMudar,
    ),
  );
}

Widget botaoPremium({
  required String titulo,
  required IconData icone,
  required VoidCallback? aoTocar,
  bool dourado = false,
  bool contorno = false,
}) {
  if (contorno) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton.icon(
        onPressed: aoTocar,
        style: OutlinedButton.styleFrom(
          foregroundColor: Pal.esmeralda,
          side: BorderSide(color: Pal.esmeralda.withAlpha(140), width: 1.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: Icon(icone, size: 21),
        label: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            titulo,
            maxLines: 1,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
          ),
        ),
      ),
    );
  }

  return Container(
    height: 58,
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: dourado
            ? const [Color(0xFFF2D98C), Color(0xFFC9A227)]
            : const [Pal.esmeraldaClaro, Color(0xFF159A68)],
      ),
      borderRadius: BorderRadius.circular(17),
      boxShadow: [
        BoxShadow(
          color: (dourado ? Pal.dourado : Pal.esmeralda).withAlpha(85),
          blurRadius: 20,
          offset: const Offset(0, 8),
        ),
      ],
    ),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: aoTocar,
        borderRadius: BorderRadius.circular(17),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icone,
              color: dourado
                  ? const Color(0xFF4A3803)
                  : const Color(0xFF052E1F),
              size: 22,
            ),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: dourado
                      ? const Color(0xFF4A3803)
                      : const Color(0xFF052E1F),
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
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
    'jan',
    'fev',
    'mar',
    'abr',
    'mai',
    'jun',
    'jul',
    'ago',
    'set',
    'out',
    'nov',
    'dez',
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

  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(mensagem)));
}

String _linhasExtrasTexto(Map<String, dynamic> item) {
  final linhas = <String>[];

  void adicionar(String rotulo, String percentual, String valor) {
    if (numeroDe(item, percentual) > 0) {
      linhas.add(
        '$rotulo: ${dinheiro(numeroDe(item, valor))} '
        '(${numeroParaCampo(numeroDe(item, percentual))}%)',
      );
    }
  }

  adicionar('Imposto', 'imposto_percentual', 'valor_imposto');
  adicionar('Ads', 'ads_percentual', 'valor_ads');
  adicionar('Afiliado', 'afiliado_percentual', 'valor_afiliado');
  adicionar('Devolução', 'devolucao_percentual', 'valor_devolucao');

  if (numeroDe(item, 'cupom') > 0) {
    linhas.add('Cupom: ${dinheiro(numeroDe(item, 'cupom'))}');
  }

  return linhas.isEmpty ? '' : '${linhas.join('\n')}\n';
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
      '${_linhasExtrasTexto(item)}'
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
          gradient: RadialGradient(colors: [cor, cor.withAlpha(0)]),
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
        style: const TextStyle(
          color: Pal.textoSuave,
          fontSize: 14.5,
          height: 1.45,
        ),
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
          child: CustomPaint(painter: _PintorBarras(barras, progresso)),
        );
      },
    );
  }
}

class _PintorBarras extends CustomPainter {
  final List<BarraGrafico> barras;
  final double progresso;

  _PintorBarras(this.barras, this.progresso);

  void _texto(Canvas canvas, String texto, Offset centro, TextStyle estilo) {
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
              colors: [cor, Color.lerp(cor, Colors.black, 0.35) ?? cor],
            ).createShader(retangulo.outerRect),
        );
      } else {
        // Barra zerada: um risquinho na base para não sumir.
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              centroX - larguraBarra / 2,
              yBase - 3,
              larguraBarra,
              3,
            ),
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
Widget itemCalculo(Map<String, dynamic> item, {required VoidCallback aoTocar}) {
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
            const Icon(Icons.chevron_right, color: Pal.textoSuave, size: 20),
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
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            rotulo.toUpperCase(),
            maxLines: 1,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Pal.textoSuave,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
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
            Expanded(child: rotuloSecao(titulo)),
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
      children: [
        Expanded(
          child: Text(
            rotulo,
            style: const TextStyle(color: Pal.textoSuave, fontSize: 15),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              valor,
              maxLines: 1,
              style: TextStyle(
                color: corValor ?? Pal.texto,
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
              ),
            ),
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
                  _linhaDetalhe(
                    'Custo de compra',
                    dinheiro(numeroDe(item, 'custo')),
                  ),
                  _linhaDetalhe(
                    'Preço de venda',
                    dinheiro(numeroDe(item, 'venda')),
                  ),
                  _linhaDetalhe(
                    'Comissão (${numeroParaCampo(numeroDe(item, 'comissao_percentual'))}%)',
                    dinheiro(numeroDe(item, 'valor_comissao')),
                  ),
                  _linhaDetalhe(
                    'Tarifa fixa',
                    dinheiro(numeroDe(item, 'tarifa_fixa')),
                  ),
                  _linhaDetalhe('Frete', dinheiro(numeroDe(item, 'frete'))),
                  _linhaDetalhe(
                    'Embalagem',
                    dinheiro(numeroDe(item, 'embalagem')),
                  ),
                  if (numeroDe(item, 'imposto_percentual') > 0)
                    _linhaDetalhe(
                      'Imposto (${numeroParaCampo(numeroDe(item, 'imposto_percentual'))}%)',
                      dinheiro(numeroDe(item, 'valor_imposto')),
                    ),
                  if (numeroDe(item, 'ads_percentual') > 0)
                    _linhaDetalhe(
                      'Ads (${numeroParaCampo(numeroDe(item, 'ads_percentual'))}%)',
                      dinheiro(numeroDe(item, 'valor_ads')),
                    ),
                  if (numeroDe(item, 'afiliado_percentual') > 0)
                    _linhaDetalhe(
                      'Afiliado (${numeroParaCampo(numeroDe(item, 'afiliado_percentual'))}%)',
                      dinheiro(numeroDe(item, 'valor_afiliado')),
                    ),
                  if (numeroDe(item, 'devolucao_percentual') > 0)
                    _linhaDetalhe(
                      'Devolução (${numeroParaCampo(numeroDe(item, 'devolucao_percentual'))}%)',
                      dinheiro(numeroDe(item, 'valor_devolucao')),
                    ),
                  if (numeroDe(item, 'cupom') > 0)
                    _linhaDetalhe('Cupom', dinheiro(numeroDe(item, 'cupom'))),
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
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Copiar resumo',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w700,
                          ),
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
// App e navegação principal (5 abas)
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
        appBarTheme: const AppBarThemeData(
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
          insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 154),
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

  int versaoCatalogo = 0;

  int versaoHistorico = 0;

  int versaoResumo = 0;

  final _chaveCalculadora = GlobalKey<_CalculatorPageState>();

  void _irPara(int destino) {
    setState(() {
      pagina = destino;

      if (destino == 0) versaoInicio++;

      if (destino == 2) versaoCatalogo++;

      if (destino == 3) versaoHistorico++;

      if (destino == 4) versaoResumo++;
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
                aoVerResumo: () => _irPara(4),
                aoEditar: _editarNaCalculadora,
              ),
              CalculatorPage(key: _chaveCalculadora),
              CatalogPage(
                key: ValueKey(versaoCatalogo),
                aoCarregar: _editarNaCalculadora,
              ),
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
              label: 'Calcular',
            ),
            NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Catálogo',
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
          child: const Icon(Icons.trending_up, color: Colors.white, size: 30),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: RichText(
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
              ),
              const SizedBox(height: 2),
              Text(
                _saudacao,
                style: const TextStyle(color: Pal.textoSuave, fontSize: 13.5),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'Taxas das plataformas',
          onPressed: () {
            Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const TaxasPage()));
          },
          style: IconButton.styleFrom(
            backgroundColor: Pal.cartao,
            side: const BorderSide(color: Pal.borda),
          ),
          icon: const Icon(Icons.tune, color: Pal.esmeralda),
        ),
        const SizedBox(width: 8),
        IconButton(
          tooltip: 'Exportar e backup',
          onPressed: () {
            Navigator.of(
              context,
            ).push(MaterialPageRoute<void>(builder: (_) => const DadosPage()));
          },
          style: IconButton.styleFrom(
            backgroundColor: Pal.cartao,
            side: const BorderSide(color: Pal.borda),
          ),
          icon: const Icon(Icons.backup_outlined, color: Pal.dourado),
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
            height: 118,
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
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    titulo,
                    maxLines: 1,
                    style: TextStyle(
                      color: destaque ? const Color(0xFF052E1F) : Pal.texto,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: destaque ? const Color(0xFF0A4A33) : Pal.textoSuave,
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
                    EntradaAnimada(indice: 1, child: cartaoLucroTotal(itens)),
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

enum ModoCalculadora { lucro, precoIdeal, comparar }

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});

  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _ComparacaoCanal {
  final String plataforma;
  final EntradaCalculo entrada;
  final ResultadoCalculo resultado;
  final double limiteDegrau;

  const _ComparacaoCanal({
    required this.plataforma,
    required this.entrada,
    required this.resultado,
    required this.limiteDegrau,
  });
}

class _CalculatorPageState extends State<CalculatorPage> {
  final produto = TextEditingController();
  final custo = TextEditingController();
  final venda = TextEditingController();
  final taxa = TextEditingController(text: '15');
  final tarifa = TextEditingController(text: '4');
  final frete = TextEditingController(text: '0');
  final embalagem = TextEditingController(text: '0');
  final imposto = TextEditingController(text: '0');
  final ads = TextEditingController(text: '0');
  final afiliado = TextEditingController(text: '0');
  final devolucao = TextEditingController(text: '0');
  final cupom = TextEditingController(text: '0');
  final lucroDesejado = TextEditingController();
  final margemDesejada = TextEditingController();
  final margemAlvo = TextEditingController(text: '20');
  final descontoPromocao = TextEditingController(text: '10');
  final custosFixosMes = TextEditingController(text: '0');

  final _taxasComparacao = <String, TextEditingController>{
    for (final plataforma in plataformasApp)
      plataforma: TextEditingController(text: '15'),
  };
  final _tarifasComparacao = <String, TextEditingController>{
    for (final plataforma in plataformasApp)
      plataforma: TextEditingController(text: '4'),
  };

  final _rolagem = ScrollController();

  String plataforma = 'Mercado Livre';
  ModoCalculadora modo = ModoCalculadora.lucro;
  bool querMargem = false;

  Map<String, Map<String, dynamic>> _taxasSalvas = {};
  ResultadoCalculo? resultado;
  double precoIdeal = 0;
  ResultadoCalculo? resultadoPrecoIdeal;
  List<_ComparacaoCanal> comparacao = const [];
  int _versaoResultado = 0;

  @override
  void initState() {
    super.initState();
    _carregarTaxasEConfiguracoes();
  }

  double numero(TextEditingController controller) =>
      numeroDigitado(controller.text);

  Future<void> _carregarTaxasEConfiguracoes() async {
    final taxas = await LocalDB.listarTaxas();
    final fixos = await LocalDB.lerConfiguracao('custos_fixos_mes');

    if (!mounted) return;

    setState(() {
      _taxasSalvas = {
        for (final taxaSalva in taxas)
          taxaSalva['plataforma'].toString(): taxaSalva,
      };
      custosFixosMes.text = numeroParaCampo(fixos);
    });

    await _aplicarTaxasDaPlataforma(plataforma);
    await _preencherTaxasComparacao();
  }

  Future<Map<String, dynamic>> _taxaEfetiva(String nome) async {
    final salva = _taxasSalvas[nome] ?? await LocalDB.taxaDaPlataforma(nome);

    if (salva != null &&
        (salva['atualizado_em']?.toString().isNotEmpty ?? false)) {
      return salva;
    }

    final ultimo = await LocalDB.ultimoDaPlataforma(nome);

    if (ultimo != null) {
      return {
        'plataforma': nome,
        'comissao_percentual': numeroDe(ultimo, 'comissao_percentual'),
        'tarifa_fixa': numeroDe(ultimo, 'tarifa_fixa'),
        'limite_degrau': numeroDe(salva ?? const {}, 'limite_degrau') == 0
            ? 79.0
            : numeroDe(salva ?? const {}, 'limite_degrau'),
        'atualizado_em': ultimo['data']?.toString() ?? '',
      };
    }

    return salva ??
        {
          'plataforma': nome,
          'comissao_percentual': 15.0,
          'tarifa_fixa': 4.0,
          'limite_degrau': 79.0,
          'atualizado_em': '',
        };
  }

  Future<void> _aplicarTaxasDaPlataforma(String nome) async {
    final efetiva = await _taxaEfetiva(nome);

    if (!mounted || plataforma != nome) return;

    setState(() {
      _taxasSalvas[nome] = efetiva;
      taxa.text = numeroParaCampo(numeroDe(efetiva, 'comissao_percentual'));
      tarifa.text = numeroParaCampo(numeroDe(efetiva, 'tarifa_fixa'));
    });
  }

  Future<void> _preencherTaxasComparacao() async {
    for (final nome in plataformasApp) {
      final efetiva = await _taxaEfetiva(nome);

      if (!mounted) return;

      _taxasSalvas[nome] = efetiva;
      _taxasComparacao[nome]!.text = numeroParaCampo(
        numeroDe(efetiva, 'comissao_percentual'),
      );
      _tarifasComparacao[nome]!.text = numeroParaCampo(
        numeroDe(efetiva, 'tarifa_fixa'),
      );
    }

    if (mounted) setState(() {});
  }

  void carregarItem(Map<String, dynamic> item) {
    final nomeProduto = item['produto'] ?? item['nome'] ?? '';
    final preco = item.containsKey('venda') ? item['venda'] : item['preco'];

    setState(() {
      modo = ModoCalculadora.lucro;
      resultado = null;
      resultadoPrecoIdeal = null;
      comparacao = const [];
      plataforma = plataformasApp.contains(item['plataforma'])
          ? item['plataforma'].toString()
          : 'Mercado Livre';
      produto.text = nomeProduto.toString();
      custo.text = numeroParaCampo(numeroDe(item, 'custo'));
      venda.text = numeroParaCampo((preco as num?)?.toDouble() ?? 0);
      taxa.text = numeroParaCampo(numeroDe(item, 'comissao_percentual'));
      tarifa.text = numeroParaCampo(numeroDe(item, 'tarifa_fixa'));
      frete.text = numeroParaCampo(numeroDe(item, 'frete'));
      embalagem.text = numeroParaCampo(numeroDe(item, 'embalagem'));
      imposto.text = numeroParaCampo(numeroDe(item, 'imposto_percentual'));
      ads.text = numeroParaCampo(numeroDe(item, 'ads_percentual'));
      afiliado.text = numeroParaCampo(numeroDe(item, 'afiliado_percentual'));
      devolucao.text = numeroParaCampo(numeroDe(item, 'devolucao_percentual'));
      cupom.text = numeroParaCampo(numeroDe(item, 'cupom'));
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

    _aviso('Produto carregado! Confira os valores e calcule.');
  }

  void _aviso(String mensagem) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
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

  EntradaCalculo _entradaAtual({double? preco}) {
    return EntradaCalculo(
      custo: numero(custo),
      venda: preco ?? numero(venda),
      comissaoPercentual: numero(taxa),
      tarifaFixa: numero(tarifa),
      frete: numero(frete),
      embalagem: numero(embalagem),
      impostoPercentual: numero(imposto),
      adsPercentual: numero(ads),
      afiliadoPercentual: numero(afiliado),
      devolucaoPercentual: numero(devolucao),
      cupom: numero(cupom),
    );
  }

  bool _validarBase({required bool exigeProduto, required bool exigePreco}) {
    final entrada = _entradaAtual(preco: exigePreco ? null : 1);

    if ((exigeProduto && produto.text.trim().isEmpty) ||
        !entrada.valoresValidos) {
      _aviso(
        'Confira o produto e os valores. A soma dos percentuais '
        'precisa ser menor que 100%.',
      );
      return false;
    }

    return true;
  }

  Future<void> calcular() async {
    if (!_validarBase(exigeProduto: true, exigePreco: true)) return;

    final entrada = _entradaAtual();
    final calculado = entrada.calcular();

    setState(() {
      resultado = calculado;
      _versaoResultado++;
    });

    await _salvarCalculo(entrada, calculado);
    _rolarAteResultado();
  }

  Future<void> _salvarCalculo(
    EntradaCalculo entrada,
    ResultadoCalculo calculado,
  ) async {
    await LocalDB.salvar({
      'produto': produto.text.trim(),
      'plataforma': plataforma,
      'custo': entrada.custo,
      'venda': entrada.venda,
      'lucro': calculado.lucro,
      'margem': calculado.margem,
      'data': DateTime.now().toIso8601String(),
      'comissao_percentual': entrada.comissaoPercentual,
      'tarifa_fixa': entrada.tarifaFixa,
      'frete': entrada.frete,
      'embalagem': entrada.embalagem,
      'valor_comissao': calculado.comissao,
      'imposto_percentual': entrada.impostoPercentual,
      'ads_percentual': entrada.adsPercentual,
      'afiliado_percentual': entrada.afiliadoPercentual,
      'devolucao_percentual': entrada.devolucaoPercentual,
      'cupom': entrada.cupom,
      'valor_imposto': calculado.imposto,
      'valor_ads': calculado.ads,
      'valor_afiliado': calculado.afiliado,
      'valor_devolucao': calculado.devolucao,
    });

    final limite = numeroDe(
      _taxasSalvas[plataforma] ?? const {},
      'limite_degrau',
    );
    final taxaAtualizada = <String, dynamic>{
      'plataforma': plataforma,
      'comissao_percentual': entrada.comissaoPercentual,
      'tarifa_fixa': entrada.tarifaFixa,
      'limite_degrau': limite <= 0 ? 79.0 : limite,
      'atualizado_em': DateTime.now().toIso8601String(),
    };

    await LocalDB.salvarTaxa(taxaAtualizada);

    if (!mounted) return;

    setState(() => _taxasSalvas[plataforma] = taxaAtualizada);
    _aviso('Cálculo salvo automaticamente no histórico!');
  }

  Future<void> _salvarNoCatalogo() async {
    if (!_validarBase(exigeProduto: true, exigePreco: true)) return;

    final entrada = _entradaAtual();
    final calculado = entrada.calcular();
    final agora = DateTime.now().toIso8601String();

    await LocalDB.salvarProdutoCatalogo({
      'nome': produto.text.trim(),
      'sku': '',
      'custo': entrada.custo,
      'plataforma': plataforma,
      'preco': entrada.venda,
      'comissao_percentual': entrada.comissaoPercentual,
      'tarifa_fixa': entrada.tarifaFixa,
      'frete': entrada.frete,
      'embalagem': entrada.embalagem,
      'imposto_percentual': entrada.impostoPercentual,
      'ads_percentual': entrada.adsPercentual,
      'afiliado_percentual': entrada.afiliadoPercentual,
      'devolucao_percentual': entrada.devolucaoPercentual,
      'cupom': entrada.cupom,
      'lucro': calculado.lucro,
      'margem': calculado.margem,
      'kit_itens': '',
      'criado_em': agora,
      'atualizado_em': agora,
    });

    _aviso('Produto salvo no catálogo!');
  }

  void calcularPrecoIdeal() {
    if (!_validarBase(exigeProduto: false, exigePreco: false)) return;

    final base = _entradaAtual(preco: 1);
    double? preco;

    if (querMargem) {
      final margem = numero(margemDesejada);

      if (margemDesejada.text.trim().isEmpty || margem < 0) {
        _aviso('Informe a margem que você quer ter.');
        return;
      }

      preco = precoParaMeta(base: base, margemDesejada: margem);

      if (preco == null) {
        _aviso(
          'Com os percentuais informados e essa margem, a conta não fecha. '
          'Diminua a margem ou algum custo percentual.',
        );
        return;
      }
    } else {
      final desejado = numero(lucroDesejado);

      if (lucroDesejado.text.trim().isEmpty || desejado < 0) {
        _aviso('Informe quanto você quer lucrar.');
        return;
      }

      preco = precoParaMeta(base: base, lucroDesejado: desejado);

      if (preco == null) {
        _aviso('A soma dos percentuais está alta demais para fechar a conta.');
        return;
      }
    }

    final entrada = _entradaAtual(preco: preco);

    setState(() {
      precoIdeal = preco!;
      resultadoPrecoIdeal = entrada.calcular();
      _versaoResultado++;
    });

    _rolarAteResultado();
  }

  void _usarPrecoIdeal() {
    setState(() {
      venda.text = numeroParaCampo(double.parse(precoIdeal.toStringAsFixed(2)));
      modo = ModoCalculadora.lucro;
      resultado = null;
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

  void compararCanais() {
    if (!_validarBase(exigeProduto: false, exigePreco: true)) return;

    final base = _entradaAtual();
    final lista = <_ComparacaoCanal>[];

    for (final nome in plataformasApp) {
      final comissao = numero(_taxasComparacao[nome]!);
      final tarifaCanal = numero(_tarifasComparacao[nome]!);
      final entrada = base.comTaxas(comissao, tarifaCanal);

      if (!entrada.valoresValidos) {
        _aviso(
          'Confira a comissão e a tarifa de $nome. A soma dos '
          'percentuais precisa ser menor que 100%.',
        );
        return;
      }

      final limite = numeroDe(_taxasSalvas[nome] ?? const {}, 'limite_degrau');

      lista.add(
        _ComparacaoCanal(
          plataforma: nome,
          entrada: entrada,
          resultado: entrada.calcular(),
          limiteDegrau: limite <= 0 ? 79 : limite,
        ),
      );
    }

    lista.sort((a, b) => b.resultado.lucro.compareTo(a.resultado.lucro));

    setState(() {
      comparacao = lista;
      _versaoResultado++;
    });

    _rolarAteResultado();
  }

  void _usarCanal(_ComparacaoCanal canal) {
    setState(() {
      plataforma = canal.plataforma;
      taxa.text = numeroParaCampo(canal.entrada.comissaoPercentual);
      tarifa.text = numeroParaCampo(canal.entrada.tarifaFixa);
      modo = ModoCalculadora.lucro;
      resultado = null;
    });

    _aviso('${canal.plataforma} selecionado! Confira e calcule para salvar.');
  }

  Future<void> _abrirTaxas() async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const TaxasPage()));

    if (!mounted) return;

    await _carregarTaxasEConfiguracoes();
  }

  InputDecoration decoracaoCampo({
    required String titulo,
    required IconData icone,
    String? prefixo,
    String? sufixo,
    String? ajuda,
  }) {
    return decoracaoCampoPremium(
      titulo: titulo,
      icone: icone,
      prefixo: prefixo,
      sufixo: sufixo,
      ajuda: ajuda,
    );
  }

  Widget campo(
    String titulo,
    TextEditingController controller,
    IconData icone, {
    String prefixo = 'R\$ ',
    String? sufixo,
    String? ajuda,
    bool manterResultado = false,
    ValueChanged<String>? aoMudar,
  }) {
    return campoNumericoPremium(
      titulo: titulo,
      controller: controller,
      icone: icone,
      prefixo: prefixo,
      sufixo: sufixo,
      ajuda: ajuda,
      aoMudar: (valor) {
        if (!manterResultado) {
          setState(() {
            resultado = null;
            resultadoPrecoIdeal = null;
            comparacao = const [];
          });
        } else {
          setState(() {});
        }

        aoMudar?.call(valor);
      },
    );
  }

  Widget seletorModo() {
    Widget opcao({
      required ModoCalculadora valor,
      required IconData icone,
      required String titulo,
    }) {
      final ativo = modo == valor;

      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => modo = valor),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            height: 54,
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
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icone,
                  size: 20,
                  color: ativo ? const Color(0xFF052E1F) : Pal.textoSuave,
                ),
                const SizedBox(height: 2),
                Text(
                  titulo,
                  maxLines: 1,
                  style: TextStyle(
                    color: ativo ? const Color(0xFF052E1F) : Pal.textoSuave,
                    fontSize: 12.5,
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
            valor: ModoCalculadora.lucro,
            icone: Icons.calculate,
            titulo: 'Lucro',
          ),
          const SizedBox(width: 5),
          opcao(
            valor: ModoCalculadora.precoIdeal,
            icone: Icons.sell,
            titulo: 'Preço ideal',
          ),
          const SizedBox(width: 5),
          opcao(
            valor: ModoCalculadora.comparar,
            icone: Icons.compare_arrows,
            titulo: 'Comparar',
          ),
        ],
      ),
    );
  }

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
          resultado = null;
          resultadoPrecoIdeal = null;
        });

        _aplicarTaxasDaPlataforma(nome);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        height: 106,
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
                fontWeight: selecionada ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget cartaoTaxas() {
    final salva = _taxasSalvas[plataforma];
    final atualizadoEm = salva?['atualizado_em']?.toString() ?? '';
    final data = dataCurta(atualizadoEm);
    final velha = taxasEstaoVelhas(atualizadoEm);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _abrirTaxas,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: velha ? Pal.dourado.withAlpha(24) : Pal.campo,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: velha ? Pal.dourado.withAlpha(110) : Pal.borda,
            ),
          ),
          child: Row(
            children: [
              Icon(
                velha ? Icons.warning_amber_outlined : Icons.verified_outlined,
                color: velha ? Pal.dourado : Pal.esmeralda,
                size: 24,
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.isEmpty
                          ? 'Taxas ainda não conferidas'
                          : 'Taxas atualizadas em $data',
                      style: const TextStyle(
                        color: Pal.texto,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      velha
                          ? 'Confira a regra atual da plataforma antes de anunciar.'
                          : 'Toque para conferir ou ajustar as taxas salvas.',
                      style: const TextStyle(
                        color: Pal.textoSuave,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Pal.textoSuave),
            ],
          ),
        ),
      ),
    );
  }

  Widget seletorDesejo() {
    Widget chip(String titulo, bool ativo, VoidCallback aoTocar) {
      return Expanded(
        child: GestureDetector(
          onTap: aoTocar,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 50,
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
            resultadoPrecoIdeal = null;
          });
        }),
        const SizedBox(width: 10),
        chip('Quero margem em %', querMargem, () {
          setState(() {
            querMargem = true;
            resultadoPrecoIdeal = null;
          });
        }),
      ],
    );
  }

  Widget _linhaResultado(String rotulo, String valor, {Color? cor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              rotulo,
              style: const TextStyle(color: Pal.textoSuave, fontSize: 14.5),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                valor,
                maxLines: 1,
                textAlign: TextAlign.right,
                style: TextStyle(
                  color: cor ?? Pal.texto,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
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

  Widget _tituloCartao(IconData icone, String titulo, Color cor) {
    return Row(
      children: [
        Icon(icone, color: cor, size: 20),
        const SizedBox(width: 8),
        Expanded(child: rotuloSecao(titulo)),
      ],
    );
  }

  Widget cartaoResultado() {
    final calculado = resultado!;
    final entrada = calculado.entrada;
    final positivo = calculado.lucro >= 0;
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
            _tituloCartao(
              positivo ? Icons.trending_up : Icons.trending_down,
              'RESULTADO DA VENDA',
              corDestaque,
            ),
            const SizedBox(height: 14),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: calculado.lucro),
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
              'Lucro líquido estimado, com todos os custos informados',
              style: TextStyle(color: Pal.textoSuave, fontSize: 13.5),
            ),
            const SizedBox(height: 14),
            const Divider(color: Pal.borda, height: 1),
            const SizedBox(height: 10),
            _linhaResultado('Comissão', dinheiro(calculado.comissao)),
            if (entrada.impostoPercentual > 0)
              _linhaResultado('Imposto', dinheiro(calculado.imposto)),
            if (entrada.adsPercentual > 0)
              _linhaResultado('Ads', dinheiro(calculado.ads)),
            if (entrada.afiliadoPercentual > 0)
              _linhaResultado('Afiliado', dinheiro(calculado.afiliado)),
            if (entrada.devolucaoPercentual > 0)
              _linhaResultado('Devolução', dinheiro(calculado.devolucao)),
            if (entrada.cupom > 0)
              _linhaResultado('Cupom', dinheiro(entrada.cupom)),
            _linhaResultado('Margem de lucro', porcentagem(calculado.margem)),
            const SizedBox(height: 14),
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
            const SizedBox(height: 16),
            botaoPremium(
              titulo: 'Salvar no catálogo',
              icone: Icons.inventory_2_outlined,
              aoTocar: _salvarNoCatalogo,
              contorno: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget cartaoPisoSeguranca() {
    final calculado = resultado!;
    final minimo = calculado.precoMinimo;
    final alvo = numero(margemAlvo).clamp(0, 99).toDouble();
    final custoMaximo = calculado.custoMaximoParaMargem(alvo);
    final desconto = numero(descontoPromocao).clamp(0, 100).toDouble();
    final promocao = calculado.simularDesconto(desconto);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: decoracaoCartao(corBorda: Pal.dourado.withAlpha(75)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tituloCartao(
            Icons.shield_outlined,
            'PISO DE SEGURANÇA',
            Pal.dourado,
          ),
          const SizedBox(height: 12),
          _linhaResultado(
            'Preço mínimo sem prejuízo',
            minimo == null ? 'Não fecha' : dinheiro(minimo),
            cor: Pal.dourado,
          ),
          _linhaResultado(
            'Desconto máximo sem prejuízo',
            porcentagem(calculado.descontoMaximo),
          ),
          _linhaResultado(
            'Markup sobre o custo',
            calculado.markup <= 0
                ? '—'
                : '${numeroParaCampo(calculado.markup)}x',
          ),
          const SizedBox(height: 14),
          campo(
            'Margem que quero manter (%)',
            margemAlvo,
            Icons.pie_chart_outline,
            prefixo: '',
            sufixo: '%',
            manterResultado: true,
          ),
          _linhaResultado(
            'Custo máximo de compra para essa margem',
            custoMaximo < 0 ? 'Não fecha nesse preço' : dinheiro(custoMaximo),
            cor: custoMaximo < 0 ? Pal.vermelho : Pal.esmeralda,
          ),
          const SizedBox(height: 14),
          campo(
            'Simular promoção: desconto (%)',
            descontoPromocao,
            Icons.local_offer_outlined,
            prefixo: '',
            sufixo: '%',
            manterResultado: true,
          ),
          _linhaResultado(
            'Preço na promoção',
            dinheiro(promocao.entrada.venda),
          ),
          _linhaResultado(
            'Lucro na promoção',
            dinheiro(promocao.lucro),
            cor: promocao.lucro >= 0 ? Pal.dourado : Pal.vermelho,
          ),
          _linhaResultado('Margem na promoção', porcentagem(promocao.margem)),
        ],
      ),
    );
  }

  Widget cartaoAdsMetas() {
    final calculado = resultado!;
    final fixos = numero(custosFixosMes);
    final unidades = calculado.unidadesParaCobrir(fixos);
    final roas = calculado.roasMinimo;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: decoracaoCartao(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tituloCartao(
            Icons.campaign_outlined,
            'ADS E META DO MÊS',
            Pal.esmeralda,
          ),
          const SizedBox(height: 12),
          _linhaResultado(
            'Gasto máximo com anúncio por venda',
            dinheiro(calculado.gastoMaximoAnuncio),
            cor: Pal.dourado,
          ),
          _linhaResultado('ACOS máximo', porcentagem(calculado.acosMaximo)),
          _linhaResultado(
            'ROAS mínimo',
            roas == null ? 'Sem margem para Ads' : '${numeroParaCampo(roas)}x',
          ),
          const SizedBox(height: 8),
          const Text(
            'Acima desses limites, o anúncio consome todo o lucro da venda.',
            style: TextStyle(
              color: Pal.textoSuave,
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          campo(
            'Custos fixos do mês',
            custosFixosMes,
            Icons.calendar_month_outlined,
            ajuda: 'Aluguel, ferramentas, internet e outros custos mensais.',
            manterResultado: true,
            aoMudar: (valor) {
              LocalDB.salvarConfiguracao(
                'custos_fixos_mes',
                numeroDigitado(valor),
              );
            },
          ),
          _linhaResultado(
            'Vendas para cobrir os custos fixos',
            fixos <= 0
                ? 'Informe os custos do mês'
                : unidades == null
                ? 'Lucro atual não cobre'
                : '$unidades vendas',
            cor: unidades == null && fixos > 0 ? Pal.vermelho : Pal.esmeralda,
          ),
        ],
      ),
    );
  }

  Widget cartaoPrecoIdeal() {
    final calculado = resultadoPrecoIdeal!;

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
            _tituloCartao(Icons.sell, 'PREÇO IDEAL DE VENDA', Pal.dourado),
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
            const SizedBox(height: 14),
            const Divider(color: Pal.borda, height: 1),
            const SizedBox(height: 10),
            _linhaResultado('Comissão estimada', dinheiro(calculado.comissao)),
            if (calculado.entrada.impostoPercentual > 0)
              _linhaResultado('Imposto estimado', dinheiro(calculado.imposto)),
            if (calculado.entrada.adsPercentual > 0)
              _linhaResultado('Ads estimado', dinheiro(calculado.ads)),
            if (calculado.entrada.afiliadoPercentual > 0)
              _linhaResultado(
                'Afiliado estimado',
                dinheiro(calculado.afiliado),
              ),
            if (calculado.entrada.devolucaoPercentual > 0)
              _linhaResultado(
                'Devolução estimada',
                dinheiro(calculado.devolucao),
              ),
            _linhaResultado('Você lucra', dinheiro(calculado.lucro)),
            _linhaResultado('Margem resultante', porcentagem(calculado.margem)),
            const SizedBox(height: 18),
            botaoPremium(
              titulo: 'Usar esse preço',
              icone: Icons.check_circle_outline,
              aoTocar: _usarPrecoIdeal,
              dourado: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _camposTaxasCanal(String nome) {
    final salva = _taxasSalvas[nome];
    final limite = numeroDe(salva ?? const {}, 'limite_degrau');
    final atualizadoEm = salva?['atualizado_em']?.toString() ?? '';
    final data = dataCurta(atualizadoEm);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: decoracaoCartao(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              avatarPlataforma(nome, tamanho: 42),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nome,
                      style: const TextStyle(
                        color: Pal.texto,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      data.isEmpty
                          ? 'Taxas ainda não conferidas'
                          : 'Taxas atualizadas em $data',
                      style: TextStyle(
                        color: taxasEstaoVelhas(atualizadoEm)
                            ? Pal.dourado
                            : Pal.textoSuave,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Degrau: ${dinheiro(limite <= 0 ? 79 : limite)}',
                style: const TextStyle(
                  color: Pal.textoSuave,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: campo(
                  'Comissão (%)',
                  _taxasComparacao[nome]!,
                  Icons.percent,
                  prefixo: '',
                  sufixo: '%',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: campo(
                  'Tarifa fixa',
                  _tarifasComparacao[nome]!,
                  Icons.receipt_long_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _alertaDegrau(_ComparacaoCanal canal) {
    final preco = canal.entrada.venda;
    final limite = canal.limiteDegrau;

    if (preco < limite * 0.9) return const SizedBox.shrink();

    final acima = preco >= limite;

    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Pal.dourado.withAlpha(26),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Pal.dourado.withAlpha(105)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_outlined,
            color: Pal.dourado,
            size: 21,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              acima
                  ? 'Preço acima do limite de degrau salvo (${dinheiro(limite)}). '
                        'Confira a regra atual da plataforma.'
                  : 'Preço perto do limite de degrau salvo (${dinheiro(limite)}). '
                        'Confira a regra atual da plataforma.',
              style: const TextStyle(
                color: Pal.texto,
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cartaoComparacao(_ComparacaoCanal canal, bool vencedor) {
    final calculado = canal.resultado;
    final cor = corPlataforma(canal.plataforma);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: decoracaoCartao(
        corBorda: vencedor ? Pal.dourado.withAlpha(150) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              avatarPlataforma(canal.plataforma, tamanho: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  canal.plataforma,
                  style: const TextStyle(
                    color: Pal.texto,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (vencedor)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Pal.dourado,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.emoji_events,
                        size: 15,
                        color: Color(0xFF4A3803),
                      ),
                      SizedBox(width: 5),
                      Text(
                        'Melhor lucro',
                        style: TextStyle(
                          color: Color(0xFF4A3803),
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      dinheiro(calculado.lucro),
                      style: TextStyle(
                        color: calculado.lucro >= 0
                            ? Pal.dourado
                            : Pal.vermelho,
                        fontSize: 30,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Text(
                      'lucro por venda',
                      style: TextStyle(color: Pal.textoSuave, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    porcentagem(calculado.margem),
                    style: TextStyle(
                      color: cor,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const Text(
                    'margem',
                    style: TextStyle(color: Pal.textoSuave, fontSize: 12.5),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          _linhaResultado('Comissão', dinheiro(calculado.comissao)),
          _linhaResultado(
            'Taxas usadas',
            '${numeroParaCampo(canal.entrada.comissaoPercentual)}% + '
                '${dinheiro(canal.entrada.tarifaFixa)}',
          ),
          _alertaDegrau(canal),
          const SizedBox(height: 14),
          botaoPremium(
            titulo: 'Usar ${nomeCurtoPlataforma(canal.plataforma)}',
            icone: Icons.arrow_forward,
            aoTocar: () => _usarCanal(canal),
            contorno: !vencedor,
            dourado: vencedor,
          ),
        ],
      ),
    );
  }

  Widget resultadosComparacao() {
    final preco = numero(venda);
    final sugestoes = precosPsicologicos(preco);

    return _cartaoAnimado(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF123B2A), Color(0xFF0D2A1E)],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Pal.esmeralda.withAlpha(85)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _tituloCartao(
                  Icons.compare_arrows,
                  'COMPARAÇÃO DOS CANAIS',
                  Pal.esmeralda,
                ),
                const SizedBox(height: 10),
                Text(
                  'Mesmo produto, custo e preço de ${dinheiro(preco)} '
                  'nos três canais.',
                  style: const TextStyle(
                    color: Pal.textoSuave,
                    fontSize: 13.5,
                    height: 1.4,
                  ),
                ),
                if (sugestoes.length == 2) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Preços psicológicos perto do atual: '
                    '${dinheiro(sugestoes[0])} ou ${dinheiro(sugestoes[1])}',
                    style: const TextStyle(
                      color: Pal.dourado,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < comparacao.length; i++) ...[
            _cartaoComparacao(comparacao[i], i == 0),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }

  Widget botaoPrincipal() {
    final comparar = modo == ModoCalculadora.comparar;
    final ideal = modo == ModoCalculadora.precoIdeal;
    final dourado = ideal || comparar;

    return Container(
      height: 62,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: dourado
              ? const [Color(0xFFF2D98C), Color(0xFFC9A227)]
              : const [Pal.esmeraldaClaro, Color(0xFF159A68)],
        ),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: (dourado ? Pal.dourado : Pal.esmeralda).withAlpha(95),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: comparar
              ? compararCanais
              : ideal
              ? calcularPrecoIdeal
              : calcular,
          borderRadius: BorderRadius.circular(18),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                comparar
                    ? Icons.compare_arrows
                    : ideal
                    ? Icons.sell
                    : Icons.calculate,
                color: dourado
                    ? const Color(0xFF4A3803)
                    : const Color(0xFF052E1F),
                size: 24,
              ),
              const SizedBox(width: 10),
              Text(
                comparar
                    ? 'COMPARAR CANAIS'
                    : ideal
                    ? 'CALCULAR PREÇO IDEAL'
                    : 'CALCULAR MEU LUCRO',
                style: TextStyle(
                  color: dourado
                      ? const Color(0xFF4A3803)
                      : const Color(0xFF052E1F),
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _camposCustosCompletos() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 2),
      decoration: decoracaoCartao(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _tituloCartao(
            Icons.tune,
            'CUSTOS COMPLETOS (OPCIONAL)',
            Pal.esmeralda,
          ),
          const SizedBox(height: 8),
          const Text(
            'Preencha só o que você tiver. Percentuais são calculados '
            'sobre o preço de venda.',
            style: TextStyle(
              color: Pal.textoSuave,
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: campo(
                  'Imposto (%)',
                  imposto,
                  Icons.account_balance_outlined,
                  prefixo: '',
                  sufixo: '%',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: campo(
                  'Ads (%)',
                  ads,
                  Icons.campaign_outlined,
                  prefixo: '',
                  sufixo: '%',
                ),
              ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: campo(
                  'Afiliado (%)',
                  afiliado,
                  Icons.group_outlined,
                  prefixo: '',
                  sufixo: '%',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: campo(
                  'Devolução (%)',
                  devolucao,
                  Icons.assignment_return_outlined,
                  prefixo: '',
                  sufixo: '%',
                ),
              ),
            ],
          ),
          campo(
            'Cupom pago por você',
            cupom,
            Icons.confirmation_number_outlined,
          ),
        ],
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
    imposto.dispose();
    ads.dispose();
    afiliado.dispose();
    devolucao.dispose();
    cupom.dispose();
    lucroDesejado.dispose();
    margemDesejada.dispose();
    margemAlvo.dispose();
    descontoPromocao.dispose();
    custosFixosMes.dispose();

    for (final controller in _taxasComparacao.values) {
      controller.dispose();
    }

    for (final controller in _tarifasComparacao.values) {
      controller.dispose();
    }

    _rolagem.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final comparar = modo == ModoCalculadora.comparar;
    final ideal = modo == ModoCalculadora.precoIdeal;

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
              comparar
                  ? 'Veja onde o mesmo produto lucra mais.'
                  : ideal
                  ? 'Descubra por quanto vender para lucrar o que você quer.'
                  : 'Controle todos os custos e descubra seu lucro real.',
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
                titulo: modo == ModoCalculadora.lucro
                    ? 'Nome do produto'
                    : 'Nome do produto (opcional)',
                icone: Icons.inventory_2_outlined,
              ),
            ),
            const SizedBox(height: 18),
            if (!comparar) ...[
              rotuloSecao('MARKETPLACE'),
              const SizedBox(height: 10),
              seletorPlataforma(),
              const SizedBox(height: 12),
              cartaoTaxas(),
              const SizedBox(height: 20),
            ],
            campo(
              'Custo de compra do produto',
              custo,
              Icons.shopping_cart_outlined,
            ),
            if (!ideal) campo('Preço de venda', venda, Icons.sell_outlined),
            if (ideal) ...[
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
                campo('Lucro desejado', lucroDesejado, Icons.savings_outlined),
            ],
            if (!comparar) ...[
              campo(
                'Comissão da plataforma (%)',
                taxa,
                Icons.percent,
                prefixo: '',
                sufixo: '%',
              ),
              campo('Tarifa fixa', tarifa, Icons.receipt_long_outlined),
            ],
            campo('Frete pago por você', frete, Icons.local_shipping_outlined),
            campo('Embalagem', embalagem, Icons.inventory_outlined),
            _camposCustosCompletos(),
            if (comparar) ...[
              const SizedBox(height: 22),
              rotuloSecao('TAXAS DE CADA CANAL'),
              const SizedBox(height: 6),
              const Text(
                'Valores editáveis. Confira sempre a regra atual de cada plataforma.',
                style: TextStyle(color: Pal.textoSuave, fontSize: 12.5),
              ),
              const SizedBox(height: 12),
              for (final nome in plataformasApp) ...[
                _camposTaxasCanal(nome),
                const SizedBox(height: 12),
              ],
              botaoPremium(
                titulo: 'Editar taxas e limites de degrau',
                icone: Icons.tune,
                aoTocar: _abrirTaxas,
                contorno: true,
              ),
            ],
            if (modo == ModoCalculadora.lucro && resultado != null) ...[
              const SizedBox(height: 20),
              cartaoResultado(),
              const SizedBox(height: 14),
              cartaoPisoSeguranca(),
              const SizedBox(height: 14),
              cartaoAdsMetas(),
            ],
            if (ideal && resultadoPrecoIdeal != null) ...[
              const SizedBox(height: 20),
              cartaoPrecoIdeal(),
            ],
            if (comparar && comparacao.isNotEmpty) ...[
              const SizedBox(height: 20),
              resultadosComparacao(),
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
// Catálogo de produtos (cadastro, kits, filtros e recálculo em lote)
// ---------------------------------------------------------------------------

EntradaCalculo entradaDoProduto(Map<String, dynamic> produto) {
  return EntradaCalculo(
    custo: numeroDe(produto, 'custo'),
    venda: numeroDe(produto, 'preco'),
    comissaoPercentual: numeroDe(produto, 'comissao_percentual'),
    tarifaFixa: numeroDe(produto, 'tarifa_fixa'),
    frete: numeroDe(produto, 'frete'),
    embalagem: numeroDe(produto, 'embalagem'),
    impostoPercentual: numeroDe(produto, 'imposto_percentual'),
    adsPercentual: numeroDe(produto, 'ads_percentual'),
    afiliadoPercentual: numeroDe(produto, 'afiliado_percentual'),
    devolucaoPercentual: numeroDe(produto, 'devolucao_percentual'),
    cupom: numeroDe(produto, 'cupom'),
  );
}

class CatalogPage extends StatefulWidget {
  final void Function(Map<String, dynamic> produto) aoCarregar;

  const CatalogPage({super.key, required this.aoCarregar});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  late Future<List<Map<String, dynamic>>> _produtos;
  final _busca = TextEditingController();
  String _filtro = 'Todos';

  @override
  void initState() {
    super.initState();
    _produtos = LocalDB.listarCatalogo();
  }

  @override
  void dispose() {
    _busca.dispose();
    super.dispose();
  }

  Future<void> _atualizar() async {
    setState(() => _produtos = LocalDB.listarCatalogo());
    await _produtos;
  }

  void _aviso(String mensagem) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _abrirFormulario([Map<String, dynamic>? produto]) async {
    final salvou = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ProdutoCatalogoFormPage(produto: produto),
      ),
    );

    if (salvou == true) {
      await _atualizar();
      _aviso(produto == null ? 'Produto adicionado!' : 'Produto atualizado!');
    }
  }

  Future<void> _excluir(Map<String, dynamic> produto) async {
    final confirmou = await confirmarExclusao(
      context,
      produto['nome'].toString(),
    );

    if (!confirmou) return;

    await LocalDB.excluirProdutoCatalogo((produto['id'] as num).toInt());
    await _atualizar();
    _aviso('Produto excluído do catálogo.');
  }

  Future<void> _duplicar(Map<String, dynamic> produto) async {
    await LocalDB.duplicarProdutoCatalogo(produto);
    await _atualizar();
    _aviso('Produto duplicado!');
  }

  Future<void> _recalcularTodos(List<Map<String, dynamic>> produtos) async {
    if (produtos.isEmpty) return;

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (contexto) {
        return AlertDialog(
          backgroundColor: Pal.cartaoClaro,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Pal.borda),
          ),
          title: const Text(
            'Recalcular todo o catálogo?',
            style: TextStyle(color: Pal.texto, fontWeight: FontWeight.w800),
          ),
          content: const Text(
            'A comissão e a tarifa de cada produto serão trocadas pelas '
            'taxas salvas de cada plataforma, e o lucro será recalculado.',
            style: TextStyle(color: Pal.textoSuave, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(contexto, false),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Pal.textoSuave),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(contexto, true),
              style: FilledButton.styleFrom(
                backgroundColor: Pal.esmeralda,
                foregroundColor: const Color(0xFF052E1F),
              ),
              child: const Text(
                'Recalcular',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        );
      },
    );

    if (confirmou != true) return;

    final taxas = await LocalDB.listarTaxas();
    final porPlataforma = {
      for (final taxa in taxas) taxa['plataforma'].toString(): taxa,
    };
    final agora = DateTime.now().toIso8601String();

    for (final produto in produtos) {
      final taxa = porPlataforma[produto['plataforma'].toString()];
      final atualizado = Map<String, dynamic>.from(produto);

      if (taxa != null) {
        atualizado['comissao_percentual'] = numeroDe(
          taxa,
          'comissao_percentual',
        );
        atualizado['tarifa_fixa'] = numeroDe(taxa, 'tarifa_fixa');
      }

      final resultado = entradaDoProduto(atualizado).calcular();
      atualizado['lucro'] = resultado.lucro;
      atualizado['margem'] = resultado.margem;
      atualizado['atualizado_em'] = agora;

      await LocalDB.salvarProdutoCatalogo(atualizado);
    }

    await _atualizar();
    _aviso('Catálogo recalculado com as taxas salvas!');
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
        hintText: 'Buscar por nome ou SKU...',
        hintStyle: const TextStyle(color: Pal.textoSuave, fontSize: 15.5),
        prefixIcon: const Icon(Icons.search, color: Pal.textoSuave),
        suffixIcon: _busca.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Limpar busca',
                onPressed: () => setState(() => _busca.clear()),
                icon: const Icon(Icons.close, color: Pal.textoSuave),
              ),
        filled: true,
        fillColor: Pal.campo,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: borda(Pal.borda, 1),
        enabledBorder: borda(Pal.borda, 1),
        focusedBorder: borda(Pal.esmeralda, 1.8),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Widget _chipFiltro(String nome, IconData icone) {
    final ativo = _filtro == nome;

    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () => setState(() => _filtro = nome),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 15),
          decoration: BoxDecoration(
            color: ativo ? Pal.esmeralda.withAlpha(42) : Pal.campo,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: ativo ? Pal.esmeralda : Pal.borda,
              width: ativo ? 1.8 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icone,
                size: 18,
                color: ativo ? Pal.esmeralda : Pal.textoSuave,
              ),
              const SizedBox(width: 7),
              Text(
                nome,
                style: TextStyle(
                  color: ativo ? Pal.texto : Pal.textoSuave,
                  fontSize: 13.5,
                  fontWeight: ativo ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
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
          _chipFiltro('Todos', Icons.inventory_2_outlined),
          _chipFiltro('Prejuízo', Icons.trending_down),
          _chipFiltro('Margem apertada', Icons.warning_amber_outlined),
          _chipFiltro('Kits', Icons.widgets_outlined),
        ],
      ),
    );
  }

  Widget _selo(String texto, Color cor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: cor.withAlpha(32),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: cor.withAlpha(110)),
      ),
      child: Text(
        texto,
        style: TextStyle(color: cor, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    );
  }

  Widget _cartaoProduto(Map<String, dynamic> produto) {
    final lucro = numeroDe(produto, 'lucro');
    final margem = numeroDe(produto, 'margem');
    final plataforma = produto['plataforma'].toString();
    final sku = produto['sku']?.toString() ?? '';
    final kit = (produto['kit_itens']?.toString() ?? '').trim().isNotEmpty;

    return Container(
      decoration: decoracaoCartao(
        corBorda: lucro < 0 ? Pal.vermelho.withAlpha(100) : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => widget.aoCarregar(produto),
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    avatarPlataforma(plataforma, tamanho: 50),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            produto['nome'].toString(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Pal.texto,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            [
                              plataforma,
                              if (sku.isNotEmpty) 'SKU $sku',
                            ].join(' • '),
                            style: const TextStyle(
                              color: Pal.textoSuave,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              if (kit) _selo('KIT', Pal.dourado),
                              if (lucro < 0)
                                _selo('PREJUÍZO', Pal.vermelho)
                              else if (margem < 10)
                                _selo('MARGEM APERTADA', Pal.dourado),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          dinheiro(lucro),
                          style: TextStyle(
                            color: lucro >= 0 ? Pal.dourado : Pal.vermelho,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          'margem ${porcentagem(margem)}',
                          style: const TextStyle(
                            color: Pal.textoSuave,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Custo ${dinheiro(numeroDe(produto, 'custo'))}  •  '
                        'Preço ${dinheiro(numeroDe(produto, 'preco'))}',
                        style: const TextStyle(
                          color: Pal.textoSuave,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Editar produto',
                      onPressed: () => _abrirFormulario(produto),
                      icon: const Icon(
                        Icons.edit_outlined,
                        color: Pal.esmeralda,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Duplicar produto',
                      onPressed: () => _duplicar(produto),
                      icon: const Icon(
                        Icons.copy_outlined,
                        color: Pal.textoSuave,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Excluir produto',
                      onPressed: () => _excluir(produto),
                      icon: const Icon(
                        Icons.delete_outline,
                        color: Pal.vermelho,
                      ),
                    ),
                  ],
                ),
                const Text(
                  'Toque no produto para carregar na Calculadora.',
                  style: TextStyle(color: Pal.textoSuave, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Catálogo'),
        actions: [botaoAtualizar(_atualizar, 'Atualizar catálogo')],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(),
        backgroundColor: Pal.esmeralda,
        foregroundColor: const Color(0xFF052E1F),
        icon: const Icon(Icons.add),
        label: const Text(
          'Produto',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _atualizar,
        color: Pal.esmeralda,
        backgroundColor: Pal.cartaoClaro,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _produtos,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return estadoVazio(
                icone: Icons.error_outline,
                titulo: 'Erro ao carregar o catálogo.',
                texto: 'Puxe a tela para baixo para tentar de novo.',
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final produtos = snapshot.data!;
            final termo = _busca.text.trim().toLowerCase();
            final filtrados = produtos.where((produto) {
              final texto = '${produto['nome']} ${produto['sku']}'
                  .toLowerCase();
              final buscaOk = termo.isEmpty || texto.contains(termo);
              final lucro = numeroDe(produto, 'lucro');
              final margem = numeroDe(produto, 'margem');
              final kit = (produto['kit_itens']?.toString() ?? '')
                  .trim()
                  .isNotEmpty;

              final filtroOk = switch (_filtro) {
                'Prejuízo' => lucro < 0,
                'Margem apertada' => lucro >= 0 && margem < 10,
                'Kits' => kit,
                _ => true,
              };

              return buscaOk && filtroOk;
            }).toList();

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
              children: [
                const Text(
                  'Seus produtos salvos, prontos para recalcular '
                  'quando as taxas mudarem.',
                  style: TextStyle(color: Pal.textoSuave, fontSize: 14),
                ),
                const SizedBox(height: 16),
                _campoBusca(),
                const SizedBox(height: 12),
                _filtros(),
                const SizedBox(height: 14),
                botaoPremium(
                  titulo: 'Recalcular todos com as taxas atuais',
                  icone: Icons.refresh,
                  aoTocar: produtos.isEmpty
                      ? null
                      : () => _recalcularTodos(produtos),
                  contorno: true,
                ),
                const SizedBox(height: 18),
                if (produtos.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(26),
                    decoration: decoracaoCartao(),
                    child: Column(
                      children: [
                        Container(
                          width: 82,
                          height: 82,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Pal.esmeralda.withAlpha(28),
                            border: Border.all(
                              color: Pal.esmeralda.withAlpha(90),
                            ),
                          ),
                          child: const Icon(
                            Icons.inventory_2_outlined,
                            color: Pal.esmeralda,
                            size: 40,
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Nenhum produto no catálogo ainda.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Pal.texto,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Toque em Produto para cadastrar o primeiro, '
                          'ou salve um cálculo direto da Calculadora.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Pal.textoSuave,
                            fontSize: 13.5,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (filtrados.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(26),
                    decoration: decoracaoCartao(),
                    child: const Column(
                      children: [
                        Icon(Icons.search_off, color: Pal.textoSuave, size: 40),
                        SizedBox(height: 12),
                        Text(
                          'Nada encontrado nesse filtro.',
                          style: TextStyle(
                            color: Pal.texto,
                            fontSize: 16.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  )
                else ...[
                  Text(
                    filtrados.length == 1
                        ? '1 produto'
                        : '${filtrados.length} produtos',
                    style: const TextStyle(
                      color: Pal.textoSuave,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < filtrados.length; i++) ...[
                    EntradaAnimada(
                      indice: i,
                      child: _cartaoProduto(filtrados[i]),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class ProdutoCatalogoFormPage extends StatefulWidget {
  final Map<String, dynamic>? produto;

  const ProdutoCatalogoFormPage({super.key, this.produto});

  @override
  State<ProdutoCatalogoFormPage> createState() =>
      _ProdutoCatalogoFormPageState();
}

class _ProdutoCatalogoFormPageState extends State<ProdutoCatalogoFormPage> {
  late final TextEditingController nome;
  late final TextEditingController sku;
  late final TextEditingController custo;
  late final TextEditingController preco;
  late final TextEditingController comissao;
  late final TextEditingController tarifa;
  late final TextEditingController frete;
  late final TextEditingController embalagem;
  late final TextEditingController imposto;
  late final TextEditingController ads;
  late final TextEditingController afiliado;
  late final TextEditingController devolucao;
  late final TextEditingController cupom;
  late final TextEditingController itensKit;

  String plataforma = 'Mercado Livre';
  bool ehKit = false;
  bool carregandoTaxas = false;

  TextEditingController _controller(String coluna, {String padrao = '0'}) {
    final produto = widget.produto;

    if (produto == null) return TextEditingController(text: padrao);

    return TextEditingController(
      text: numeroParaCampo(numeroDe(produto, coluna)),
    );
  }

  @override
  void initState() {
    super.initState();

    final produto = widget.produto;
    nome = TextEditingController(text: produto?['nome']?.toString() ?? '');
    sku = TextEditingController(text: produto?['sku']?.toString() ?? '');
    custo = _controller('custo');
    preco = _controller('preco');
    comissao = _controller('comissao_percentual', padrao: '15');
    tarifa = _controller('tarifa_fixa', padrao: '4');
    frete = _controller('frete');
    embalagem = _controller('embalagem');
    imposto = _controller('imposto_percentual');
    ads = _controller('ads_percentual');
    afiliado = _controller('afiliado_percentual');
    devolucao = _controller('devolucao_percentual');
    cupom = _controller('cupom');
    itensKit = TextEditingController(
      text: produto?['kit_itens']?.toString() ?? '',
    );
    plataforma = plataformasApp.contains(produto?['plataforma'])
        ? produto!['plataforma'].toString()
        : 'Mercado Livre';
    ehKit = itensKit.text.trim().isNotEmpty;

    if (produto == null) {
      _aplicarTaxasSalvas(plataforma);
    }
  }

  Future<void> _aplicarTaxasSalvas(String nomePlataforma) async {
    setState(() => carregandoTaxas = true);

    final taxa = await LocalDB.taxaDaPlataforma(nomePlataforma);

    if (!mounted) return;

    setState(() {
      carregandoTaxas = false;

      if (taxa != null) {
        comissao.text = numeroParaCampo(numeroDe(taxa, 'comissao_percentual'));
        tarifa.text = numeroParaCampo(numeroDe(taxa, 'tarifa_fixa'));
      }
    });
  }

  double _numero(TextEditingController controller) =>
      numeroDigitado(controller.text);

  ({double custo, String? erro}) _custoDoKit() {
    var total = 0.0;
    final linhas = itensKit.text
        .split('\n')
        .map((linha) => linha.trim())
        .where((linha) => linha.isNotEmpty)
        .toList();

    if (linhas.isEmpty) {
      return (custo: 0, erro: 'Informe pelo menos um item do kit.');
    }

    for (final linha in linhas) {
      final partes = linha.split(';').map((parte) => parte.trim()).toList();

      if (partes.length < 2 || partes.first.isEmpty) {
        return (
          custo: 0,
          erro: 'Confira os itens do kit. Use: nome;custo;quantidade',
        );
      }

      final custoItem = numeroDigitado(partes[1]);
      final quantidade = partes.length >= 3 ? numeroDigitado(partes[2]) : 1.0;

      if (custoItem < 0 || quantidade <= 0) {
        return (custo: 0, erro: 'Confira custo e quantidade dos itens do kit.');
      }

      total += custoItem * quantidade;
    }

    return (custo: total, erro: null);
  }

  void _aviso(String mensagem) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _salvar() async {
    if (nome.text.trim().isEmpty) {
      _aviso('Informe o nome do produto.');
      return;
    }

    var custoFinal = _numero(custo);

    if (ehKit) {
      final kit = _custoDoKit();

      if (kit.erro != null) {
        _aviso(kit.erro!);
        return;
      }

      custoFinal = kit.custo;
    }

    final entrada = EntradaCalculo(
      custo: custoFinal,
      venda: _numero(preco),
      comissaoPercentual: _numero(comissao),
      tarifaFixa: _numero(tarifa),
      frete: _numero(frete),
      embalagem: _numero(embalagem),
      impostoPercentual: _numero(imposto),
      adsPercentual: _numero(ads),
      afiliadoPercentual: _numero(afiliado),
      devolucaoPercentual: _numero(devolucao),
      cupom: _numero(cupom),
    );

    if (!entrada.valoresValidos) {
      _aviso(
        'Confira os valores. O preço precisa ser maior que zero e a soma '
        'dos percentuais menor que 100%.',
      );
      return;
    }

    final resultado = entrada.calcular();
    final agora = DateTime.now().toIso8601String();
    final original = widget.produto;

    await LocalDB.salvarProdutoCatalogo({
      if (original?['id'] != null) 'id': original!['id'],
      'nome': nome.text.trim(),
      'sku': sku.text.trim(),
      'custo': entrada.custo,
      'plataforma': plataforma,
      'preco': entrada.venda,
      'comissao_percentual': entrada.comissaoPercentual,
      'tarifa_fixa': entrada.tarifaFixa,
      'frete': entrada.frete,
      'embalagem': entrada.embalagem,
      'imposto_percentual': entrada.impostoPercentual,
      'ads_percentual': entrada.adsPercentual,
      'afiliado_percentual': entrada.afiliadoPercentual,
      'devolucao_percentual': entrada.devolucaoPercentual,
      'cupom': entrada.cupom,
      'lucro': resultado.lucro,
      'margem': resultado.margem,
      'kit_itens': ehKit ? itensKit.text.trim() : '',
      'criado_em': original?['criado_em']?.toString().isNotEmpty == true
          ? original!['criado_em'].toString()
          : agora,
      'atualizado_em': agora,
    });

    if (!mounted) return;

    Navigator.pop(context, true);
  }

  Widget _seletorPlataforma() {
    return Row(
      children: [
        for (var i = 0; i < plataformasApp.length; i++) ...[
          if (i > 0) const SizedBox(width: 9),
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => plataforma = plataformasApp[i]);

                if (widget.produto == null) {
                  _aplicarTaxasSalvas(plataformasApp[i]);
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: 82,
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
                decoration: BoxDecoration(
                  color: plataforma == plataformasApp[i]
                      ? corPlataforma(plataformasApp[i]).withAlpha(38)
                      : Pal.campo,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: plataforma == plataformasApp[i]
                        ? corPlataforma(plataformasApp[i])
                        : Pal.borda,
                    width: plataforma == plataformasApp[i] ? 2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    avatarPlataforma(plataformasApp[i], tamanho: 34),
                    const SizedBox(height: 6),
                    Text(
                      nomeCurtoPlataforma(plataformasApp[i]),
                      maxLines: 1,
                      style: TextStyle(
                        color: plataforma == plataformasApp[i]
                            ? Pal.texto
                            : Pal.textoSuave,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  void dispose() {
    nome.dispose();
    sku.dispose();
    custo.dispose();
    preco.dispose();
    comissao.dispose();
    tarifa.dispose();
    frete.dispose();
    embalagem.dispose();
    imposto.dispose();
    ads.dispose();
    afiliado.dispose();
    devolucao.dispose();
    cupom.dispose();
    itensKit.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final kit = ehKit ? _custoDoKit() : null;

    return Scaffold(
      backgroundColor: Pal.fundoBase,
      appBar: AppBar(
        title: Text(widget.produto == null ? 'Novo produto' : 'Editar produto'),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
          child: botaoPremium(
            titulo: widget.produto == null
                ? 'Adicionar ao catálogo'
                : 'Salvar alterações',
            icone: Icons.check_circle_outline,
            aoTocar: _salvar,
          ),
        ),
      ),
      body: Stack(
        children: [
          const Positioned.fill(child: FundoApp()),
          SafeArea(
            top: false,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
              children: [
                campoTextoPremium(
                  titulo: 'Nome do produto',
                  controller: nome,
                  icone: Icons.inventory_2_outlined,
                ),
                campoTextoPremium(
                  titulo: 'SKU ou código (opcional)',
                  controller: sku,
                  icone: Icons.qr_code_2_outlined,
                  capitalizacao: TextCapitalization.characters,
                ),
                rotuloSecao('MARKETPLACE'),
                const SizedBox(height: 10),
                _seletorPlataforma(),
                if (carregandoTaxas) ...[
                  const SizedBox(height: 10),
                  const LinearProgressIndicator(color: Pal.esmeralda),
                ],
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: decoracaoCartao(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.widgets_outlined,
                            color: Pal.dourado,
                            size: 23,
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'É um kit?',
                                  style: TextStyle(
                                    color: Pal.texto,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  'Some o custo dos itens automaticamente.',
                                  style: TextStyle(
                                    color: Pal.textoSuave,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch(
                            value: ehKit,
                            activeThumbColor: Pal.dourado,
                            onChanged: (valor) => setState(() => ehKit = valor),
                          ),
                        ],
                      ),
                      if (ehKit) ...[
                        const SizedBox(height: 14),
                        campoTextoPremium(
                          titulo: 'Itens do kit',
                          controller: itensKit,
                          icone: Icons.list_alt_outlined,
                          linhas: 4,
                          capitalizacao: TextCapitalization.none,
                          ajuda:
                              'Um por linha: nome;custo;quantidade. '
                              'Exemplo: Camiseta;20,00;2',
                          aoMudar: (_) => setState(() {}),
                        ),
                        Text(
                          kit?.erro ??
                              'Custo total do kit: ${dinheiro(kit!.custo)}',
                          style: TextStyle(
                            color: kit?.erro == null
                                ? Pal.dourado
                                : Pal.vermelho,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (!ehKit)
                  campoNumericoPremium(
                    titulo: 'Custo de compra',
                    controller: custo,
                    icone: Icons.shopping_cart_outlined,
                  ),
                campoNumericoPremium(
                  titulo: 'Preço de venda',
                  controller: preco,
                  icone: Icons.sell_outlined,
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: campoNumericoPremium(
                        titulo: 'Comissão (%)',
                        controller: comissao,
                        icone: Icons.percent,
                        prefixo: '',
                        sufixo: '%',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: campoNumericoPremium(
                        titulo: 'Tarifa fixa',
                        controller: tarifa,
                        icone: Icons.receipt_long_outlined,
                      ),
                    ),
                  ],
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: campoNumericoPremium(
                        titulo: 'Frete',
                        controller: frete,
                        icone: Icons.local_shipping_outlined,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: campoNumericoPremium(
                        titulo: 'Embalagem',
                        controller: embalagem,
                        icone: Icons.inventory_outlined,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 2),
                  decoration: decoracaoCartao(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      rotuloSecao('CUSTOS COMPLETOS (OPCIONAL)'),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: campoNumericoPremium(
                              titulo: 'Imposto (%)',
                              controller: imposto,
                              icone: Icons.account_balance_outlined,
                              prefixo: '',
                              sufixo: '%',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: campoNumericoPremium(
                              titulo: 'Ads (%)',
                              controller: ads,
                              icone: Icons.campaign_outlined,
                              prefixo: '',
                              sufixo: '%',
                            ),
                          ),
                        ],
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: campoNumericoPremium(
                              titulo: 'Afiliado (%)',
                              controller: afiliado,
                              icone: Icons.group_outlined,
                              prefixo: '',
                              sufixo: '%',
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: campoNumericoPremium(
                              titulo: 'Devolução (%)',
                              controller: devolucao,
                              icone: Icons.assignment_return_outlined,
                              prefixo: '',
                              sufixo: '%',
                            ),
                          ),
                        ],
                      ),
                      campoNumericoPremium(
                        titulo: 'Cupom pago por você',
                        controller: cupom,
                        icone: Icons.confirmation_number_outlined,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Taxas das plataformas (editáveis, com data da última conferência)
// ---------------------------------------------------------------------------

class TaxasPage extends StatefulWidget {
  const TaxasPage({super.key});

  @override
  State<TaxasPage> createState() => _TaxasPageState();
}

class _TaxasPageState extends State<TaxasPage> {
  final _comissoes = <String, TextEditingController>{};
  final _tarifas = <String, TextEditingController>{};
  final _limites = <String, TextEditingController>{};
  Map<String, Map<String, dynamic>> _salvas = {};
  bool _carregando = true;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final taxas = await LocalDB.listarTaxas();

    if (!mounted) return;

    setState(() {
      _salvas = {for (final taxa in taxas) taxa['plataforma'].toString(): taxa};

      for (final plataforma in plataformasApp) {
        final taxa = _salvas[plataforma]!;
        _comissoes[plataforma] = TextEditingController(
          text: numeroParaCampo(numeroDe(taxa, 'comissao_percentual')),
        );
        _tarifas[plataforma] = TextEditingController(
          text: numeroParaCampo(numeroDe(taxa, 'tarifa_fixa')),
        );
        final limite = numeroDe(taxa, 'limite_degrau');
        _limites[plataforma] = TextEditingController(
          text: numeroParaCampo(limite <= 0 ? 79 : limite),
        );
      }

      _carregando = false;
    });
  }

  void _aviso(String mensagem) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _salvar() async {
    for (final plataforma in plataformasApp) {
      final comissao = numeroDigitado(_comissoes[plataforma]!.text);
      final tarifa = numeroDigitado(_tarifas[plataforma]!.text);
      final limite = numeroDigitado(_limites[plataforma]!.text);

      if (comissao < 0 || comissao >= 100 || tarifa < 0 || limite <= 0) {
        _aviso(
          'Confira os valores de $plataforma. A comissão precisa ser '
          'menor que 100% e o limite maior que zero.',
        );
        return;
      }
    }

    setState(() => _salvando = true);

    final agora = DateTime.now().toIso8601String();

    for (final plataforma in plataformasApp) {
      await LocalDB.salvarTaxa({
        'plataforma': plataforma,
        'comissao_percentual': numeroDigitado(_comissoes[plataforma]!.text),
        'tarifa_fixa': numeroDigitado(_tarifas[plataforma]!.text),
        'limite_degrau': numeroDigitado(_limites[plataforma]!.text),
        'atualizado_em': agora,
      });
    }

    if (!mounted) return;

    _aviso('Taxas salvas com a data de hoje!');
    Navigator.pop(context);
  }

  Widget _cartaoTaxa(String plataforma) {
    final salva = _salvas[plataforma];
    final atualizadoEm = salva?['atualizado_em']?.toString() ?? '';
    final data = dataCurta(atualizadoEm);
    final velha = taxasEstaoVelhas(atualizadoEm);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 4),
      decoration: decoracaoCartao(
        corBorda: velha ? Pal.dourado.withAlpha(95) : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              avatarPlataforma(plataforma, tamanho: 48),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plataforma,
                      style: const TextStyle(
                        color: Pal.texto,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      data.isEmpty
                          ? 'Taxas ainda não conferidas'
                          : 'Taxas atualizadas em $data',
                      style: TextStyle(
                        color: velha ? Pal.dourado : Pal.textoSuave,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                velha ? Icons.warning_amber_outlined : Icons.verified_outlined,
                color: velha ? Pal.dourado : Pal.esmeralda,
              ),
            ],
          ),
          if (velha) ...[
            const SizedBox(height: 12),
            const Text(
              'Essas taxas podem estar velhas. Confira a regra atual '
              'da plataforma e salve para atualizar a data.',
              style: TextStyle(
                color: Pal.textoSuave,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: campoNumericoPremium(
                  titulo: 'Comissão (%)',
                  controller: _comissoes[plataforma]!,
                  icone: Icons.percent,
                  prefixo: '',
                  sufixo: '%',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: campoNumericoPremium(
                  titulo: 'Tarifa fixa',
                  controller: _tarifas[plataforma]!,
                  icone: Icons.receipt_long_outlined,
                ),
              ),
            ],
          ),
          campoNumericoPremium(
            titulo: 'Limite de degrau para alerta',
            controller: _limites[plataforma]!,
            icone: Icons.stairs_outlined,
            ajuda:
                'O app avisa quando o preço chega perto desse valor. '
                'Confira a regra atual da plataforma.',
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    for (final controller in _comissoes.values) {
      controller.dispose();
    }
    for (final controller in _tarifas.values) {
      controller.dispose();
    }
    for (final controller in _limites.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pal.fundoBase,
      appBar: AppBar(title: const Text('Taxas das plataformas')),
      bottomNavigationBar: _carregando
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
                child: botaoPremium(
                  titulo: _salvando ? 'Salvando...' : 'Salvar taxas',
                  icone: Icons.save_outlined,
                  aoTocar: _salvando ? null : _salvar,
                ),
              ),
            ),
      body: Stack(
        children: [
          const Positioned.fill(child: FundoApp()),
          SafeArea(
            top: false,
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 26),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(17),
                        decoration: BoxDecoration(
                          color: Pal.dourado.withAlpha(24),
                          borderRadius: BorderRadius.circular(19),
                          border: Border.all(color: Pal.dourado.withAlpha(105)),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Pal.dourado,
                              size: 23,
                            ),
                            SizedBox(width: 11),
                            Expanded(
                              child: Text(
                                'Estes valores são editáveis e ficam salvos '
                                'no aparelho. Eles não são uma tabela oficial: '
                                'confira sempre a regra atual de cada '
                                'plataforma e da sua categoria.',
                                style: TextStyle(
                                  color: Pal.texto,
                                  fontSize: 13.5,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      for (final plataforma in plataformasApp) ...[
                        _cartaoTaxa(plataforma),
                        const SizedBox(height: 14),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Exportar CSV, backup completo e restauração pela área de transferência
// ---------------------------------------------------------------------------

String csvHistorico(List<Map<String, dynamic>> itens) {
  final linhas = <String>[
    [
      'id',
      'produto',
      'plataforma',
      'custo',
      'preco_venda',
      'comissao_percentual',
      'valor_comissao',
      'tarifa_fixa',
      'frete',
      'embalagem',
      'imposto_percentual',
      'valor_imposto',
      'ads_percentual',
      'valor_ads',
      'afiliado_percentual',
      'valor_afiliado',
      'devolucao_percentual',
      'valor_devolucao',
      'cupom',
      'lucro',
      'margem_percentual',
      'data',
    ].join(';'),
  ];

  for (final item in itens) {
    linhas.add(
      [
        campoCsv(item['id']),
        campoCsv(item['produto']),
        campoCsv(item['plataforma']),
        numeroCsv(item['custo']),
        numeroCsv(item['venda']),
        numeroCsv(item['comissao_percentual']),
        numeroCsv(item['valor_comissao']),
        numeroCsv(item['tarifa_fixa']),
        numeroCsv(item['frete']),
        numeroCsv(item['embalagem']),
        numeroCsv(item['imposto_percentual']),
        numeroCsv(item['valor_imposto']),
        numeroCsv(item['ads_percentual']),
        numeroCsv(item['valor_ads']),
        numeroCsv(item['afiliado_percentual']),
        numeroCsv(item['valor_afiliado']),
        numeroCsv(item['devolucao_percentual']),
        numeroCsv(item['valor_devolucao']),
        numeroCsv(item['cupom']),
        numeroCsv(item['lucro']),
        numeroCsv(item['margem']),
        campoCsv(item['data']),
      ].join(';'),
    );
  }

  return linhas.join('\n');
}

String csvCatalogo(List<Map<String, dynamic>> produtos) {
  final linhas = <String>[
    [
      'id',
      'nome',
      'sku',
      'plataforma',
      'custo',
      'preco_venda',
      'comissao_percentual',
      'tarifa_fixa',
      'frete',
      'embalagem',
      'imposto_percentual',
      'ads_percentual',
      'afiliado_percentual',
      'devolucao_percentual',
      'cupom',
      'lucro',
      'margem_percentual',
      'kit_itens',
      'atualizado_em',
    ].join(';'),
  ];

  for (final produto in produtos) {
    linhas.add(
      [
        campoCsv(produto['id']),
        campoCsv(produto['nome']),
        campoCsv(produto['sku']),
        campoCsv(produto['plataforma']),
        numeroCsv(produto['custo']),
        numeroCsv(produto['preco']),
        numeroCsv(produto['comissao_percentual']),
        numeroCsv(produto['tarifa_fixa']),
        numeroCsv(produto['frete']),
        numeroCsv(produto['embalagem']),
        numeroCsv(produto['imposto_percentual']),
        numeroCsv(produto['ads_percentual']),
        numeroCsv(produto['afiliado_percentual']),
        numeroCsv(produto['devolucao_percentual']),
        numeroCsv(produto['cupom']),
        numeroCsv(produto['lucro']),
        numeroCsv(produto['margem']),
        campoCsv(produto['kit_itens']),
        campoCsv(produto['atualizado_em']),
      ].join(';'),
    );
  }

  return linhas.join('\n');
}

class DadosPage extends StatefulWidget {
  const DadosPage({super.key});

  @override
  State<DadosPage> createState() => _DadosPageState();
}

class _DadosPageState extends State<DadosPage> {
  final _textoBackup = TextEditingController();
  int _totalHistorico = 0;
  int _totalCatalogo = 0;
  bool _carregando = true;
  bool _restaurando = false;

  @override
  void initState() {
    super.initState();
    _carregarContagens();
  }

  Future<void> _carregarContagens() async {
    final historico = await LocalDB.listar();
    final catalogo = await LocalDB.listarCatalogo();

    if (!mounted) return;

    setState(() {
      _totalHistorico = historico.length;
      _totalCatalogo = catalogo.length;
      _carregando = false;
    });
  }

  void _aviso(String mensagem) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(mensagem)));
  }

  Future<void> _exportarHistorico() async {
    final itens = await LocalDB.listar();

    if (!mounted) return;

    await copiarTexto(
      context,
      csvHistorico(itens),
      'Histórico em CSV copiado! Cole numa planilha ou envie para você.',
    );
  }

  Future<void> _exportarCatalogo() async {
    final produtos = await LocalDB.listarCatalogo();

    if (!mounted) return;

    await copiarTexto(
      context,
      csvCatalogo(produtos),
      'Catálogo em CSV copiado! Cole numa planilha ou envie para você.',
    );
  }

  Future<void> _copiarBackup() async {
    final backup = await LocalDB.dadosBackup();
    final texto = const JsonEncoder.withIndent('  ').convert(backup);

    if (!mounted) return;

    await copiarTexto(
      context,
      texto,
      'Backup completo copiado! Guarde esse texto num lugar seguro.',
    );
  }

  Future<void> _colarBackup() async {
    final dados = await Clipboard.getData(Clipboard.kTextPlain);
    final texto = dados?.text ?? '';

    if (texto.trim().isEmpty) {
      _aviso('A área de transferência está vazia.');
      return;
    }

    setState(() => _textoBackup.text = texto);
    _aviso('Backup colado. Confira e toque em Restaurar backup.');
  }

  Future<void> _restaurar() async {
    Map<String, dynamic> backup;

    try {
      final decodificado = jsonDecode(_textoBackup.text.trim());

      if (decodificado is! Map<String, dynamic>) {
        throw const FormatException('formato inválido');
      }

      backup = decodificado;
    } catch (_) {
      _aviso('Esse texto não parece um backup do Marketplace PRO.');
      return;
    }

    if (backup['historico'] is! List) {
      _aviso('Backup incompleto: falta a lista do histórico.');
      return;
    }

    int contar(String chave) {
      final valor = backup[chave];
      return valor is List ? valor.length : 0;
    }

    final confirmou = await showDialog<bool>(
      context: context,
      builder: (contexto) {
        return AlertDialog(
          backgroundColor: Pal.cartaoClaro,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: Pal.borda),
          ),
          title: const Text(
            'Substituir todos os dados?',
            style: TextStyle(color: Pal.texto, fontWeight: FontWeight.w800),
          ),
          content: Text(
            'O backup tem ${contar('historico')} cálculos e '
            '${contar('catalogo')} produtos do catálogo.\n\n'
            'Restaurar apaga os dados atuais deste aparelho e coloca '
            'os do backup no lugar.',
            style: const TextStyle(color: Pal.textoSuave, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(contexto, false),
              child: const Text(
                'Cancelar',
                style: TextStyle(color: Pal.textoSuave),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(contexto, true),
              style: FilledButton.styleFrom(
                backgroundColor: Pal.vermelho,
                foregroundColor: const Color(0xFF3D0A0A),
              ),
              child: const Text(
                'Substituir tudo',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );

    if (confirmou != true || !mounted) return;

    setState(() => _restaurando = true);

    try {
      await LocalDB.restaurarBackup(backup);
      await _carregarContagens();
      _aviso('Backup restaurado com sucesso!');
    } catch (_) {
      _aviso('Não consegui restaurar. Confira se o texto está completo.');
    } finally {
      if (mounted) setState(() => _restaurando = false);
    }
  }

  Widget _cartaoAcao({
    required IconData icone,
    required String titulo,
    required String texto,
    required String botao,
    required VoidCallback aoTocar,
    bool dourado = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: decoracaoCartao(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: (dourado ? Pal.dourado : Pal.esmeralda).withAlpha(30),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: (dourado ? Pal.dourado : Pal.esmeralda).withAlpha(
                      95,
                    ),
                  ),
                ),
                child: Icon(
                  icone,
                  color: dourado ? Pal.dourado : Pal.esmeralda,
                  size: 26,
                ),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    color: Pal.texto,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Text(
            texto,
            style: const TextStyle(
              color: Pal.textoSuave,
              fontSize: 13.5,
              height: 1.42,
            ),
          ),
          const SizedBox(height: 16),
          botaoPremium(
            titulo: botao,
            icone: Icons.copy_outlined,
            aoTocar: aoTocar,
            dourado: dourado,
            contorno: !dourado,
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _textoBackup.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Pal.fundoBase,
      appBar: AppBar(title: const Text('Exportar e backup')),
      body: Stack(
        children: [
          const Positioned.fill(child: FundoApp()),
          SafeArea(
            top: false,
            child: _carregando
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(19),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0F5C3E), Color(0xFF093D29)],
                          ),
                          borderRadius: BorderRadius.circular(23),
                          border: Border.all(
                            color: Pal.esmeralda.withAlpha(90),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.shield_outlined,
                              color: Pal.dourado,
                              size: 34,
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                'Você tem $_totalHistorico cálculos e '
                                '$_totalCatalogo produtos salvos neste aparelho.',
                                style: const TextStyle(
                                  color: Pal.texto,
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      rotuloSecao('EXPORTAR PARA PLANILHA'),
                      const SizedBox(height: 12),
                      _cartaoAcao(
                        icone: Icons.table_chart_outlined,
                        titulo: 'Histórico em CSV',
                        texto:
                            'Copia todos os cálculos em formato de planilha '
                            '(separador ; e números com vírgula).',
                        botao: 'Copiar histórico CSV',
                        aoTocar: _exportarHistorico,
                      ),
                      const SizedBox(height: 14),
                      _cartaoAcao(
                        icone: Icons.inventory_2_outlined,
                        titulo: 'Catálogo em CSV',
                        texto:
                            'Copia os produtos, custos, preços, lucros e '
                            'margens do catálogo.',
                        botao: 'Copiar catálogo CSV',
                        aoTocar: _exportarCatalogo,
                      ),
                      const SizedBox(height: 24),
                      rotuloSecao('BACKUP COMPLETO'),
                      const SizedBox(height: 12),
                      _cartaoAcao(
                        icone: Icons.backup_outlined,
                        titulo: 'Copiar backup completo',
                        texto:
                            'Copia histórico, catálogo, taxas e configurações '
                            'num texto só. Guarde no WhatsApp, e-mail ou '
                            'bloco de notas para trocar de celular sem perder nada.',
                        botao: 'Copiar backup',
                        aoTocar: _copiarBackup,
                        dourado: true,
                      ),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(19),
                        decoration: decoracaoCartao(
                          corBorda: Pal.vermelho.withAlpha(80),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(
                                  Icons.restore,
                                  color: Pal.vermelho,
                                  size: 25,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Restaurar backup',
                                    style: TextStyle(
                                      color: Pal.texto,
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Cole abaixo o texto do backup. Antes de '
                              'substituir, o app mostra quantos cálculos e '
                              'produtos ele tem e pede confirmação.',
                              style: TextStyle(
                                color: Pal.textoSuave,
                                fontSize: 13.5,
                                height: 1.42,
                              ),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _textoBackup,
                              minLines: 5,
                              maxLines: 9,
                              cursorColor: Pal.esmeralda,
                              style: const TextStyle(
                                color: Pal.texto,
                                fontSize: 13,
                              ),
                              decoration: decoracaoCampoPremium(
                                titulo: 'Texto do backup',
                                icone: Icons.content_paste_outlined,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: SizedBox(
                                    height: 54,
                                    child: OutlinedButton.icon(
                                      onPressed: _colarBackup,
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Pal.texto,
                                        side: const BorderSide(
                                          color: Pal.borda,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(
                                        Icons.content_paste,
                                        size: 20,
                                      ),
                                      label: const Text(
                                        'Colar',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  flex: 2,
                                  child: SizedBox(
                                    height: 54,
                                    child: FilledButton.icon(
                                      onPressed: _restaurando
                                          ? null
                                          : _restaurar,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: Pal.vermelho,
                                        foregroundColor: const Color(
                                          0xFF3D0A0A,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            15,
                                          ),
                                        ),
                                      ),
                                      icon: const Icon(Icons.restore, size: 20),
                                      label: Text(
                                        _restaurando
                                            ? 'Restaurando...'
                                            : 'Restaurar backup',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ],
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

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Cálculo excluído.')));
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
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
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
                texto: 'Faça um cálculo na aba Calculadora e ele aparece aqui automaticamente.',
              );
            }

            final termo = _busca.text.trim().toLowerCase();

            final filtrados = itens.where((item) {
              final daPlataforma =
                  _filtro == 'Todas' || item['plataforma'] == _filtro;

              final doTermo =
                  termo.isEmpty ||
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
                        color: lucroFiltrado >= 0 ? Pal.dourado : Pal.vermelho,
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
                        Icon(Icons.search_off, color: Pal.textoSuave, size: 40),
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
        children: [
          Expanded(
            child: Text(
              rotulo,
              style: const TextStyle(color: Pal.textoSuave, fontSize: 14.5),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                valor,
                maxLines: 1,
                style: TextStyle(
                  color: corValor ?? Pal.texto,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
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
                        corValor: lucroTotal >= 0 ? Pal.dourado : Pal.vermelho,
                      ),
                      _linha(
                        'Faturamento',
                        dinheiro(somaColuna(itens, 'venda')),
                      ),
                      _linha('Margem média', porcentagem(margemMediaDe(itens))),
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
                  style: const TextStyle(color: Pal.textoSuave, fontSize: 13.5),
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
              if (numeroDe(item, 'lucro') > numeroDe(maisLucrativo, 'lucro')) {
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
                    label: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Copiar resumo para o WhatsApp',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                botaoPremium(
                  titulo: 'Exportar CSV e fazer backup',
                  icone: Icons.backup_outlined,
                  aoTocar: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const DadosPage(),
                      ),
                    );
                  },
                  dourado: true,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
