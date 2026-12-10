import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class DadosEstetica {
  static const int corPadraoValor = 0xFFFF7A00;

  static final ValueNotifier<Color> corDestaqueNotifier =
      ValueNotifier<Color>(const Color(corPadraoValor));

  static const List<MapEntry<String, Color>> opcoesCores = [
    MapEntry('Laranja Tangerina', Color(0xFFFF7A00)),
    MapEntry('Vermelho Esportivo', Color(0xFFE53935)),
    MapEntry('Azul Elétrico', Color(0xFF1E88E5)),
    MapEntry('Ciano Neon', Color(0xFF00ACC1)),
    MapEntry('Verde Esmeralda', Color(0xFF00C853)),
    MapEntry('Roxo Metálico', Color(0xFF8E24AA)),
    MapEntry('Dourado', Color(0xFFFFB300)),
    MapEntry('Rosa Vibrante', Color(0xFFD81B60)),
  ];

  final String nomeEstetica;
  final String documento; // CPF ou CNPJ
  final String telefone;
  final String endereco;
  final String logoPath;
  final int corDestaqueValor;

  const DadosEstetica({
    required this.nomeEstetica,
    required this.documento,
    required this.telefone,
    required this.endereco,
    required this.logoPath,
    this.corDestaqueValor = corPadraoValor,
  });

  Color get corDestaque => Color(corDestaqueValor);

  factory DadosEstetica.padrao() {
    return const DadosEstetica(
      nomeEstetica: 'Estética Automotiva',
      documento: '',
      telefone: '',
      endereco: '',
      logoPath: '',
      corDestaqueValor: corPadraoValor,
    );
  }

  Map<String, dynamic> toMap() => {
        'nomeEstetica': nomeEstetica,
        'documento': documento,
        'telefone': telefone,
        'endereco': endereco,
        'logoPath': logoPath,
        'corDestaqueValor': corDestaqueValor,
      };

  factory DadosEstetica.fromMap(Map<String, dynamic> map) {
    final corRaw = map['corDestaqueValor'];
    final corInt = corRaw is int
        ? corRaw
        : int.tryParse(corRaw?.toString() ?? '') ?? corPadraoValor;

    return DadosEstetica(
      nomeEstetica: (map['nomeEstetica'] as String?) ?? 'Estética Automotiva',
      documento: (map['documento'] as String?) ?? '',
      telefone: (map['telefone'] as String?) ?? '',
      endereco: (map['endereco'] as String?) ?? '',
      logoPath: (map['logoPath'] as String?) ?? '',
      corDestaqueValor: corInt,
    );
  }

  static Future<File> _arquivoConfig() async {
    final dir = await getApplicationDocumentsDirectory();
    return File('${dir.path}/dados_estetica.json');
  }

  static Future<DadosEstetica> carregar() async {
    try {
      final file = await _arquivoConfig();
      if (!await file.exists()) {
        final padrao = DadosEstetica.padrao();
        corDestaqueNotifier.value = padrao.corDestaque;
        return padrao;
      }
      final raw = await file.readAsString();
      if (raw.trim().isEmpty) {
        final padrao = DadosEstetica.padrao();
        corDestaqueNotifier.value = padrao.corDestaque;
        return padrao;
      }
      final dados =
          DadosEstetica.fromMap(jsonDecode(raw) as Map<String, dynamic>);
      corDestaqueNotifier.value = dados.corDestaque;
      return dados;
    } catch (_) {
      final padrao = DadosEstetica.padrao();
      corDestaqueNotifier.value = padrao.corDestaque;
      return padrao;
    }
  }

  Future<void> salvar() async {
    final file = await _arquivoConfig();
    await file.writeAsString(jsonEncode(toMap()));
    corDestaqueNotifier.value = corDestaque;
  }
}

class ConfiguracoesEsteticaScreen extends StatefulWidget {
  const ConfiguracoesEsteticaScreen({super.key});

  @override
  State<ConfiguracoesEsteticaScreen> createState() =>
      _ConfiguracoesEsteticaScreenState();
}

class _ConfiguracoesEsteticaScreenState
    extends State<ConfiguracoesEsteticaScreen> {
  static const Color _pretoSuperficie = Color(0xFF1A1A1E);

  Color get _corDestaque => Theme.of(context).colorScheme.primary;

  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final _nomeController = TextEditingController();
  final _documentoController = TextEditingController();
  final _telefoneController = TextEditingController();
  final _enderecoController = TextEditingController();

  String _logoPath = '';
  Color _corSelecionada = const Color(DadosEstetica.corPadraoValor);
  Color _corInicialCarregada = const Color(DadosEstetica.corPadraoValor);
  bool _salvouComSucesso = false;
  bool _carregando = true;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  @override
  void dispose() {
    if (!_salvouComSucesso) {
      DadosEstetica.corDestaqueNotifier.value = _corInicialCarregada;
    }
    _nomeController.dispose();
    _documentoController.dispose();
    _telefoneController.dispose();
    _enderecoController.dispose();
    super.dispose();
  }

  void _atualizarCorEmTempoReal(Color novaCor) {
    setState(() => _corSelecionada = novaCor);
    DadosEstetica.corDestaqueNotifier.value = novaCor;
  }

  Future<void> _carregarDados() async {
    final dados = await DadosEstetica.carregar();
    if (!mounted) return;
    setState(() {
      _nomeController.text = dados.nomeEstetica;
      _documentoController.text = dados.documento;
      _telefoneController.text = dados.telefone;
      _enderecoController.text = dados.endereco;
      _logoPath = dados.logoPath;
      _corSelecionada = dados.corDestaque;
      _corInicialCarregada = dados.corDestaque;
      _carregando = false;
    });
    DadosEstetica.corDestaqueNotifier.value = dados.corDestaque;
  }

  Future<void> _escolherLogo() async {
    try {
      final imagem = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
      );
      if (imagem == null || !mounted) return;
      setState(() => _logoPath = imagem.path);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível selecionar a logo.')),
      );
    }
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _salvando = true);

    try {
      final dados = DadosEstetica(
        nomeEstetica: _nomeController.text.trim(),
        documento: _documentoController.text.trim(),
        telefone: _telefoneController.text.trim(),
        endereco: _enderecoController.text.trim(),
        logoPath: _logoPath,
        corDestaqueValor: _corSelecionada.toARGB32(),
      );
      await dados.salvar();
      _salvouComSucesso = true;
      _corInicialCarregada = dados.corDestaque;

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Configurações da estética salvas!')),
      );
      Navigator.pop(context, dados);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao salvar configurações.')),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = _corDestaque;
    final arquivoLogo = _logoPath.isNotEmpty ? File(_logoPath) : null;
    final temLogoValida = arquivoLogo != null && arquivoLogo.existsSync();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurações da Estética'),
      ),
      body: SafeArea(
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _pretoSuperficie,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                color: const Color(0xFF0E0E10),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: corDestaque,
                                  width: 1.5,
                                ),
                              ),
                              child: temLogoValida
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: Image.file(
                                        arquivoLogo,
                                        fit: BoxFit.contain,
                                      ),
                                    )
                                  : Icon(
                                      Icons.storefront_outlined,
                                      color: corDestaque,
                                      size: 42,
                                    ),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: _escolherLogo,
                              icon: const Icon(Icons.image_outlined),
                              label: Text(
                                temLogoValida
                                    ? 'Trocar Logo da Estética'
                                    : 'Selecionar Logo da Estética',
                              ),
                            ),
                            if (temLogoValida)
                              TextButton(
                                onPressed: () => setState(() => _logoPath = ''),
                                child: const Text('Remover logo'),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: _pretoSuperficie,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Cor de destaque do app',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _atualizarCorEmTempoReal(
                                    const Color(DadosEstetica.corPadraoValor),
                                  ),
                                  child: const Text('Padrão'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: DadosEstetica.opcoesCores.map((entry) {
                                final cor = entry.value;
                                final selecionada =
                                    cor.toARGB32() == _corSelecionada.toARGB32();
                                return InkWell(
                                  onTap: () => _atualizarCorEmTempoReal(cor),
                                  borderRadius: BorderRadius.circular(999),
                                  child: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: cor,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: selecionada
                                            ? Colors.white
                                            : Colors.white24,
                                        width: selecionada ? 3 : 1,
                                      ),
                                    ),
                                    child: selecionada
                                        ? const Icon(
                                            Icons.check,
                                            color: Colors.white,
                                            size: 20,
                                          )
                                        : null,
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _nomeController,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Nome da Estética',
                          prefixIcon: Icon(Icons.business_outlined),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Informe o nome da estética'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _documentoController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'CPF ou CNPJ',
                          prefixIcon: Icon(Icons.badge_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _telefoneController,
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Telefone / WhatsApp da Estética',
                          prefixIcon: Icon(Icons.phone_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _enderecoController,
                        maxLines: 2,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Endereço completo',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: _salvando ? null : _salvar,
                          icon: const Icon(Icons.save_outlined),
                          label: Text(
                            _salvando ? 'Salvando...' : 'Salvar Configurações',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
