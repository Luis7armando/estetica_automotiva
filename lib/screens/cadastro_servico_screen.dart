import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class CadastroServicoScreen extends StatefulWidget {
  const CadastroServicoScreen({super.key});

  @override
  State<CadastroServicoScreen> createState() => _CadastroServicoScreenState();
}

class _CadastroServicoScreenState extends State<CadastroServicoScreen> {
  static const Color _pretoSuperficie = Color(0xFF1A1A1E);
  static const Color _pretoCampo = Color(0xFF121215);
  static const Color _corServico = Color(0xFF4FC3F7);
  static const Color _corProduto = Color(0xFFFFB74D);

  static const List<String> _categoriasPadrao = [
    'Polimento',
    'Vitrificação',
    'Higienização',
    'Lavagem Detalhada',
    'Pintura',
    'Estética Interna',
    'Motor',
    'Insumos / Produtos',
  ];

  Color get _corDestaque => Theme.of(context).colorScheme.primary;
  Color get _corSobreDestaque => Theme.of(context).colorScheme.onPrimary;

  final _formKey = GlobalKey<FormState>();
  final _nomeController = TextEditingController();
  final _categoriaController = TextEditingController();
  final _valorController = TextEditingController();
  final _estoqueController = TextEditingController();
  final _buscaController = TextEditingController();

  String _tipoSelecionado = 'SERVICO';
  String _filtroTipoLista = 'TODOS'; // 'TODOS', 'SERVICO', 'PRODUTO'
  bool _salvando = false;
  bool _carregando = true;
  int? _itemEmEdicaoId;
  List<ServicoProduto> _itens = [];

  @override
  void initState() {
    super.initState();
    _carregarItens();
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _categoriaController.dispose();
    _valorController.dispose();
    _estoqueController.dispose();
    _buscaController.dispose();
    super.dispose();
  }

  List<String> get _categoriasDisponiveis {
    final categorias = <String>[..._categoriasPadrao];
    for (final item in _itens) {
      final cat = item.categoria.trim();
      if (cat.isNotEmpty &&
          !categorias.any((c) => c.toLowerCase() == cat.toLowerCase())) {
        categorias.add(cat);
      }
    }
    return categorias;
  }

  String? _categoriaDropdownValor(List<String> categorias) {
    final atual = _categoriaController.text.trim();
    if (atual.isEmpty) return null;
    for (final cat in categorias) {
      if (cat.toLowerCase() == atual.toLowerCase()) {
        return cat;
      }
    }
    return null;
  }

  List<ServicoProduto> get _itensFiltradosOrdenados {
    final termo = _buscaController.text.trim().toLowerCase();

    final filtrados = _itens.where((item) {
      if (_filtroTipoLista != 'TODOS' && item.tipo != _filtroTipoLista) {
        return false;
      }
      if (termo.isEmpty) return true;

      final nome = item.nome.toLowerCase();
      final categoria = item.categoria.toLowerCase();
      final tipoTexto = item.tipo == 'PRODUTO'
          ? 'produto produtos'
          : 'serviço servico servicos serviços';

      return nome.contains(termo) ||
          categoria.contains(termo) ||
          tipoTexto.contains(termo);
    }).toList();

    filtrados.sort(
      (a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()),
    );
    return filtrados;
  }

  Future<void> _carregarItens() async {
    setState(() => _carregando = true);
    final lista = await DatabaseHelper.instance.listarServicosProdutos();
    if (!mounted) return;
    setState(() {
      _itens = lista;
      _carregando = false;
    });
  }

  void _limparFormulario() {
    setState(() {
      _itemEmEdicaoId = null;
      _tipoSelecionado = 'SERVICO';
      _nomeController.clear();
      _categoriaController.clear();
      _valorController.clear();
      _estoqueController.clear();
    });
  }

  void _preencherParaEdicao(ServicoProduto item) {
    setState(() {
      _itemEmEdicaoId = item.id;
      _tipoSelecionado = item.tipo == 'PRODUTO' ? 'PRODUTO' : 'SERVICO';
      _nomeController.text = item.nome;
      _categoriaController.text = item.categoria;
      _valorController.text = item.valor.toStringAsFixed(2).replaceAll('.', ',');
      _estoqueController.text = item.quantidadeEstoque.toString();
    });
  }

  double _parseValor(String texto) {
    final limpo = texto
        .replaceAll('R\$', '')
        .replaceAll(' ', '')
        .replaceAll('.', '')
        .replaceAll(',', '.');
    return double.tryParse(limpo) ?? -1;
  }

  String _formatarMoeda(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  Future<void> _salvarItem() async {
    if (!_formKey.currentState!.validate()) return;

    final valor = _parseValor(_valorController.text);
    if (valor < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe um valor válido.')),
      );
      return;
    }

    final estoqueTexto = _estoqueController.text.trim();
    final estoque = estoqueTexto.isEmpty ? 0 : int.tryParse(estoqueTexto) ?? -1;
    if (estoque < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informe uma quantidade em estoque válida.')),
      );
      return;
    }

    setState(() => _salvando = true);

    try {
      final item = ServicoProduto(
        id: _itemEmEdicaoId,
        tipo: _tipoSelecionado,
        nome: _nomeController.text.trim(),
        categoria: _categoriaController.text.trim(),
        valor: valor,
        quantidadeEstoque: estoque,
      );

      final foiEdicao = _itemEmEdicaoId != null;
      if (foiEdicao) {
        await DatabaseHelper.instance.atualizarServicoProduto(item);
      } else {
        await DatabaseHelper.instance.inserirServicoProduto(item);
      }

      await _carregarItens();
      if (!mounted) return;

      _limparFormulario();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            foiEdicao
                ? 'Item atualizado com sucesso!'
                : 'Item cadastrado com sucesso!',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível salvar o item.')),
      );
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
  }

  Future<void> _excluirItem(ServicoProduto item) async {
    if (item.id == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _pretoSuperficie,
        title: const Text(
          'Excluir item',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Deseja realmente excluir "${item.nome}"?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    await DatabaseHelper.instance.excluirServicoProduto(item.id!);
    if (_itemEmEdicaoId == item.id) {
      _limparFormulario();
    }
    await _carregarItens();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Item excluído.')),
    );
  }

  InputDecoration _decoracaoCampo({
    required String label,
    required Color corDestaque,
    IconData? icone,
  }) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: _pretoCampo,
      isDense: false,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      labelStyle: const TextStyle(color: Colors.white70, fontSize: 13),
      prefixIcon:
          icone != null ? Icon(icone, color: corDestaque, size: 20) : null,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.white24),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: corDestaque, width: 1.8),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.8),
      ),
    );
  }

  Widget _buildBarraPesquisaEFiltros(Color corDestaque) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _pretoSuperficie,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: _buscaController,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Pesquisar serviço, produto ou categoria...',
              hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
              filled: true,
              fillColor: _pretoCampo,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              prefixIcon: Icon(Icons.search, color: corDestaque, size: 20),
              suffixIcon: _buscaController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Limpar pesquisa',
                      icon: const Icon(
                        Icons.clear,
                        color: Colors.white70,
                        size: 20,
                      ),
                      onPressed: () {
                        _buscaController.clear();
                        setState(() {});
                      },
                    )
                  : null,
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: Colors.white24),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: corDestaque, width: 1.8),
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Todos (A–Z)'),
                selected: _filtroTipoLista == 'TODOS',
                selectedColor: corDestaque,
                backgroundColor: _pretoCampo,
                labelStyle: TextStyle(
                  color: _filtroTipoLista == 'TODOS'
                      ? _corSobreDestaque
                      : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                onSelected: (_) => setState(() => _filtroTipoLista = 'TODOS'),
              ),
              ChoiceChip(
                label: const Text('Serviços'),
                selected: _filtroTipoLista == 'SERVICO',
                selectedColor: _corServico,
                backgroundColor: _pretoCampo,
                labelStyle: TextStyle(
                  color: _filtroTipoLista == 'SERVICO'
                      ? const Color(0xFF0E0E10)
                      : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                onSelected: (_) => setState(() => _filtroTipoLista = 'SERVICO'),
              ),
              ChoiceChip(
                label: const Text('Produtos'),
                selected: _filtroTipoLista == 'PRODUTO',
                selectedColor: _corProduto,
                backgroundColor: _pretoCampo,
                labelStyle: TextStyle(
                  color: _filtroTipoLista == 'PRODUTO'
                      ? const Color(0xFF0E0E10)
                      : Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
                onSelected: (_) => setState(() => _filtroTipoLista = 'PRODUTO'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = _corDestaque;
    final corSobreDestaque = _corSobreDestaque;
    final estaEditando = _itemEmEdicaoId != null;
    final isServicoTipo = _tipoSelecionado == 'SERVICO';
    final categorias = _categoriasDisponiveis;
    final categoriaSelecionada = _categoriaDropdownValor(categorias);
    final itensExibidos = _itensFiltradosOrdenados;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Serviços e Produtos'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: _pretoSuperficie,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white12),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        estaEditando ? 'Editar Item' : 'Novo Serviço ou Produto',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 14),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment<String>(
                            value: 'SERVICO',
                            label: Text('Serviço'),
                            icon: Icon(Icons.auto_fix_high_outlined),
                          ),
                          ButtonSegment<String>(
                            value: 'PRODUTO',
                            label: Text('Produto'),
                            icon: Icon(Icons.inventory_2_outlined),
                          ),
                        ],
                        selected: {_tipoSelecionado},
                        onSelectionChanged: (selecao) {
                          setState(() => _tipoSelecionado = selecao.first);
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _nomeController,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _decoracaoCampo(
                          label: isServicoTipo
                              ? 'Nome do serviço (ex.: Polimento Técnico)'
                              : 'Nome do produto (ex.: Vitrificador 50ml)',
                          corDestaque: corDestaque,
                          icone: Icons.label_outline,
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Informe o nome';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: categoriaSelecionada,
                        dropdownColor: _pretoSuperficie,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _decoracaoCampo(
                          label: 'Categorias rápidas (caixa seletora)',
                          corDestaque: corDestaque,
                          icone: Icons.list_alt_outlined,
                        ),
                        items: categorias
                            .map(
                              (cat) => DropdownMenuItem<String>(
                                value: cat,
                                child: Text(cat),
                              ),
                            )
                            .toList(),
                        onChanged: (valor) {
                          if (valor == null) return;
                          setState(() {
                            _categoriaController.text = valor;
                          });
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _categoriaController,
                        textCapitalization: TextCapitalization.sentences,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _decoracaoCampo(
                          label: 'Categoria selecionada ou personalizada',
                          corDestaque: corDestaque,
                          icone: Icons.category_outlined,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            flex: 6,
                            child: TextFormField(
                              controller: _valorController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                decimal: true,
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              decoration: _decoracaoCampo(
                                label: 'Valor (R\$)',
                                corDestaque: corDestaque,
                                icone: Icons.attach_money,
                              ),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Informe o valor';
                                }
                                if (_parseValor(value) < 0) {
                                  return 'Valor inválido';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 4,
                            child: TextFormField(
                              controller: _estoqueController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              decoration: _decoracaoCampo(
                                label: 'Estoque',
                                corDestaque: corDestaque,
                                icone: Icons.numbers_outlined,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 50,
                        child: FilledButton(
                          onPressed: _salvando ? null : _salvarItem,
                          child: _salvando
                              ? SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: corSobreDestaque,
                                  ),
                                )
                              : Text(
                                  estaEditando
                                      ? 'Salvar Alterações'
                                      : isServicoTipo
                                          ? 'Salvar Serviço'
                                          : 'Salvar Produto',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                        ),
                      ),
                      if (estaEditando) ...[
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _limparFormulario,
                          child: const Text('Cancelar Edição'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Serviços e Produtos Cadastrados',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${itensExibidos.length} item(ns)',
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildBarraPesquisaEFiltros(corDestaque),
              const SizedBox(height: 12),
              if (_carregando)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (itensExibidos.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _pretoSuperficie,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    _itens.isEmpty
                        ? 'Nenhum serviço ou produto cadastrado ainda.'
                        : 'Nenhum serviço ou produto encontrado para a pesquisa.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: itensExibidos.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = itensExibidos[index];
                    final isServico = item.tipo != 'PRODUTO';
                    final labelTipo = isServico ? 'SERVIÇO' : 'PRODUTO';
                    final corTipo = isServico ? _corServico : _corProduto;

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _pretoSuperficie,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _itemEmEdicaoId == item.id
                              ? corDestaque
                              : Colors.white12,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: corTipo.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              isServico
                                  ? Icons.auto_fix_high_outlined
                                  : Icons.inventory_2_outlined,
                              color: corTipo,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: corTipo.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: corTipo.withValues(alpha: 0.45),
                                        ),
                                      ),
                                      child: Text(
                                        labelTipo,
                                        style: TextStyle(
                                          color: corTipo,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      'Estoque: ${item.quantidadeEstoque}',
                                      style: const TextStyle(
                                        color: Colors.white54,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.nome,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _formatarMoeda(item.valor),
                                  style: TextStyle(
                                    color: corDestaque,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (item.categoria.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    'Categoria: ${item.categoria}',
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Editar',
                            onPressed: () => _preencherParaEdicao(item),
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Colors.white70,
                              size: 20,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Excluir',
                            onPressed: () => _excluirItem(item),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.redAccent,
                              size: 20,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}