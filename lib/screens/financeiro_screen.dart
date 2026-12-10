import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../database/database_helper.dart';

class FinanceiroScreen extends StatefulWidget {
  const FinanceiroScreen({super.key});

  @override
  State<FinanceiroScreen> createState() => _FinanceiroScreenState();
}

class _FinanceiroScreenState extends State<FinanceiroScreen> {
  static const Color _pretoSuperficie = Color(0xFF1A1A1E);
  static const Color _pretoCampo = Color(0xFF121215);

  Color get _corDestaque => Theme.of(context).colorScheme.primary;

  static const List<String> _filtrosEtapa = [
    'Todas',
    'Orçamento',
    'Aprovado',
    'Em andamento',
    'Concluído',
  ];

  static const List<String> _categoriasDespesa = [
    'Produtos/Insumos',
    'Estrutura/Contas',
    'Equipamentos',
    'Outros',
  ];

  static const List<String> _formasPagamento = [
    'Dinheiro',
    'Cartão',
    'PIX',
    'Boleto',
    'A prazo',
  ];

  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();

  final _descricaoController = TextEditingController();
  final _valorController = TextEditingController();
  final _dataController = TextEditingController();

  String _categoriaSelecionada = 'Produtos/Insumos';
  String _formaPagamentoSelecionada = 'PIX';
  String _filtroEtapaOs = 'Todas';
  int? _despesaEdicaoId;

  bool _carregando = true;
  bool _salvando = false;
  List<OrdemServico> _ordens = [];
  List<DespesaFinanceira> _despesas = [];
  List<ReceitaFinanceira> _receitasManuais = [];

  @override
  void initState() {
    super.initState();
    _dataController.text = _dataHojeFormatada();
    _carregarDados();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _descricaoController.dispose();
    _valorController.dispose();
    _dataController.dispose();
    super.dispose();
  }

  String _dataHojeFormatada() {
    final agora = DateTime.now();
    final dia = agora.day.toString().padLeft(2, '0');
    final mes = agora.month.toString().padLeft(2, '0');
    final ano = agora.year.toString();
    return '$dia/$mes/$ano';
  }

  double _parseValor(String raw) {
    final limpo = raw
        .replaceAll('R\$', '')
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '.');
    return double.tryParse(limpo) ?? 0.0;
  }

  String _formatarMoeda(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  Future<void> _carregarDados() async {
    setState(() => _carregando = true);
    final ordens = await DatabaseHelper.instance.listarOrdensServico();
    final despesas = await DatabaseHelper.instance.listarDespesas();
    final receitasManuais =
        await DatabaseHelper.instance.listarReceitasManuais();

    if (!mounted) return;
    setState(() {
      _ordens = ordens;
      _despesas = despesas;
      _receitasManuais = receitasManuais;
      _carregando = false;
    });
  }

  List<OrdemServico> get _ordensRecebidasFiltradas {
    final recebidas = _ordens.where((o) => o.recebidoNoFinanceiro);
    if (_filtroEtapaOs == 'Todas') return recebidas.toList();
    return recebidas.where((o) => o.etapa == _filtroEtapaOs).toList();
  }

  double get _totalReceitasOs {
    double soma = 0.0;
    for (final os in _ordensRecebidasFiltradas) {
      soma += os.valorTotal;
    }
    return soma;
  }

  double get _totalReceitasManuaisRealizadas {
    return _receitasManuais
        .where((r) => r.recebido)
        .fold<double>(0.0, (acc, r) => acc + r.valor);
  }

  double get _totalReceitas => _totalReceitasOs + _totalReceitasManuaisRealizadas;

  // Total gasto até agora (soma de todas as despesas)
  double get _totalGastoAteAgora {
    double soma = 0.0;
    for (final d in _despesas) {
      soma += d.valor;
    }
    return soma;
  }

  double get _saldoLiquido => _totalReceitas - _totalGastoAteAgora;

  Map<String, double> get _receitasPorPagamento {
    final mapa = <String, double>{
      for (final f in _formasPagamento) f: 0.0,
    };
    for (final os in _ordensRecebidasFiltradas) {
      final chave =
          mapa.containsKey(os.formaPagamento) ? os.formaPagamento : 'PIX';
      mapa[chave] = (mapa[chave] ?? 0.0) + os.valorTotal;
    }
    for (final r in _receitasManuais.where((r) => r.recebido)) {
      final chave =
          mapa.containsKey(r.formaPagamento) ? r.formaPagamento : 'PIX';
      mapa[chave] = (mapa[chave] ?? 0.0) + r.valor;
    }
    return mapa;
  }

  void _limparFormulario() {
    setState(() {
      _despesaEdicaoId = null;
      _descricaoController.clear();
      _valorController.clear();
      _dataController.text = _dataHojeFormatada();
      _categoriaSelecionada = 'Produtos/Insumos';
      _formaPagamentoSelecionada = 'PIX';
    });
  }

  void _prepararEdicao(DespesaFinanceira despesa) {
    setState(() {
      _despesaEdicaoId = despesa.id;
      _descricaoController.text = despesa.descricao;
      _valorController.text =
          despesa.valor.toStringAsFixed(2).replaceAll('.', ',');
      _dataController.text = despesa.data;
      _categoriaSelecionada = _categoriasDespesa.contains(despesa.categoria)
          ? despesa.categoria
          : 'Outros';
      _formaPagamentoSelecionada =
          _formasPagamento.contains(despesa.formaPagamento)
              ? despesa.formaPagamento
              : 'PIX';
    });
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _salvarDespesa() async {
    if (!_formKey.currentState!.validate()) return;
    final valor = _parseValor(_valorController.text);
    if (valor <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um valor maior que zero.')),
      );
      return;
    }

    setState(() => _salvando = true);
    try {
      final item = DespesaFinanceira(
        id: _despesaEdicaoId,
        descricao: _descricaoController.text.trim(),
        categoria: _categoriaSelecionada,
        valor: valor,
        formaPagamento: _formaPagamentoSelecionada,
        data: _dataController.text.trim().isEmpty
            ? _dataHojeFormatada()
            : _dataController.text.trim(),
      );

      if (_despesaEdicaoId != null) {
        await DatabaseHelper.instance.atualizarDespesa(item);
      } else {
        await DatabaseHelper.instance.inserirDespesa(item);
      }

      await _carregarDados();
      if (!mounted) return;
      _limparFormulario();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Movimentação de despesa salva!')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao salvar a despesa.')),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _excluirDespesa(DespesaFinanceira despesa) async {
    if (despesa.id == null) return;
    await DatabaseHelper.instance.excluirDespesa(despesa.id!);
    if (_despesaEdicaoId == despesa.id) {
      _limparFormulario();
    }
    await _carregarDados();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Despesa removida.')),
    );
  }

  Future<void> _abrirModalReceitaManual() async {
    final formReceitaKey = GlobalKey<FormState>();
    final descCtrl = TextEditingController();
    final valorCtrl = TextEditingController();
    final dataCtrl = TextEditingController(text: _dataHojeFormatada());
    String formaPgto = 'PIX';
    bool recebidoAgora = true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _pretoSuperficie,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                20,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: Form(
                key: formReceitaKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Lançar Receita Manual',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: descCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: _pretoCampo,
                        labelText: 'Descrição da receita',
                        prefixIcon: Icon(Icons.add_card_outlined),
                      ),
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Informe a descrição'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: valorCtrl,
                            keyboardType:
                                const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: _pretoCampo,
                              labelText: 'Valor (R\$)',
                              prefixIcon: Icon(Icons.attach_money),
                            ),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Informe o valor'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: dataCtrl,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                              filled: true,
                              fillColor: _pretoCampo,
                              labelText: 'Data',
                              prefixIcon: Icon(Icons.calendar_today_outlined),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: formaPgto,
                      dropdownColor: _pretoSuperficie,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        filled: true,
                        fillColor: _pretoCampo,
                        labelText: 'Forma de pagamento',
                        prefixIcon: Icon(Icons.payments_outlined),
                      ),
                      items: _formasPagamento
                          .map(
                            (f) => DropdownMenuItem<String>(
                              value: f,
                              child: Text(f),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setModalState(() => formaPgto = v);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: _corDestaque,
                      title: const Text(
                        'Recebido agora (marcar como entrada realizada)',
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                      value: recebidoAgora,
                      onChanged: (v) => setModalState(() => recebidoAgora = v),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: () async {
                          if (!formReceitaKey.currentState!.validate()) return;
                          final valor = _parseValor(valorCtrl.text);
                          if (valor <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content:
                                    Text('Informe um valor maior que zero.'),
                              ),
                            );
                            return;
                          }

                          await DatabaseHelper.instance.inserirReceitaManual(
                            ReceitaFinanceira(
                              descricao: descCtrl.text.trim(),
                              valor: valor,
                              formaPagamento: formaPgto,
                              data: dataCtrl.text.trim().isEmpty
                                  ? _dataHojeFormatada()
                                  : dataCtrl.text.trim(),
                              recebido: recebidoAgora,
                            ),
                          );

                          if (ctx.mounted) Navigator.pop(ctx);
                          await _carregarDados();
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Receita manual lançada!'),
                            ),
                          );
                        },
                        icon: const Icon(Icons.check),
                        label: const Text('Salvar Receita Manual'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    descCtrl.dispose();
    valorCtrl.dispose();
    dataCtrl.dispose();
  }

  Future<void> _excluirReceitaManual(ReceitaFinanceira receita) async {
    if (receita.id == null) return;
    await DatabaseHelper.instance.excluirReceitaManual(receita.id!);
    await _carregarDados();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Receita manual removida.')),
    );
  }

  Future<void> _compartilharResumoCaixa() async {
    final porForma = _receitasPorPagamento;
    final linhasPagamento = porForma.entries
        .where((e) => e.value > 0)
        .map((e) => '• ${e.key}: ${_formatarMoeda(e.value)}')
        .join('\n');

    final texto = '📊 *Resumo Financeiro — parqzlab*\n'
        'OS Recebidas (etapa $_filtroEtapaOs): ${_ordensRecebidasFiltradas.length} ordem(ns)\n'
        'Receitas Manuais Realizadas: ${_receitasManuais.where((r) => r.recebido).length} lançamento(s)\n\n'
        '🟢 Receitas Recebidas: *${_formatarMoeda(_totalReceitas)}*\n'
        '🔴 Total Gasto Até Agora: *${_formatarMoeda(_totalGastoAteAgora)}*\n'
        '💰 Saldo Líquido: *${_formatarMoeda(_saldoLiquido)}*\n'
        '${linhasPagamento.isNotEmpty ? '\n*Receitas por forma de pagamento:*\n$linhasPagamento' : ''}';

    await Share.share(texto);
  }

  Widget _buildResumoCards() {
    final corDestaque = _corDestaque;
    final saldoCor =
        _saldoLiquido >= 0 ? const Color(0xFF4CAF50) : const Color(0xFFFF5252);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _pretoSuperficie,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Receitas Recebidas',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatarMoeda(_totalReceitas),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _pretoSuperficie,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total gasto até agora',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _formatarMoeda(_totalGastoAteAgora),
                      style: const TextStyle(
                        color: Color(0xFFFF5252),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _pretoSuperficie,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: corDestaque.withValues(alpha: 0.55)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Saldo Líquido',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                _formatarMoeda(_saldoLiquido),
                style: TextStyle(
                  color: saldoCor,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDetalheFormasPagamento() {
    final corDestaque = _corDestaque;
    final mapa = _receitasPorPagamento;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _pretoSuperficie,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Receitas Recebidas por Forma de Pagamento',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 10),
          ...mapa.entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    entry.key,
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  Text(
                    _formatarMoeda(entry.value),
                    style: TextStyle(
                      color: corDestaque,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildListaReceitasManuais() {
    if (_receitasManuais.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _pretoSuperficie,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12),
        ),
        child: const Text(
          'Nenhuma receita manual lançada até o momento.',
          style: TextStyle(color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      children: _receitasManuais.map((r) {
        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _pretoSuperficie,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      r.descricao,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${r.recebido ? 'Recebido' : 'Previsto'} • ${r.formaPagamento} • ${r.data}',
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '+ ${_formatarMoeda(r.valor)}',
                style: const TextStyle(
                  color: Color(0xFF4CAF50),
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                ),
              ),
              IconButton(
                tooltip: 'Excluir receita manual',
                icon: const Icon(
                  Icons.delete_outline,
                  color: Color(0xFFFF5252),
                  size: 20,
                ),
                onPressed: () => _excluirReceitaManual(r),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildListaDespesas() {
    if (_despesas.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _pretoSuperficie,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white12),
        ),
        child: const Text(
          'Nenhuma despesa lançada até o momento.',
          style: TextStyle(color: Colors.white70),
          textAlign: TextAlign.center,
        ),
      );
    }

    return Column(
      children: [
        ..._despesas.map((d) {
          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _pretoSuperficie,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.descricao,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${d.categoria} • ${d.formaPagamento} • ${d.data}',
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  '- ${_formatarMoeda(d.valor)}',
                  style: const TextStyle(
                    color: Color(0xFFFF5252),
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                PopupMenuButton<String>(
                  color: _pretoSuperficie,
                  icon: const Icon(Icons.more_vert, color: Colors.white70),
                  onSelected: (acao) {
                    if (acao == 'editar') {
                      _prepararEdicao(d);
                    } else if (acao == 'excluir') {
                      _excluirDespesa(d);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'editar',
                      child: Text(
                        'Editar',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                    PopupMenuItem(
                      value: 'excluir',
                      child: Text(
                        'Excluir',
                        style: TextStyle(color: Color(0xFFFF5252)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _pretoSuperficie,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFFF5252).withValues(alpha: 0.45)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total gasto até agora:',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
              Text(
                _formatarMoeda(_totalGastoAteAgora),
                style: const TextStyle(
                  color: Color(0xFFFF5252),
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = _corDestaque;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Financeiro'),
        actions: [
          IconButton(
            tooltip: 'Lançar receita manual',
            icon: const Icon(Icons.add_card_outlined),
            onPressed: _abrirModalReceitaManual,
          ),
          IconButton(
            tooltip: 'Compartilhar resumo do caixa',
            icon: const Icon(Icons.share_outlined),
            onPressed: _compartilharResumoCaixa,
          ),
        ],
      ),
      body: SafeArea(
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                color: corDestaque,
                onRefresh: _carregarDados,
                child: SingleChildScrollView(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Apenas OS recebidas entram no caixa. Filtrar etapa:',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _filtrosEtapa.map((f) {
                          final ativo = _filtroEtapaOs == f;
                          return ChoiceChip(
                            label: Text(f),
                            selected: ativo,
                            selectedColor: corDestaque,
                            backgroundColor: _pretoSuperficie,
                            labelStyle: TextStyle(
                              color: ativo
                                  ? const Color(0xFF0E0E10)
                                  : Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                            onSelected: (_) =>
                                setState(() => _filtroEtapaOs = f),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      _buildResumoCards(),
                      const SizedBox(height: 12),
                      SizedBox(
                        height: 46,
                        child: OutlinedButton.icon(
                          onPressed: _abrirModalReceitaManual,
                          icon: const Icon(Icons.add_card_outlined),
                          label: const Text('Lançar Receita Manual'),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildDetalheFormasPagamento(),
                      const SizedBox(height: 24),
                      const Divider(color: Colors.white12),
                      const SizedBox(height: 16),
                      Text(
                        _despesaEdicaoId != null
                            ? 'Editar Despesa'
                            : 'Lançar Despesa (Saída)',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _descricaoController,
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(
                                labelText:
                                    'Descrição da despesa (ex.: Cera, Polidor)',
                                prefixIcon: Icon(Icons.receipt_long_outlined),
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Informe a descrição'
                                  : null,
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    controller: _valorController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                    style: const TextStyle(color: Colors.white),
                                    decoration: const InputDecoration(
                                      labelText: 'Valor (R\$)',
                                      prefixIcon: Icon(Icons.attach_money),
                                    ),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Informe o valor'
                                            : null,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextFormField(
                                    controller: _dataController,
                                    style: const TextStyle(color: Colors.white),
                                    decoration: const InputDecoration(
                                      labelText: 'Data',
                                      prefixIcon:
                                          Icon(Icons.calendar_today_outlined),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _categoriaSelecionada,
                              dropdownColor: _pretoSuperficie,
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(
                                labelText: 'Categoria',
                                prefixIcon: Icon(Icons.category_outlined),
                              ),
                              items: _categoriasDespesa
                                  .map(
                                    (c) => DropdownMenuItem<String>(
                                      value: c,
                                      child: Text(c),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _categoriaSelecionada = v);
                                }
                              },
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonFormField<String>(
                              initialValue: _formaPagamentoSelecionada,
                              dropdownColor: _pretoSuperficie,
                              style: const TextStyle(color: Colors.white),
                              decoration: const InputDecoration(
                                labelText: 'Forma de pagamento',
                                prefixIcon: Icon(Icons.payments_outlined),
                              ),
                              items: _formasPagamento
                                  .map(
                                    (f) => DropdownMenuItem<String>(
                                      value: f,
                                      child: Text(f),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _formaPagamentoSelecionada = v);
                                }
                              },
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 48,
                              child: FilledButton.icon(
                                onPressed: _salvando ? null : _salvarDespesa,
                                icon: const Icon(Icons.save_outlined),
                                label: Text(
                                  _despesaEdicaoId != null
                                      ? 'Atualizar Despesa'
                                      : 'Salvar Despesa',
                                ),
                              ),
                            ),
                            if (_despesaEdicaoId != null)
                              TextButton(
                                onPressed: _limparFormulario,
                                child: const Text('Cancelar edição'),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Receitas Manuais Lançadas',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildListaReceitasManuais(),
                      const SizedBox(height: 24),
                      const Text(
                        'Despesas Lançadas',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _buildListaDespesas(),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}