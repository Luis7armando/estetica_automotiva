import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../database/database_helper.dart';

class CadastroClienteScreen extends StatefulWidget {
  const CadastroClienteScreen({super.key});

  @override
  State<CadastroClienteScreen> createState() => _CadastroClienteScreenState();
}

class _CadastroClienteScreenState extends State<CadastroClienteScreen> {
  static const Color _pretoSuperficie = Color(0xFF1A1A1E);
  static const Color _pretoCampo = Color(0xFF121215);

  static const List<String> _montadorasPadrao = [
    'Volkswagen',
    'Chevrolet',
    'Fiat',
    'Toyota',
    'Hyundai',
    'Jeep',
    'Renault',
    'Honda',
    'Nissan',
    'Caoa Chery',
    'Peugeot',
    'Citroën',
    'Ford',
    'BMW',
    'Mercedes-Benz',
    'Audi',
    'Mitsubishi',
    'RAM',
    'BYD',
    'GWM',
  ];

  Color get _corDestaque => Theme.of(context).colorScheme.primary;
  Color get _corSobreDestaque => Theme.of(context).colorScheme.onPrimary;

  final _formKey = GlobalKey<FormState>();
  final _buscaClienteController = TextEditingController();
  final _nomeController = TextEditingController();
  final _documentoController = TextEditingController();
  final _telefoneController = TextEditingController();
  final _cepController = TextEditingController();
  final _logradouroController = TextEditingController();
  final _numeroController = TextEditingController();
  final _complementoController = TextEditingController();
  final _bairroController = TextEditingController();
  final _cidadeController = TextEditingController();
  final _ufController = TextEditingController();
  final _montadoraController = TextEditingController();
  final _montadoraFocusNode = FocusNode();
  final _modeloController = TextEditingController();
  final _corVeiculoController = TextEditingController();
  final _anoController = TextEditingController();
  final _placaController = TextEditingController();

  String _tipoPessoa = 'PF';
  String _ultimoCepBuscado = '';
  String _ultimoCnpjBuscado = '';
  bool _buscandoCep = false;
  bool _buscandoCnpj = false;
  bool _salvando = false;
  bool _carregando = true;
  int? _clienteEmEdicaoId;
  List<ClienteCadastro> _clientes = [];

  @override
  void initState() {
    super.initState();
    _carregarClientes();
  }

  @override
  void dispose() {
    _buscaClienteController.dispose();
    _nomeController.dispose();
    _documentoController.dispose();
    _telefoneController.dispose();
    _cepController.dispose();
    _logradouroController.dispose();
    _numeroController.dispose();
    _complementoController.dispose();
    _bairroController.dispose();
    _cidadeController.dispose();
    _ufController.dispose();
    _montadoraController.dispose();
    _montadoraFocusNode.dispose();
    _modeloController.dispose();
    _corVeiculoController.dispose();
    _anoController.dispose();
    _placaController.dispose();
    super.dispose();
  }

  List<ClienteCadastro> get _clientesFiltradosOrdenados {
    final termo = _buscaClienteController.text.trim().toLowerCase();

    final filtrados = _clientes.where((c) {
      if (termo.isEmpty) return true;
      final nome = c.nomeOuRazao.toLowerCase();
      final placa = c.placa.toLowerCase();
      final veiculo = '${c.montadora} ${c.modelo} ${c.cor}'.toLowerCase();
      final doc = c.documento.toLowerCase();
      final tel = c.telefoneWhatsapp.toLowerCase();

      return nome.contains(termo) ||
          placa.contains(termo) ||
          veiculo.contains(termo) ||
          doc.contains(termo) ||
          tel.contains(termo);
    }).toList();

    filtrados.sort(
      (a, b) => a.nomeOuRazao.toLowerCase().compareTo(b.nomeOuRazao.toLowerCase()),
    );
    return filtrados;
  }

  Future<void> _buscarCnpj({bool forcar = false}) async {
    if (_tipoPessoa != 'PJ') return;

    final cnpjLimpo =
        _documentoController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cnpjLimpo.length != 14) return;
    if (!forcar && cnpjLimpo == _ultimoCnpjBuscado) return;

    setState(() {
      _buscandoCnpj = true;
      _ultimoCnpjBuscado = cnpjLimpo;
    });

    try {
      final uri = Uri.parse('https://brasilapi.com.br/api/cnpj/v1/$cnpjLimpo');
      final resposta = await http.get(uri).timeout(const Duration(seconds: 10));
      if (!mounted) return;

      if (resposta.statusCode == 200) {
        final dados = jsonDecode(resposta.body) as Map<String, dynamic>;

        final razaoSocial = ((dados['razao_social'] as String?) ?? '').trim();
        final nomeFantasia =
            ((dados['nome_fantasia'] as String?) ?? '').trim();
        final logradouro = ((dados['logradouro'] as String?) ?? '').trim();
        final numero = ((dados['numero'] as String?) ?? '').trim();
        final complemento = ((dados['complemento'] as String?) ?? '').trim();
        final bairro = ((dados['bairro'] as String?) ?? '').trim();
        final municipio = ((dados['municipio'] as String?) ?? '').trim();
        final uf = ((dados['uf'] as String?) ?? '').trim();
        final cep = ((dados['cep'] as String?) ?? '')
            .replaceAll(RegExp(r'[^0-9]'), '');
        final dddTelefone1 = ((dados['ddd_telefone_1'] as String?) ?? '')
            .replaceAll(RegExp(r'[^0-9]'), '');

        setState(() {
          if (razaoSocial.isNotEmpty) {
            _nomeController.text = razaoSocial;
          } else if (nomeFantasia.isNotEmpty) {
            _nomeController.text = nomeFantasia;
          }

          if (dddTelefone1.isNotEmpty) {
            _telefoneController.text = dddTelefone1;
          }

          if (cep.length == 8) {
            _cepController.text = cep;
            _ultimoCepBuscado = cep;
          }
          if (logradouro.isNotEmpty) {
            _logradouroController.text = logradouro;
          }
          if (numero.isNotEmpty) {
            _numeroController.text = numero;
          }
          if (complemento.isNotEmpty) {
            _complementoController.text = complemento;
          } else if (nomeFantasia.isNotEmpty &&
              _complementoController.text.trim().isEmpty) {
            _complementoController.text = nomeFantasia;
          }
          if (bairro.isNotEmpty) {
            _bairroController.text = bairro;
          }
          if (municipio.isNotEmpty) {
            _cidadeController.text = municipio;
          }
          if (uf.isNotEmpty) {
            _ufController.text = uf.toUpperCase();
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Dados do CNPJ carregados automaticamente!'),
          ),
        );
      } else if (resposta.statusCode == 404) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('CNPJ não encontrado.')),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Não foi possível consultar o CNPJ agora.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erro de conexão ao consultar o CNPJ.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _buscandoCnpj = false);
      }
    }
  }

  Future<void> _buscarCep({bool forcar = false}) async {
    final cepLimpo = _cepController.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (cepLimpo.length != 8) return;
    if (!forcar && cepLimpo == _ultimoCepBuscado) return;

    setState(() {
      _buscandoCep = true;
      _ultimoCepBuscado = cepLimpo;
    });

    try {
      String logradouro = '';
      String bairro = '';
      String localidade = '';
      String uf = '';

      // 1. Tenta ViaCEP
      try {
        final uriViaCep = Uri.parse('https://viacep.com.br/ws/$cepLimpo/json/');
        final respViaCep = await http
            .get(uriViaCep, headers: {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 8));

        if (respViaCep.statusCode == 200) {
          final decoded = jsonDecode(respViaCep.body);
          if (decoded is Map<String, dynamic>) {
            final erroViaCep = decoded['erro'];
            if (erroViaCep == true ||
                erroViaCep.toString().toLowerCase() == 'true') {
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('CEP não encontrado.')),
              );
              return;
            }

            logradouro = ((decoded['logradouro'] as String?) ?? '').trim();
            bairro = ((decoded['bairro'] as String?) ?? '').trim();
            localidade = ((decoded['localidade'] as String?) ?? '').trim();
            uf = ((decoded['uf'] as String?) ?? '').trim();

            if (!mounted) return;
            setState(() {
              if (logradouro.isNotEmpty) {
                _logradouroController.text = logradouro;
              }
              if (bairro.isNotEmpty) _bairroController.text = bairro;
              if (localidade.isNotEmpty) _cidadeController.text = localidade;
              if (uf.isNotEmpty) _ufController.text = uf.toUpperCase();
            });
            return;
          }
        }
      } catch (_) {
        // Segue para o fallback na BrasilAPI
      }

      // 2. Fallback: BrasilAPI
      try {
        final uriBrasilApi =
            Uri.parse('https://brasilapi.com.br/api/cep/v1/$cepLimpo');
        final respBrasilApi = await http
            .get(uriBrasilApi, headers: {'Accept': 'application/json'})
            .timeout(const Duration(seconds: 8));

        if (!mounted) return;

        if (respBrasilApi.statusCode == 200) {
          final decoded = jsonDecode(respBrasilApi.body);
          if (decoded is Map<String, dynamic>) {
            logradouro = ((decoded['street'] as String?) ?? '').trim();
            bairro = ((decoded['neighborhood'] as String?) ?? '').trim();
            localidade = ((decoded['city'] as String?) ?? '').trim();
            uf = ((decoded['state'] as String?) ?? '').trim();

            setState(() {
              if (logradouro.isNotEmpty) {
                _logradouroController.text = logradouro;
              }
              if (bairro.isNotEmpty) _bairroController.text = bairro;
              if (localidade.isNotEmpty) _cidadeController.text = localidade;
              if (uf.isNotEmpty) _ufController.text = uf.toUpperCase();
            });
            return;
          }
        } else if (respBrasilApi.statusCode == 404) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('CEP não encontrado.')),
          );
          return;
        }
      } catch (_) {
        // Cai na mensagem de falha de consulta abaixo
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível consultar o CEP no momento.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _buscandoCep = false);
      }
    }
  }

  Future<void> _carregarClientes() async {
    setState(() => _carregando = true);
    final lista = await DatabaseHelper.instance.listarClientes();
    if (!mounted) return;
    setState(() {
      _clientes = lista;
      _carregando = false;
    });
  }

  void _limparFormulario() {
    setState(() {
      _clienteEmEdicaoId = null;
      _tipoPessoa = 'PF';
      _ultimoCepBuscado = '';
      _ultimoCnpjBuscado = '';
      _nomeController.clear();
      _documentoController.clear();
      _telefoneController.clear();
      _cepController.clear();
      _logradouroController.clear();
      _numeroController.clear();
      _complementoController.clear();
      _bairroController.clear();
      _cidadeController.clear();
      _ufController.clear();
      _montadoraController.clear();
      _modeloController.clear();
      _corVeiculoController.clear();
      _anoController.clear();
      _placaController.clear();
    });
  }

  void _preencherParaEdicao(ClienteCadastro cliente) {
    setState(() {
      _clienteEmEdicaoId = cliente.id;
      _tipoPessoa = cliente.tipoPessoa;
      _ultimoCepBuscado = cliente.cep.replaceAll(RegExp(r'[^0-9]'), '');
      _ultimoCnpjBuscado =
          cliente.documento.replaceAll(RegExp(r'[^0-9]'), '');
      _nomeController.text = cliente.nomeOuRazao;
      _documentoController.text = cliente.documento;
      _telefoneController.text = cliente.telefoneWhatsapp;
      _cepController.text = cliente.cep;
      _logradouroController.text = cliente.logradouro;
      _numeroController.text = cliente.numero;
      _complementoController.text = cliente.complemento;
      _bairroController.text = cliente.bairro;
      _cidadeController.text = cliente.cidade;
      _ufController.text = cliente.uf;
      _montadoraController.text = cliente.montadora;
      _modeloController.text = cliente.modelo;
      _corVeiculoController.text = cliente.cor;
      _anoController.text = cliente.ano;
      _placaController.text = cliente.placa;
    });
  }

  Future<void> _salvarCliente() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _salvando = true);

    try {
      final cliente = ClienteCadastro(
        id: _clienteEmEdicaoId,
        tipoPessoa: _tipoPessoa,
        nomeOuRazao: _nomeController.text.trim(),
        documento: _documentoController.text.trim(),
        telefoneWhatsapp: _telefoneController.text.trim(),
        cep: _cepController.text.trim(),
        logradouro: _logradouroController.text.trim(),
        numero: _numeroController.text.trim(),
        complemento: _complementoController.text.trim(),
        bairro: _bairroController.text.trim(),
        cidade: _cidadeController.text.trim(),
        uf: _ufController.text.trim().toUpperCase(),
        montadora: _montadoraController.text.trim(),
        modelo: _modeloController.text.trim(),
        cor: _corVeiculoController.text.trim(),
        ano: _anoController.text.trim(),
        placa: _placaController.text.trim().toUpperCase(),
      );

      final foiEdicao = _clienteEmEdicaoId != null;
      if (foiEdicao) {
        await DatabaseHelper.instance.atualizarCliente(cliente);
      } else {
        await DatabaseHelper.instance.inserirCliente(cliente);
      }

      await _carregarClientes();
      if (!mounted) return;

      _limparFormulario();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            foiEdicao
                ? 'Cliente atualizado com sucesso!'
                : 'Cliente cadastrado com sucesso!',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível salvar o cliente.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _salvando = false);
      }
    }
  }

  Future<void> _excluirCliente(ClienteCadastro cliente) async {
    if (cliente.id == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _pretoSuperficie,
        title: const Text(
          'Excluir cliente',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Deseja realmente excluir "${cliente.nomeOuRazao}"?',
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

    await DatabaseHelper.instance.excluirCliente(cliente.id!);
    if (_clienteEmEdicaoId == cliente.id) {
      _limparFormulario();
    }
    await _carregarClientes();

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cliente excluído.')),
    );
  }

  InputDecoration _decoracaoCampo({
    required String label,
    required Color corDestaque,
    IconData? icone,
    Widget? suffixIcon,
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
      suffixIcon: suffixIcon,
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

  Widget _buildSecaoTitulo(String titulo, IconData icone, Color corDestaque) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        children: [
          Icon(icone, size: 18, color: corDestaque),
          const SizedBox(width: 8),
          Text(
            titulo,
            style: TextStyle(
              color: corDestaque,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCampoMontadora(Color corDestaque) {
    return RawAutocomplete<String>(
      textEditingController: _montadoraController,
      focusNode: _montadoraFocusNode,
      optionsBuilder: (TextEditingValue textEditingValue) {
        final query = textEditingValue.text.trim().toLowerCase();
        if (query.isEmpty) {
          return _montadorasPadrao;
        }
        return _montadorasPadrao.where(
          (m) => m.toLowerCase().contains(query),
        );
      },
      onSelected: (String selection) {
        _montadoraController.text = selection;
      },
      fieldViewBuilder: (
        BuildContext context,
        TextEditingController textEditingController,
        FocusNode focusNode,
        VoidCallback onFieldSubmitted,
      ) {
        return TextFormField(
          controller: textEditingController,
          focusNode: focusNode,
          textCapitalization: TextCapitalization.words,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: _decoracaoCampo(
            label: 'Montadora',
            corDestaque: corDestaque,
            icone: Icons.factory_outlined,
            suffixIcon: IconButton(
              tooltip: 'Listar montadoras',
              icon: Icon(Icons.arrow_drop_down, color: corDestaque),
              onPressed: () => focusNode.requestFocus(),
            ),
          ),
          onFieldSubmitted: (_) => onFieldSubmitted(),
        );
      },
      optionsViewBuilder: (
        BuildContext context,
        AutocompleteOnSelected<String> onSelected,
        Iterable<String> options,
      ) {
        final lista = options.toList();
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            color: _pretoSuperficie,
            elevation: 8,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: corDestaque.withValues(alpha: 0.5)),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 240, maxWidth: 320),
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: lista.length,
                itemBuilder: (BuildContext context, int index) {
                  final opcao = lista[index];
                  return ListTile(
                    dense: true,
                    title: Text(
                      opcao,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                    ),
                    onTap: () => onSelected(opcao),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBarraPesquisaCliente(Color corDestaque) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _pretoSuperficie,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: TextField(
        controller: _buscaClienteController,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Pesquisar cliente, placa, veículo ou telefone...',
          hintStyle: const TextStyle(color: Colors.white54, fontSize: 13),
          filled: true,
          fillColor: _pretoCampo,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          prefixIcon: Icon(Icons.search, color: corDestaque, size: 20),
          suffixIcon: _buscaClienteController.text.isNotEmpty
              ? IconButton(
                  tooltip: 'Limpar pesquisa',
                  icon: const Icon(
                    Icons.clear,
                    color: Colors.white70,
                    size: 20,
                  ),
                  onPressed: () {
                    _buscaClienteController.clear();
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
    );
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = _corDestaque;
    final corSobreDestaque = _corSobreDestaque;
    final estaEditando = _clienteEmEdicaoId != null;
    final isPj = _tipoPessoa == 'PJ';
    final clientesExibidos = _clientesFiltradosOrdenados;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cadastro de Cliente'),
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
                        estaEditando ? 'Editar Cliente' : 'Novo Cliente',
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
                            value: 'PF',
                            label: Text('Pessoa Física'),
                          ),
                          ButtonSegment<String>(
                            value: 'PJ',
                            label: Text('Pessoa Jurídica'),
                          ),
                        ],
                        selected: {_tipoPessoa},
                        onSelectionChanged: (s) {
                          final novoTipo = s.first;
                          setState(() {
                            _tipoPessoa = novoTipo;
                            if (novoTipo != 'PJ') {
                              _ultimoCnpjBuscado = '';
                            }
                          });
                          if (novoTipo == 'PJ') {
                            _buscarCnpj();
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      _buildSecaoTitulo(
                        'Dados do Cliente',
                        Icons.person_outline,
                        corDestaque,
                      ),
                      TextFormField(
                        controller: _documentoController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _decoracaoCampo(
                          label: isPj ? 'CNPJ (preenche automático)' : 'CPF',
                          corDestaque: corDestaque,
                          icone: Icons.assignment_ind_outlined,
                          suffixIcon: !isPj
                              ? null
                              : _buscandoCnpj
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      ),
                                    )
                                  : IconButton(
                                      tooltip: 'Buscar dados do CNPJ',
                                      icon: Icon(
                                        Icons.search,
                                        color: corDestaque,
                                      ),
                                      onPressed: () =>
                                          _buscarCnpj(forcar: true),
                                    ),
                        ),
                        onChanged: (valor) {
                          if (!isPj) return;
                          final digitos =
                              valor.replaceAll(RegExp(r'[^0-9]'), '');
                          if (digitos.length == 14) {
                            _buscarCnpj();
                          }
                        },
                        onEditingComplete: () {
                          if (isPj) _buscarCnpj();
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _nomeController,
                        textCapitalization: TextCapitalization.words,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _decoracaoCampo(
                          label: isPj ? 'Razão social' : 'Nome completo',
                          corDestaque: corDestaque,
                          icone: Icons.badge_outlined,
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                                ? 'Informe o nome ou razão social'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _telefoneController,
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _decoracaoCampo(
                          label: 'Telefone / WhatsApp',
                          corDestaque: corDestaque,
                          icone: Icons.phone_outlined,
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                                ? 'Informe o telefone'
                                : null,
                      ),
                      const SizedBox(height: 18),
                      _buildSecaoTitulo(
                        'Dados do Veículo',
                        Icons.directions_car_outlined,
                        corDestaque,
                      ),
                      _buildCampoMontadora(corDestaque),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _modeloController,
                        textCapitalization: TextCapitalization.words,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _decoracaoCampo(
                          label: 'Modelo do veículo',
                          corDestaque: corDestaque,
                          icone: Icons.directions_car_outlined,
                        ),
                        validator: (value) =>
                            (value == null || value.trim().isEmpty)
                                ? 'Informe o modelo'
                                : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 6,
                            child: TextFormField(
                              controller: _placaController,
                              textCapitalization: TextCapitalization.characters,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              decoration: _decoracaoCampo(
                                label: 'Placa',
                                corDestaque: corDestaque,
                                icone: Icons.pin_outlined,
                              ),
                              validator: (value) =>
                                  (value == null || value.trim().isEmpty)
                                      ? 'Informe a placa'
                                      : null,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 4,
                            child: TextFormField(
                              controller: _anoController,
                              keyboardType: TextInputType.number,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              decoration: _decoracaoCampo(
                                label: 'Ano',
                                corDestaque: corDestaque,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _corVeiculoController,
                        textCapitalization: TextCapitalization.words,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _decoracaoCampo(
                          label: 'Cor do veículo',
                          corDestaque: corDestaque,
                          icone: Icons.palette_outlined,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _buildSecaoTitulo(
                        'Endereço',
                        Icons.location_on_outlined,
                        corDestaque,
                      ),
                      TextFormField(
                        controller: _cepController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _decoracaoCampo(
                          label: 'CEP',
                          corDestaque: corDestaque,
                          icone: Icons.markunread_mailbox_outlined,
                          suffixIcon: _buscandoCep
                              ? const Padding(
                                  padding: EdgeInsets.all(12),
                                  child: SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                )
                              : IconButton(
                                  tooltip: 'Buscar CEP',
                                  icon: Icon(
                                    Icons.search,
                                    color: corDestaque,
                                  ),
                                  onPressed: () => _buscarCep(forcar: true),
                                ),
                        ),
                        onChanged: (valor) {
                          final digitos =
                              valor.replaceAll(RegExp(r'[^0-9]'), '');
                          if (digitos.length == 8) {
                            _buscarCep();
                          }
                        },
                        onEditingComplete: () => _buscarCep(),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _logradouroController,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _decoracaoCampo(
                          label: 'Logradouro / Rua / Avenida',
                          corDestaque: corDestaque,
                          icone: Icons.signpost_outlined,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 4,
                            child: TextFormField(
                              controller: _numeroController,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              decoration: _decoracaoCampo(
                                label: 'Número',
                                corDestaque: corDestaque,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 6,
                            child: TextFormField(
                              controller: _complementoController,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              decoration: _decoracaoCampo(
                                label: 'Complemento',
                                corDestaque: corDestaque,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _bairroController,
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: _decoracaoCampo(
                          label: 'Bairro / Loteamento',
                          corDestaque: corDestaque,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            flex: 7,
                            child: TextFormField(
                              controller: _cidadeController,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              decoration: _decoracaoCampo(
                                label: 'Cidade',
                                corDestaque: corDestaque,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _ufController,
                              textCapitalization: TextCapitalization.characters,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                              ),
                              decoration: _decoracaoCampo(
                                label: 'UF',
                                corDestaque: corDestaque,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 50,
                        child: FilledButton(
                          onPressed: _salvando ? null : _salvarCliente,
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
                                      : 'Salvar Cliente',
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
                    'Clientes Cadastrados (A–Z)',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    '${clientesExibidos.length} cliente(s)',
                    style: const TextStyle(
                      color: Colors.white60,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _buildBarraPesquisaCliente(corDestaque),
              const SizedBox(height: 12),
              if (_carregando)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (clientesExibidos.isEmpty)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _pretoSuperficie,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Text(
                    _clientes.isEmpty
                        ? 'Nenhum cliente cadastrado ainda.'
                        : 'Nenhum cliente encontrado para a pesquisa.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                )
              else
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: clientesExibidos.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final cliente = clientesExibidos[index];
                    final veiculoTxt = [
                      if (cliente.montadora.isNotEmpty) cliente.montadora,
                      if (cliente.modelo.isNotEmpty) cliente.modelo,
                      if (cliente.ano.isNotEmpty) cliente.ano,
                      if (cliente.cor.isNotEmpty) cliente.cor,
                      if (cliente.placa.isNotEmpty) 'Placa: ${cliente.placa}',
                    ].join(' • ');

                    return Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _pretoSuperficie,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: _clienteEmEdicaoId == cliente.id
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
                              color: corDestaque.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.person_outline,
                              color: corDestaque,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cliente.nomeOuRazao,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  cliente.telefoneWhatsapp,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 13,
                                  ),
                                ),
                                if (veiculoTxt.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    veiculoTxt,
                                    style: TextStyle(
                                      color: corDestaque,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                if (cliente.enderecoFormatado.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    cliente.enderecoFormatado,
                                    style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Editar',
                            onPressed: () => _preencherParaEdicao(cliente),
                            icon: const Icon(
                              Icons.edit_outlined,
                              color: Colors.white70,
                              size: 20,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Excluir',
                            onPressed: () => _excluirCliente(cliente),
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