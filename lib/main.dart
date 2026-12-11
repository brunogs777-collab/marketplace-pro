import 'package:flutter/material.dart';

import 'package:sqflite/sqflite.dart';

import 'package:path/path.dart' as p;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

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

class MarketplaceApp extends StatelessWidget {
  const MarketplaceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Marketplace PRO',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF137A55),
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7F6),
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
      body: IndexedStack(
        index: pagina,
        children: [
          const CalculatorPage(),
          HistoryPage(key: ValueKey(versaoHistorico)),
          SummaryPage(key: ValueKey(versaoResumo)),
        ],
      ),
      bottomNavigationBar: NavigationBar(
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

  String plataforma = 'Mercado Livre';

  double lucro = 0;

  double margem = 0;

  double comissao = 0;

  bool calculado = false;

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
    });

    // Salva cada cálculo automaticamente no banco local.
    await salvar();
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

  Widget campo(
    String titulo,
    TextEditingController controller, {
    String prefixo = 'R\$ ',
    String? sufixo,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextField(
        controller: controller,
        keyboardType: const TextInputType.numberWithOptions(
          decimal: true,
        ),
        decoration: InputDecoration(
          labelText: titulo,
          prefixText: prefixo.isEmpty ? null : prefixo,
          suffixText: sufixo,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.white,
        ),
        onChanged: (_) => setState(() => calculado = false),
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

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            'Marketplace PRO',
            style: TextStyle(
              fontSize: 27,
              fontWeight: FontWeight.bold,
              color: Color(0xFF137A55),
            ),
          ),
          const Text(
            'Controle seus custos e descubra seu lucro.',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 22),
          const Text(
            'CALCULADORA DE VENDAS',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: produto,
            decoration: const InputDecoration(
              labelText: 'Nome do produto',
              prefixIcon: Icon(Icons.inventory_2_outlined),
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
          ),
          const SizedBox(height: 13),
          DropdownButtonFormField<String>(
            value: plataforma,
            decoration: const InputDecoration(
              labelText: 'Marketplace',
              border: OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            items: const [
              DropdownMenuItem(
                value: 'Mercado Livre',
                child: Text('Mercado Livre'),
              ),
              DropdownMenuItem(
                value: 'Shopee',
                child: Text('Shopee'),
              ),
              DropdownMenuItem(
                value: 'TikTok Shop',
                child: Text('TikTok Shop'),
              ),
            ],
            onChanged: (value) {
              setState(() {
                plataforma = value!;

                calculado = false;
              });
            },
          ),
          const SizedBox(height: 13),
          campo('Custo de compra do produto', custo),
          campo('Preço de venda', venda),
          campo('Comissão da plataforma (%)', taxa, prefixo: '', sufixo: '%'),
          campo('Tarifa fixa', tarifa),
          campo('Frete pago por você', frete),
          campo('Embalagem', embalagem),
          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: calcular,
              icon: const Icon(Icons.calculate),
              label: const Text('CALCULAR MEU LUCRO'),
            ),
          ),
          if (calculado) ...[
            const SizedBox(height: 20),
            Card(
              color: lucro >= 0
                  ? const Color(0xFFE1F3E9)
                  : const Color(0xFFFFE5E5),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'RESULTADO DA VENDA',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      dinheiro(lucro),
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: lucro >= 0 ? Colors.green : Colors.red,
                      ),
                    ),
                    const Text('Lucro líquido estimado'),
                    const Divider(),
                    Text('Comissão: ${dinheiro(comissao)}'),
                    Text('Margem de lucro: ${margem.toStringAsFixed(2)}%'),
                    const SizedBox(height: 12),
                    const Row(
                      children: [
                        Icon(Icons.check_circle, color: Colors.green, size: 18),
                        SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Cálculo salvo automaticamente no histórico',
                            style: TextStyle(color: Colors.green, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          const Text(
            'Cálculos realizados localmente no aparelho.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 12),
          ),
        ],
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Histórico de vendas',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Atualizar histórico',
            onPressed: _atualizar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _atualizar,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _historico,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(child: Text('Erro ao carregar o histórico.')),
                ],
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final itens = snapshot.data!;

            if (itens.isEmpty) {
              return const Center(
                child: Text('Nenhuma simulação salva ainda.'),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: itens.length,
              itemBuilder: (context, index) {
                final item = itens[index];

                final valorLucro = (item['lucro'] as num).toDouble();

                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.shopping_bag),
                    ),
                    title: Text(item['produto'].toString()),
                    subtitle: Text(
                      '${item['plataforma']}\n'
                      'Margem: ${(item['margem'] as num).toStringAsFixed(2)}%',
                    ),
                    isThreeLine: true,
                    trailing: Text(
                      'R\$ ${valorLucro.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: valorLucro >= 0 ? Colors.green : Colors.red,
                      ),
                    ),
                  ),
                );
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

  Widget linha(String rotulo, String valor, {Color? corValor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(rotulo, style: const TextStyle(color: Colors.black54)),
          Text(
            valor,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: corValor,
            ),
          ),
        ],
      ),
    );
  }

  Widget cartaoPlataforma(
    String plataforma,
    List<Map<String, dynamic>> itens,
  ) {
    final lucroTotal = soma(itens, 'lucro');

    return Card(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const CircleAvatar(
                  backgroundColor: Color(0xFFE1F3E9),
                  child: Icon(
                    Icons.storefront,
                    color: Color(0xFF137A55),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  plataforma,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            linha('Vendas', '${itens.length}'),
            linha(
              'Lucro total',
              dinheiro(lucroTotal),
              corValor: lucroTotal >= 0 ? Colors.green : Colors.red,
            ),
            linha('Faturamento', dinheiro(soma(itens, 'venda'))),
            linha('Margem média', porcentagem(margemMedia(itens))),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Resumo de vendas',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            tooltip: 'Atualizar resumo',
            onPressed: _atualizar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _atualizar,
        child: FutureBuilder<List<Map<String, dynamic>>>(
          future: _historico,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return ListView(
                children: const [
                  SizedBox(height: 180),
                  Center(child: Text('Erro ao carregar o resumo.')),
                ],
              );
            }

            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final itens = snapshot.data!;

            if (itens.isEmpty) {
              return ListView(
                padding: const EdgeInsets.all(24),
                children: const [
                  SizedBox(height: 120),
                  Icon(
                    Icons.bar_chart,
                    size: 64,
                    color: Color(0xFF137A55),
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Nenhum cálculo salvo ainda.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Faça um cálculo na aba Calculadora e o resumo '
                    'das suas vendas aparece aqui.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54),
                  ),
                ],
              );
            }

            final lucroTotal = soma(itens, 'lucro');

            final faturamentoTotal = soma(itens, 'venda');

            var maisLucrativo = itens.first;

            for (final item in itens) {
              final lucroItem = (item['lucro'] as num?)?.toDouble() ?? 0;

              final lucroAtual =
                  (maisLucrativo['lucro'] as num?)?.toDouble() ?? 0;

              if (lucroItem > lucroAtual) {
                maisLucrativo = item;
              }
            }

            final lucroMaisLucrativo =
                (maisLucrativo['lucro'] as num?)?.toDouble() ?? 0;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  color: lucroTotal >= 0
                      ? const Color(0xFFE1F3E9)
                      : const Color(0xFFFFE5E5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'LUCRO TOTAL',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          dinheiro(lucroTotal),
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                            color: lucroTotal >= 0
                                ? const Color(0xFF137A55)
                                : Colors.red,
                          ),
                        ),
                        const Divider(),
                        linha('Vendas', '${itens.length}'),
                        linha('Faturamento total', dinheiro(faturamentoTotal)),
                        linha(
                          'Margem média',
                          porcentagem(margemMedia(itens)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'LUCRO POR PLATAFORMA',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                for (final plataforma in plataformas) ...[
                  cartaoPlataforma(
                    plataforma,
                    itens
                        .where((item) => item['plataforma'] == plataforma)
                        .toList(),
                  ),
                  const SizedBox(height: 12),
                ],
                const SizedBox(height: 8),
                const Text(
                  'PRODUTO MAIS LUCRATIVO',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Card(
                  color: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE1F3E9),
                      child: Icon(
                        Icons.emoji_events,
                        color: Color(0xFF137A55),
                      ),
                    ),
                    title: Text(
                      maisLucrativo['produto'].toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text('${maisLucrativo['plataforma']}'),
                    trailing: Text(
                      dinheiro(lucroMaisLucrativo),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: lucroMaisLucrativo >= 0
                            ? Colors.green
                            : Colors.red,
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
