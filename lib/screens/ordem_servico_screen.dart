import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import '../database/database_helper.dart';
import 'configuracoes_estetica_screen.dart';

class OrdemServicoScreen extends StatefulWidget {
  const OrdemServicoScreen({super.key});

  @override
  State<OrdemServicoScreen> createState() => _OrdemServicoScreenState();
}

class _OrdemServicoScreenState extends State<OrdemServicoScreen> {
  static const Color _pretoSuperficie = Color(0xFF1A1A1E);
  static const Color _pretoCampo = Color(0xFF121215);

  Color get _corDestaque => Theme.of(context).colorScheme.primary;
  Color get _corSobreDestaque => Theme.of(context).colorScheme.onPrimary;

  static const List<String> _etapas = [
    'Orçamento',
    'Aprovado',
    'Em andamento',
    'Concluído',
  ];

  static const List<String> _formasPagamento = [
    'PIX',
    'Cartão',
    'Dinheiro',
    'Boleto',
    'A prazo',
  ];

  static const List<String> _duracoesOrcamentoPadrao = [
    '3 dias',
    '7 dias',
    '15 dias',
    '30 dias',
  ];

  final _formKey = GlobalKey<FormState>();
  final _scrollController = ScrollController();
  final _picker = ImagePicker();

  final _clienteNomeController = TextEditingController();
  final _clienteTelefoneController = TextEditingController();
  final _veiculoController = TextEditingController();
  final _placaController = TextEditingController();
  final _dataAgendadaController = TextEditingController();
  final _horaAgendadaController = TextEditingController();
  final _duracaoOrcamentoController = TextEditingController();
  final _subtotalController = TextEditingController();
  final _descontoEntradaController = TextEditingController();
  final _acrescimoPrazoController = TextEditingController();
  final _observacoesController = TextEditingController();

  int? _osEmEdicaoId;
  String? _dataCriacaoAtual;
  String _etapaSelecionada = 'Orçamento';
  String _formaPagamentoSelecionada = 'PIX';
  String _tipoDesconto = 'DINHEIRO';
  bool _recebidoNoFinanceiro = false;

  bool _carregando = true;
  bool _salvando = false;
  List<OrdemServico> _ordens = [];
  List<ClienteCadastro> _clientes = [];
  List<ServicoProduto> _servicosProdutos = [];
  int? _itemSeletorId;
  final List<int> _itensSelecionadosIds = <int>[];

  List<String> _fotosAntes = <String>[];
  List<String> _fotosDepois = <String>[];

  @override
  void initState() {
    super.initState();
    _dataAgendadaController.text = _dataHojeFormatada();
    _horaAgendadaController.text = _horaAgoraFormatada();
    _duracaoOrcamentoController.text = '7 dias';
    _descontoEntradaController.text = '0,00';
    _acrescimoPrazoController.text = '0,00';
    _carregarDados();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _clienteNomeController.dispose();
    _clienteTelefoneController.dispose();
    _veiculoController.dispose();
    _placaController.dispose();
    _dataAgendadaController.dispose();
    _horaAgendadaController.dispose();
    _duracaoOrcamentoController.dispose();
    _subtotalController.dispose();
    _descontoEntradaController.dispose();
    _acrescimoPrazoController.dispose();
    _observacoesController.dispose();
    super.dispose();
  }

  String _dataHojeFormatada() {
    final agora = DateTime.now();
    final dia = agora.day.toString().padLeft(2, '0');
    final mes = agora.month.toString().padLeft(2, '0');
    final ano = agora.year.toString();
    return '$dia/$mes/$ano';
  }

  String _horaAgoraFormatada() {
    final agora = DateTime.now();
    final hora = agora.hour.toString().padLeft(2, '0');
    final minuto = agora.minute.toString().padLeft(2, '0');
    return '$hora:$minuto';
  }

  String _formatarData(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year.toString();
    return '$dia/$mes/$ano';
  }

  DateTime? _parseData(String raw) {
    final texto = raw.trim();
    if (texto.isEmpty) return null;
    if (texto.contains('/')) {
      final partes = texto.split('/');
      if (partes.length == 3) {
        final dia = int.tryParse(partes[0].trim());
        final mes = int.tryParse(partes[1].trim());
        var ano = int.tryParse(partes[2].trim());
        if (dia != null && mes != null && ano != null) {
          if (ano < 100) ano += 2000;
          if (mes >= 1 && mes <= 12 && dia >= 1 && dia <= 31) {
            return DateTime(ano, mes, dia);
          }
        }
      }
    }
    return DateTime.tryParse(texto);
  }

  TimeOfDay _parseHora(String raw) {
    final limpo = raw.trim();
    final match = RegExp(r'^(\d{1,2})[:hH](\d{2})$').firstMatch(limpo);
    if (match != null) {
      final h = int.tryParse(match.group(1)!) ?? 9;
      final m = int.tryParse(match.group(2)!) ?? 0;
      return TimeOfDay(
        hour: h.clamp(0, 23),
        minute: m.clamp(0, 59),
      );
    }
    return TimeOfDay.now();
  }

  Future<void> _escolherDataAgendamento() async {
    final base = _parseData(_dataAgendadaController.text) ?? DateTime.now();
    final escolhida = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  surface: _pretoSuperficie,
                  onSurface: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );
    if (escolhida == null || !mounted) return;
    setState(() {
      _dataAgendadaController.text = _formatarData(escolhida);
    });
  }

  Future<void> _escolherHoraAgendamento() async {
    final inicial = _parseHora(_horaAgendadaController.text);
    final escolhida = await showTimePicker(
      context: context,
      initialTime: inicial,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  surface: _pretoSuperficie,
                  onSurface: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );
    if (escolhida == null || !mounted) return;
    final hora = escolhida.hour.toString().padLeft(2, '0');
    final minuto = escolhida.minute.toString().padLeft(2, '0');
    setState(() {
      _horaAgendadaController.text = '$hora:$minuto';
    });
  }

  String _combinarDataHoraAgendamento() {
    final data = _dataAgendadaController.text.trim().isEmpty
        ? _dataHojeFormatada()
        : _dataAgendadaController.text.trim();
    final hora = _horaAgendadaController.text.trim();
    if (hora.isEmpty) return data;
    if (data.contains(hora)) return data;
    return '$data às $hora';
  }

  void _separarDataHoraExistente(String raw) {
    final texto = raw.trim();
    if (texto.isEmpty) {
      _dataAgendadaController.text = _dataHojeFormatada();
      _horaAgendadaController.text = _horaAgoraFormatada();
      return;
    }

    final matchHora = RegExp(r'(\d{1,2}:\d{2})').firstMatch(texto);
    if (matchHora != null) {
      _horaAgendadaController.text = matchHora.group(1)!;
      final semHora = texto
          .replaceAll(matchHora.group(0)!, '')
          .replaceAll(RegExp(r'\bàs\b|\b-\b|•', caseSensitive: false), '')
          .trim();
      _dataAgendadaController.text =
          semHora.isNotEmpty ? semHora : _dataHojeFormatada();
    } else {
      _dataAgendadaController.text = texto;
      _horaAgendadaController.text = '';
    }
  }

  String _duracaoOrcamentoFormatada() {
    final texto = _duracaoOrcamentoController.text.trim();
    if (texto.isEmpty) return '7 dias';
    if (RegExp(r'^\d+$').hasMatch(texto)) {
      final dias = int.tryParse(texto) ?? 7;
      return '$dias ${dias == 1 ? 'dia' : 'dias'}';
    }
    return texto;
  }

  String _calcularValidadeAteTexto(String dataBaseTexto, String duracaoTexto) {
    final matchDias = RegExp(r'(\d+)').firstMatch(duracaoTexto);
    final dias = matchDias != null ? int.tryParse(matchDias.group(1)!) : null;
    final dataBase = _parseData(dataBaseTexto) ?? DateTime.now();
    if (dias == null || dias <= 0) return duracaoTexto;
    final validadeAte = dataBase.add(Duration(days: dias));
    return '$duracaoTexto (válido até ${_formatarData(validadeAte)})';
  }

  Future<void> _adicionarFotoChecklist({required bool isAntes}) async {
    final origem = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: _pretoSuperficie,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.camera_alt_outlined, color: _corDestaque),
              title: const Text(
                'Tirar foto agora (Câmera)',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: Icon(Icons.photo_library_outlined, color: _corDestaque),
              title: const Text(
                'Escolher da galeria',
                style: TextStyle(color: Colors.white),
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

    if (origem == null || !mounted) return;

    try {
      final arquivo = await _picker.pickImage(
        source: origem,
        imageQuality: 80,
        maxWidth: 1280,
      );
      if (arquivo == null || !mounted) return;

      setState(() {
        if (isAntes) {
          _fotosAntes = [..._fotosAntes, arquivo.path];
        } else {
          _fotosDepois = [..._fotosDepois, arquivo.path];
        }
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível capturar ou selecionar a foto.'),
        ),
      );
    }
  }

  void _removerFotoChecklist({required bool isAntes, required int index}) {
    setState(() {
      if (isAntes) {
        if (index >= 0 && index < _fotosAntes.length) {
          final copia = [..._fotosAntes]..removeAt(index);
          _fotosAntes = copia;
        }
      } else {
        if (index >= 0 && index < _fotosDepois.length) {
          final copia = [..._fotosDepois]..removeAt(index);
          _fotosDepois = copia;
        }
      }
    });
  }

  double _parseValor(String raw) {
    final limpo = raw
        .replaceAll('R\$', '')
        .replaceAll('%', '')
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '.');
    return double.tryParse(limpo) ?? 0.0;
  }

  String _formatarMoeda(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  ServicoProduto? _encontrarItemPorId(int id) {
    for (final item in _servicosProdutos) {
      if (item.id == id) return item;
    }
    return null;
  }

  double get _somaItensSelecionados {
    double soma = 0.0;
    for (final id in _itensSelecionadosIds) {
      final item = _encontrarItemPorId(id);
      if (item != null) {
        soma += item.valor;
      }
    }
    return soma;
  }

  void _adicionarItemDaCaixaSeletora(int? id) {
    if (id == null) return;
    setState(() {
      _itemSeletorId = id;
      _itensSelecionadosIds.add(id);
      _subtotalController.text =
          _somaItensSelecionados.toStringAsFixed(2).replaceAll('.', ',');
    });
  }

  void _removerItemSelecionadoNaPosicao(int index) {
    if (index < 0 || index >= _itensSelecionadosIds.length) return;
    setState(() {
      _itensSelecionadosIds.removeAt(index);
      _subtotalController.text =
          _somaItensSelecionados.toStringAsFixed(2).replaceAll('.', ',');
    });
  }

  double get _subtotalCalculado {
    final manual = _parseValor(_subtotalController.text);
    return manual > 0 ? manual : _somaItensSelecionados;
  }

  double get _descontoEntradaCalculado {
    final v = _parseValor(_descontoEntradaController.text);
    return v < 0 ? 0.0 : v;
  }

  double get _descontoCalculado {
    final sub = _subtotalCalculado;
    if (sub <= 0) return 0.0;
    if (_tipoDesconto == 'PERCENTUAL') {
      final pct = _descontoEntradaCalculado.clamp(0.0, 100.0);
      return sub * (pct / 100.0);
    }
    return _descontoEntradaCalculado.clamp(0.0, sub);
  }

  double get _acrescimoPrazoCalculado {
    final v = _parseValor(_acrescimoPrazoController.text);
    return v < 0 ? 0.0 : v;
  }

  double get _valorTotalCalculado {
    final total =
        _subtotalCalculado - _descontoCalculado + _acrescimoPrazoCalculado;
    return total < 0 ? 0.0 : total;
  }

  Future<void> _carregarDados() async {
    setState(() => _carregando = true);
    final ordens = await DatabaseHelper.instance.listarOrdensServico();
    final clientes = await DatabaseHelper.instance.listarClientes();
    final itens = await DatabaseHelper.instance.listarServicosProdutos();

    if (!mounted) return;
    setState(() {
      _ordens = ordens;
      _clientes = clientes;
      _servicosProdutos = itens;
      _carregando = false;
    });
  }

  void _limparFormulario() {
    setState(() {
      _osEmEdicaoId = null;
      _dataCriacaoAtual = null;
      _clienteNomeController.clear();
      _clienteTelefoneController.clear();
      _veiculoController.clear();
      _placaController.clear();
      _dataAgendadaController.text = _dataHojeFormatada();
      _horaAgendadaController.text = _horaAgoraFormatada();
      _duracaoOrcamentoController.text = '7 dias';
      _subtotalController.clear();
      _descontoEntradaController.text = '0,00';
      _acrescimoPrazoController.text = '0,00';
      _observacoesController.clear();
      _etapaSelecionada = 'Orçamento';
      _formaPagamentoSelecionada = 'PIX';
      _tipoDesconto = 'DINHEIRO';
      _recebidoNoFinanceiro = false;
      _itemSeletorId = null;
      _itensSelecionadosIds.clear();
      _fotosAntes = <String>[];
      _fotosDepois = <String>[];
    });
  }

  void _selecionarCliente(ClienteCadastro cliente) {
    setState(() {
      _clienteNomeController.text = cliente.nomeOuRazao;
      _clienteTelefoneController.text = cliente.telefoneWhatsapp;
      final desc = [
        if (cliente.montadora.isNotEmpty) cliente.montadora,
        if (cliente.modelo.isNotEmpty) cliente.modelo,
        if (cliente.cor.isNotEmpty) cliente.cor,
      ].join(' ');
      if (desc.isNotEmpty) {
        _veiculoController.text = desc;
      }
      if (cliente.placa.isNotEmpty) {
        _placaController.text = cliente.placa;
      }
    });
  }

  List<int> _idsCorrespondentesAoResumo(String itensResumo) {
    final ids = <int>[];
    if (itensResumo.trim().isEmpty) return ids;
    final usados = <int>{};

    for (final parte in itensResumo.split(',')) {
      final semValor = parte
          .replaceAll(RegExp(r'\(R\$\s*[\d.,]+\)'), '')
          .trim()
          .toLowerCase();
      if (semValor.isEmpty) continue;

      for (final item in _servicosProdutos) {
        final id = item.id;
        if (id == null || usados.contains(id)) continue;
        if (item.nome.trim().toLowerCase() == semValor) {
          ids.add(id);
          usados.add(id);
          break;
        }
      }
    }
    return ids;
  }

  void _prepararEdicao(OrdemServico os) {
    final idsRecuperados = _idsCorrespondentesAoResumo(os.itensResumo);
    setState(() {
      _osEmEdicaoId = os.id;
      _dataCriacaoAtual = os.dataCriacao;
      _clienteNomeController.text = os.clienteNome;
      _clienteTelefoneController.text = os.clienteTelefone;
      _veiculoController.text = os.veiculoDescricao;
      _placaController.text = os.placa;
      _separarDataHoraExistente(os.dataAgendamento);
      _duracaoOrcamentoController.text = '7 dias';
      _subtotalController.text =
          os.subtotal.toStringAsFixed(2).replaceAll('.', ',');
      _descontoEntradaController.text =
          os.valorDescontoEntrada.toStringAsFixed(2).replaceAll('.', ',');
      _acrescimoPrazoController.text =
          os.acrescimoPrazo.toStringAsFixed(2).replaceAll('.', ',');
      _observacoesController.text = os.checklistObs;
      _etapaSelecionada = _etapas.contains(os.etapa) ? os.etapa : 'Orçamento';
      _formaPagamentoSelecionada = _formasPagamento.contains(os.formaPagamento)
          ? os.formaPagamento
          : 'PIX';
      _tipoDesconto =
          os.tipoDesconto == 'PERCENTUAL' ? 'PERCENTUAL' : 'DINHEIRO';
      _recebidoNoFinanceiro = os.recebidoNoFinanceiro;
      _itemSeletorId = null;
      _itensSelecionadosIds
        ..clear()
        ..addAll(idsRecuperados);
      _fotosAntes = List<String>.from(os.fotosAntes);
      _fotosDepois = List<String>.from(os.fotosDepois);
    });

    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Widget _buildLinhaDetalheModal(
    String rotulo,
    String valor, {
    Color? corValor,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(
              rotulo,
              style: const TextStyle(color: Colors.white60, fontSize: 12.5),
            ),
          ),
          Expanded(
            child: Text(
              valor,
              style: TextStyle(
                color: corValor ?? Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGaleriaVisualizacaoModal(String titulo, List<String> caminhos) {
    if (caminhos.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Text(
          '$titulo (${caminhos.length})',
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: caminhos.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final arquivo = File(caminhos[index]);
              final existe = arquivo.existsSync();
              return ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 112,
                  height: 92,
                  color: _pretoCampo,
                  child: existe
                      ? Image.file(arquivo, fit: BoxFit.cover)
                      : const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white54,
                        ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _visualizarOrdemServico(OrdemServico os) async {
    final corDestaque = _corDestaque;
    final numeroOs = os.id != null ? '#${os.id}' : 'S/N';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _pretoSuperficie,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          minChildSize: 0.45,
          maxChildSize: 0.94,
          builder: (context, scrollController) {
            return SingleChildScrollView(
              controller: scrollController,
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Ordem de Serviço $numeroOs',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: corDestaque.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          os.etapa,
                          style: TextStyle(
                            color: corDestaque,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _pretoCampo,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLinhaDetalheModal('Cliente:', os.clienteNome),
                        if (os.clienteTelefone.isNotEmpty)
                          _buildLinhaDetalheModal(
                            'Telefone:',
                            os.clienteTelefone,
                          ),
                        _buildLinhaDetalheModal(
                          'Veículo:',
                          os.veiculoDescricao,
                        ),
                        if (os.placa.isNotEmpty)
                          _buildLinhaDetalheModal('Placa:', os.placa),
                        _buildLinhaDetalheModal(
                          'Agendamento:',
                          os.dataAgendamento,
                        ),
                        _buildLinhaDetalheModal(
                          'Criação:',
                          os.dataCriacao,
                        ),
                        _buildLinhaDetalheModal(
                          'Financeiro:',
                          os.recebidoNoFinanceiro
                              ? 'Recebido'
                              : 'Pendente / Previsto',
                          corValor: os.recebidoNoFinanceiro
                              ? Colors.greenAccent
                              : Colors.amberAccent,
                        ),
                      ],
                    ),
                  ),
                  if (os.itensResumo.isNotEmpty ||
                      os.checklistObs.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _pretoCampo,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (os.itensResumo.isNotEmpty) ...[
                            const Text(
                              'Itens / Serviços',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              os.itensResumo,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13.5,
                              ),
                            ),
                          ],
                          if (os.checklistObs.isNotEmpty) ...[
                            if (os.itensResumo.isNotEmpty)
                              const SizedBox(height: 10),
                            const Text(
                              'Observações / Checklist',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              os.checklistObs,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                  _buildGaleriaVisualizacaoModal(
                    'Fotos Antes',
                    os.fotosAntes,
                  ),
                  _buildGaleriaVisualizacaoModal(
                    'Fotos Depois',
                    os.fotosDepois,
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _pretoCampo,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: corDestaque.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Column(
                      children: [
                        _buildLinhaDetalheModal(
                          'Subtotal:',
                          _formatarMoeda(os.subtotal),
                        ),
                        if (os.descontoCalculado > 0)
                          _buildLinhaDetalheModal(
                            'Desconto:',
                            '- ${_formatarMoeda(os.descontoCalculado)}',
                            corValor: Colors.greenAccent,
                          ),
                        if (os.acrescimoPrazo > 0)
                          _buildLinhaDetalheModal(
                            'Acréscimo:',
                            '+ ${_formatarMoeda(os.acrescimoPrazo)}',
                          ),
                        _buildLinhaDetalheModal(
                          'Pagamento:',
                          os.formaPagamento,
                        ),
                        const Divider(color: Colors.white12, height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Total da OS:',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              _formatarMoeda(os.valorTotal),
                              style: TextStyle(
                                color: corDestaque,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _prepararEdicao(os);
                          },
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Editar'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(ctx);
                            _gerarECompartilharPdfOrcamento(os);
                          },
                          icon: const Icon(
                            Icons.picture_as_pdf_outlined,
                            size: 18,
                          ),
                          label: const Text('Gerar PDF'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  String _resumoServicosSelecionados() {
    final descricoes = <String>[];
    for (final id in _itensSelecionadosIds) {
      final item = _encontrarItemPorId(id);
      if (item != null) {
        descricoes.add('${item.nome} (${_formatarMoeda(item.valor)})');
      }
    }
    return descricoes.join(', ');
  }

  Future<void> _salvarOrdem() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _salvando = true);
    try {
      final nomesItens = _resumoServicosSelecionados();
      final existente = _osEmEdicaoId == null
          ? null
          : _ordens.where((o) => o.id == _osEmEdicaoId).firstOrNull;

      final os = OrdemServico(
        id: _osEmEdicaoId,
        clienteNome: _clienteNomeController.text.trim(),
        clienteTelefone: _clienteTelefoneController.text.trim(),
        veiculoDescricao: _veiculoController.text.trim(),
        placa: _placaController.text.trim().toUpperCase(),
        dataAgendamento: _combinarDataHoraAgendamento(),
        itensResumo:
            nomesItens.isNotEmpty ? nomesItens : (existente?.itensResumo ?? ''),
        subtotal: _subtotalCalculado,
        tipoDesconto: _tipoDesconto,
        valorDescontoEntrada: _descontoEntradaCalculado,
        descontoCalculado: _descontoCalculado,
        formaPagamento: _formaPagamentoSelecionada,
        acrescimoPrazo: _acrescimoPrazoCalculado,
        valorTotal: _valorTotalCalculado,
        etapa: _etapaSelecionada,
        checklistObs: _observacoesController.text.trim(),
        fotosAntes: List<String>.from(_fotosAntes),
        fotosDepois: List<String>.from(_fotosDepois),
        dataCriacao: _dataCriacaoAtual ?? _dataHojeFormatada(),
        recebidoNoFinanceiro: _recebidoNoFinanceiro,
      );

      if (_osEmEdicaoId != null) {
        await DatabaseHelper.instance.atualizarOrdemServico(os);
      } else {
        await DatabaseHelper.instance.inserirOrdemServico(os);
      }

      await _carregarDados();
      if (!mounted) return;
      _limparFormulario();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ordem de Serviço salva com sucesso!')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erro ao salvar a Ordem de Serviço.')),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _excluirOrdem(OrdemServico os) async {
    if (os.id == null) return;
    await DatabaseHelper.instance.excluirOrdemServico(os.id!);
    if (_osEmEdicaoId == os.id) {
      _limparFormulario();
    }
    await _carregarDados();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Ordem de Serviço removida.')),
    );
  }

  String _sanitizarTextoPdf(String texto) {
    return texto
        .replaceAll('☑', ' - ')
        .replaceAll('✓', ' - ')
        .replaceAll('•', ' | ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  List<Map<String, String>> _extrairLinhasItensPdf(
    String itensResumo,
    double subtotalFallback,
  ) {
    final linhas = <Map<String, String>>[];
    if (itensResumo.trim().isEmpty) return linhas;

    final partes = itensResumo.split(',');
    for (final parte in partes) {
      final bruto = _sanitizarTextoPdf(parte);
      if (bruto.isEmpty) continue;

      final semDuplicado = bruto.replaceAllMapped(
        RegExp(r'\(R\$\s*[\d.,]+\)\s*\(R\$\s*[\d.,]+\)$'),
        (m) {
          final unico = RegExp(r'\(R\$\s*[\d.,]+\)').firstMatch(m.group(0)!);
          return unico?.group(0) ?? '';
        },
      );

      final matchValor =
          RegExp(r'\((R\$\s*[\d.,]+)\)\s*$').firstMatch(semDuplicado);
      if (matchValor != null) {
        final descricao = semDuplicado.substring(0, matchValor.start).trim();
        final valor = matchValor.group(1)!.trim();
        linhas.add({'descricao': descricao, 'valor': valor});
      } else {
        ServicoProduto? itemCatalogo;
        for (final item in _servicosProdutos) {
          if (item.nome.trim().toLowerCase() == semDuplicado.toLowerCase()) {
            itemCatalogo = item;
            break;
          }
        }
        final valorResgatado = itemCatalogo != null
            ? _formatarMoeda(itemCatalogo.valor)
            : (partes.length == 1 && subtotalFallback > 0
                ? _formatarMoeda(subtotalFallback)
                : '-');
        linhas.add({'descricao': semDuplicado, 'valor': valorResgatado});
      }
    }
    return linhas;
  }

  pw.Widget _construirSecaoFotosTabelaPdf(
    String titulo,
    List<String> caminhos,
    PdfColor corPrimaria,
  ) {
    final imagensValidas = <pw.Widget>[];
    for (var i = 0; i < caminhos.length; i++) {
      final arquivo = File(caminhos[i]);
      if (arquivo.existsSync()) {
        final bytes = arquivo.readAsBytesSync();
        if (bytes.isNotEmpty) {
          imagensValidas.add(
            pw.Container(
              width: 162,
              padding: const pw.EdgeInsets.all(5),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
                borderRadius: pw.BorderRadius.circular(4),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.SizedBox(
                    width: 152,
                    height: 105,
                    child: pw.Image(
                      pw.MemoryImage(bytes),
                      fit: pw.BoxFit.cover,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Registro #${i + 1}',
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
      }
    }

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300, width: 0.8),
        borderRadius: pw.BorderRadius.circular(6),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            titulo,
            style: pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: corPrimaria,
            ),
          ),
          pw.SizedBox(height: 6),
          if (imagensValidas.isEmpty)
            pw.Text(
              'Nenhuma foto anexada nesta etapa.',
              style: const pw.TextStyle(
                fontSize: 9,
                color: PdfColors.grey600,
              ),
            )
          else
            pw.Wrap(
              spacing: 10,
              runSpacing: 10,
              children: imagensValidas,
            ),
        ],
      ),
    );
  }

  Future<void> _gerarECompartilharPdfOrcamento(OrdemServico os) async {
    try {
      final estetica = await DadosEstetica.carregar();
      final duracaoTexto = _duracaoOrcamentoFormatada();
      final dataBase = os.dataCriacao.isNotEmpty
          ? os.dataCriacao
          : (_dataAgendadaController.text.trim().isNotEmpty
              ? _dataAgendadaController.text.trim()
              : _dataHojeFormatada());
      final validadeCompleta =
          _calcularValidadeAteTexto(dataBase, duracaoTexto);

      const PdfColor corEscura = PdfColor.fromInt(0xFF18181B);
      const PdfColor corDestaquePdf = PdfColor.fromInt(0xFFD97706);
      const PdfColor corFundoSuave = PdfColor.fromInt(0xFFF8FAFC);
      const PdfColor corBorda = PdfColor.fromInt(0xFFCBD5E1);

      pw.MemoryImage? logoPdf;
      if (estetica.logoPath.isNotEmpty) {
        final logoFile = File(estetica.logoPath);
        if (logoFile.existsSync()) {
          final logoBytes = logoFile.readAsBytesSync();
          if (logoBytes.isNotEmpty) {
            logoPdf = pw.MemoryImage(logoBytes);
          }
        }
      }

      final numeroOs = os.id != null ? '#${os.id}' : 'S/N';

      final pdfDoc = pw.Document();

      pdfDoc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(28, 28, 28, 32),
          footer: (pw.Context ctx) => pw.Container(
            padding: const pw.EdgeInsets.only(top: 8),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                top: pw.BorderSide(color: corBorda, width: 0.8),
              ),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  '${_sanitizarTextoPdf(estetica.nomeEstetica)} • Documento gerado pelo sistema parqzlab',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey600,
                  ),
                ),
                pw.Text(
                  'Página ${ctx.pageNumber} de ${ctx.pagesCount}',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey600,
                  ),
                ),
              ],
            ),
          ),
          build: (pw.Context ctx) {
            final itensTabela = _extrairLinhasItensPdf(os.itensResumo, os.subtotal);
            return [
              pw.Container(
                padding: const pw.EdgeInsets.all(14),
                decoration: pw.BoxDecoration(
                  color: corEscura,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Expanded(
                      flex: 6,
                      child: pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.center,
                        children: [
                          if (logoPdf != null) ...[
                            pw.Container(
                              width: 52,
                              height: 52,
                              margin: const pw.EdgeInsets.only(right: 12),
                              padding: const pw.EdgeInsets.all(4),
                              decoration: pw.BoxDecoration(
                                color: PdfColors.white,
                                borderRadius: pw.BorderRadius.circular(6),
                              ),
                              child: pw.Image(logoPdf, fit: pw.BoxFit.contain),
                            ),
                          ],
                          pw.Expanded(
                            child: pw.Column(
                              crossAxisAlignment: pw.CrossAxisAlignment.start,
                              children: [
                                pw.Text(
                                  _sanitizarTextoPdf(
                                    estetica.nomeEstetica.isNotEmpty
                                        ? estetica.nomeEstetica
                                        : 'Estética Automotiva',
                                  ),
                                  style: pw.TextStyle(
                                    fontSize: 15,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.white,
                                  ),
                                ),
                                if (estetica.documento.isNotEmpty)
                                  pw.Padding(
                                    padding: const pw.EdgeInsets.only(top: 2),
                                    child: pw.Text(
                                      'CNPJ/CPF: ${_sanitizarTextoPdf(estetica.documento)}',
                                      style: const pw.TextStyle(
                                        fontSize: 9,
                                        color: PdfColors.grey300,
                                      ),
                                    ),
                                  ),
                                if (estetica.telefone.isNotEmpty)
                                  pw.Padding(
                                    padding: const pw.EdgeInsets.only(top: 2),
                                    child: pw.Text(
                                      'Tel / WhatsApp: ${_sanitizarTextoPdf(estetica.telefone)}',
                                      style: const pw.TextStyle(
                                        fontSize: 9,
                                        color: PdfColors.grey300,
                                      ),
                                    ),
                                  ),
                                if (estetica.endereco.isNotEmpty)
                                  pw.Padding(
                                    padding: const pw.EdgeInsets.only(top: 2),
                                    child: pw.Text(
                                      _sanitizarTextoPdf(estetica.endereco),
                                      style: const pw.TextStyle(
                                        fontSize: 9,
                                        color: PdfColors.grey300,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 12),
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.white,
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            'ORDEM DE SERVIÇO $numeroOs',
                            style: pw.TextStyle(
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                              color: corEscura,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          pw.Text(
                            'Emissão: ${_sanitizarTextoPdf(dataBase)}',
                            style: const pw.TextStyle(
                              fontSize: 8.5,
                              color: PdfColors.grey700,
                            ),
                          ),
                          pw.Text(
                            'Agendamento: ${_sanitizarTextoPdf(os.dataAgendamento)}',
                            style: const pw.TextStyle(
                              fontSize: 8.5,
                              color: PdfColors.grey700,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: pw.BoxDecoration(
                              color: corDestaquePdf,
                              borderRadius: pw.BorderRadius.circular(4),
                            ),
                            child: pw.Text(
                              'STATUS: ${_sanitizarTextoPdf(os.etapa).toUpperCase()}',
                              style: pw.TextStyle(
                                fontSize: 8,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 12),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: corFundoSuave,
                        border: pw.Border.all(color: corBorda, width: 0.8),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'DADOS DO CLIENTE',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: corDestaquePdf,
                            ),
                          ),
                          pw.Divider(color: corBorda, height: 8),
                          pw.Text(
                            _sanitizarTextoPdf(os.clienteNome),
                            style: pw.TextStyle(
                              fontSize: 10.5,
                              fontWeight: pw.FontWeight.bold,
                              color: corEscura,
                            ),
                          ),
                          if (os.clienteTelefone.isNotEmpty)
                            pw.Padding(
                              padding: const pw.EdgeInsets.only(top: 3),
                              child: pw.Text(
                                'Telefone / WhatsApp: ${_sanitizarTextoPdf(os.clienteTelefone)}',
                                style: const pw.TextStyle(
                                  fontSize: 9.5,
                                  color: PdfColors.grey800,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 10),
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: corFundoSuave,
                        border: pw.Border.all(color: corBorda, width: 0.8),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'DADOS DO VEÍCULO E ORÇAMENTO',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: corDestaquePdf,
                            ),
                          ),
                          pw.Divider(color: corBorda, height: 8),
                          pw.Text(
                            'Veículo: ${_sanitizarTextoPdf(os.veiculoDescricao)}',
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                              color: corEscura,
                            ),
                          ),
                          if (os.placa.isNotEmpty)
                            pw.Padding(
                              padding: const pw.EdgeInsets.only(top: 3),
                              child: pw.Text(
                                'Placa: ${_sanitizarTextoPdf(os.placa)}',
                                style: const pw.TextStyle(
                                  fontSize: 9.5,
                                  color: PdfColors.grey800,
                                ),
                              ),
                            ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.only(top: 3),
                            child: pw.Text(
                              'Validade: ${_sanitizarTextoPdf(validadeCompleta)}',
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 14),
              pw.Text(
                'SERVIÇOS E PRODUTOS EXECUTADOS',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: corEscura,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Table(
                border: pw.TableBorder.all(color: corBorda, width: 0.9),
                columnWidths: {
                  0: const pw.FixedColumnWidth(36),
                  1: const pw.FlexColumnWidth(1),
                  2: const pw.FixedColumnWidth(95),
                },
                children: [
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(color: corEscura),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(7),
                        child: pw.Text(
                          '#',
                          textAlign: pw.TextAlign.center,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(7),
                        child: pw.Text(
                          'Descrição do Serviço / Produto',
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(7),
                        child: pw.Text(
                          'Valor',
                          textAlign: pw.TextAlign.right,
                          style: pw.TextStyle(
                            color: PdfColors.white,
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 9,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (itensTabela.isEmpty)
                    pw.TableRow(
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            '01',
                            textAlign: pw.TextAlign.center,
                            style: const pw.TextStyle(fontSize: 9.5),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            'Serviços diversos conforme orçamento',
                            style: const pw.TextStyle(fontSize: 9.5),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            _formatarMoeda(os.subtotal),
                            textAlign: pw.TextAlign.right,
                            style: const pw.TextStyle(fontSize: 9.5),
                          ),
                        ),
                      ],
                    )
                  else
                    ...List.generate(itensTabela.length, (idx) {
                      final item = itensTabela[idx];
                      final fundoLinha =
                          idx.isEven ? PdfColors.white : corFundoSuave;
                      return pw.TableRow(
                        decoration: pw.BoxDecoration(color: fundoLinha),
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(7),
                            child: pw.Text(
                              (idx + 1).toString().padLeft(2, '0'),
                              textAlign: pw.TextAlign.center,
                              style: const pw.TextStyle(fontSize: 9.5),
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(7),
                            child: pw.Text(
                              item['descricao'] ?? '',
                              style: const pw.TextStyle(fontSize: 9.5),
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(7),
                            child: pw.Text(
                              item['valor'] ?? '-',
                              textAlign: pw.TextAlign.right,
                              style: pw.TextStyle(
                                fontSize: 9.5,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                ],
              ),
              pw.SizedBox(height: 12),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    flex: 5,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        color: corFundoSuave,
                        border: pw.Border.all(color: corBorda, width: 0.8),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'PAGAMENTO E OBSERVAÇÕES',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: corEscura,
                            ),
                          ),
                          pw.SizedBox(height: 5),
                          pw.Text(
                            'Forma de pagamento: ${_sanitizarTextoPdf(os.formaPagamento)}',
                            style: pw.TextStyle(
                              fontSize: 9.5,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.grey800,
                            ),
                          ),
                          if (os.checklistObs.isNotEmpty) ...[
                            pw.SizedBox(height: 5),
                            pw.Text(
                              'Observações: ${_sanitizarTextoPdf(os.checklistObs)}',
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.Expanded(
                    flex: 5,
                    child: pw.Container(
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: corBorda, width: 0.8),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            child: pw.Row(
                              mainAxisAlignment:
                                  pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text(
                                  'Subtotal:',
                                  style: const pw.TextStyle(fontSize: 9.5),
                                ),
                                pw.Text(
                                  _formatarMoeda(os.subtotal),
                                  style: const pw.TextStyle(fontSize: 9.5),
                                ),
                              ],
                            ),
                          ),
                          if (os.descontoCalculado > 0)
                            pw.Container(
                              color: corFundoSuave,
                              padding: const pw.EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: pw.Row(
                                mainAxisAlignment:
                                    pw.MainAxisAlignment.spaceBetween,
                                children: [
                                  pw.Text(
                                    'Desconto:',
                                    style: const pw.TextStyle(fontSize: 9.5),
                                  ),
                                  pw.Text(
                                    '- ${_formatarMoeda(os.descontoCalculado)}',
                                    style: const pw.TextStyle(
                                      fontSize: 9.5,
                                      color: PdfColors.green800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (os.acrescimoPrazo > 0)
                            pw.Padding(
                              padding: const pw.EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: pw.Row(
                                mainAxisAlignment:
                                    pw.MainAxisAlignment.spaceBetween,
                                children: [
                                  pw.Text(
                                    'Acréscimo a prazo:',
                                    style: const pw.TextStyle(fontSize: 9.5),
                                  ),
                                  pw.Text(
                                    '+ ${_formatarMoeda(os.acrescimoPrazo)}',
                                    style: const pw.TextStyle(fontSize: 9.5),
                                  ),
                                ],
                              ),
                            ),
                          pw.Container(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: const pw.BoxDecoration(
                              color: corEscura,
                              borderRadius: pw.BorderRadius.vertical(
                                bottom: pw.Radius.circular(5),
                              ),
                            ),
                            child: pw.Row(
                              mainAxisAlignment:
                                  pw.MainAxisAlignment.spaceBetween,
                              children: [
                                pw.Text(
                                  'TOTAL FINAL',
                                  style: pw.TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: pw.FontWeight.bold,
                                    color: PdfColors.white,
                                  ),
                                ),
                                pw.Text(
                                  _formatarMoeda(os.valorTotal),
                                  style: pw.TextStyle(
                                    fontSize: 12,
                                    fontWeight: pw.FontWeight.bold,
                                    color: corDestaquePdf,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 14),
              _construirSecaoFotosTabelaPdf(
                'CHECKLIST FOTOGRÁFICO - ANTES (${os.fotosAntes.length} foto(s))',
                os.fotosAntes,
                corEscura,
              ),
              pw.SizedBox(height: 10),
              _construirSecaoFotosTabelaPdf(
                'CHECKLIST FOTOGRÁFICO - DEPOIS (${os.fotosDepois.length} foto(s))',
                os.fotosDepois,
                corEscura,
              ),
              pw.SizedBox(height: 24),
              pw.Row(
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Divider(color: PdfColors.grey600),
                        pw.Text(
                          _sanitizarTextoPdf(
                            estetica.nomeEstetica.isNotEmpty
                                ? estetica.nomeEstetica
                                : 'Responsável Técnico',
                          ),
                          style: const pw.TextStyle(
                            fontSize: 8.5,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 32),
                  pw.Expanded(
                    child: pw.Column(
                      children: [
                        pw.Divider(color: PdfColors.grey600),
                        pw.Text(
                          'Assinatura do Cliente (${_sanitizarTextoPdf(os.clienteNome)})',
                          style: const pw.TextStyle(
                            fontSize: 8.5,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ];
          },
        ),
      );

      final bytes = await pdfDoc.save();
      final dir = await getTemporaryDirectory();
      final nomeSeguro = os.clienteNome
          .trim()
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')
          .toLowerCase();
      final sufixoId = os.id != null ? '_${os.id}' : '';
      final arquivoPdf = File(
        '${dir.path}/orcamento_${nomeSeguro.isEmpty ? 'os' : nomeSeguro}$sufixoId.pdf',
      );
      await arquivoPdf.writeAsBytes(bytes, flush: true);

      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(arquivoPdf.path, mimeType: 'application/pdf')],
        text:
            'Orçamento / OS $numeroOs — ${os.clienteNome} (${_formatarMoeda(os.valorTotal)}) • Validade: $validadeCompleta',
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível gerar o PDF do orçamento.'),
        ),
      );
    }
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

  Widget _buildSeletorServicosProdutos(Color corDestaque) {
    final itensValidos = _servicosProdutos.where((i) => i.id != null).toList();
    final valorDropdown =
        itensValidos.any((i) => i.id == _itemSeletorId) ? _itemSeletorId : null;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _pretoCampo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<int>(
            initialValue: valorDropdown,
            isExpanded: true,
            dropdownColor: _pretoSuperficie,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: _decoracaoCampo(
              label: 'Serviços e produtos (caixa seletora)',
              corDestaque: corDestaque,
              icone: Icons.add_shopping_cart_outlined,
            ),
            items: itensValidos
                .map(
                  (item) => DropdownMenuItem<int>(
                    value: item.id,
                    child: Text(
                      '${item.nome} • ${_formatarMoeda(item.valor)}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                )
                .toList(),
            onChanged: _adicionarItemDaCaixaSeletora,
          ),
          if (_itensSelecionadosIds.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...List.generate(_itensSelecionadosIds.length, (index) {
              final id = _itensSelecionadosIds[index];
              final item = _encontrarItemPorId(id);
              if (item == null) return const SizedBox.shrink();

              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _pretoSuperficie,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.nome} (${_formatarMoeda(item.valor)})',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      tooltip: 'Remover item',
                      icon: const Icon(
                        Icons.close,
                        color: Colors.redAccent,
                        size: 18,
                      ),
                      onPressed: () => _removerItemSelecionadoNaPosicao(index),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildSecaoChecklistFotos({
    required String titulo,
    required List<String> fotos,
    required bool isAntes,
    required Color corDestaque,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _pretoCampo,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$titulo (${fotos.length})',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _adicionarFotoChecklist(isAntes: isAntes),
                icon:
                    Icon(Icons.add_a_photo_outlined, size: 18, color: corDestaque),
                label: const Text('Adicionar foto'),
              ),
            ],
          ),
          if (fotos.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 86,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: fotos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final path = fotos[index];
                  final file = File(path);
                  final existe = file.existsSync();

                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          width: 104,
                          height: 86,
                          color: _pretoSuperficie,
                          child: existe
                              ? Image.file(file, fit: BoxFit.cover)
                              : const Icon(
                                  Icons.broken_image_outlined,
                                  color: Colors.white54,
                                ),
                        ),
                      ),
                      Positioned(
                        top: 4,
                        right: 4,
                        child: InkWell(
                          onTap: () => _removerFotoChecklist(
                            isAntes: isAntes,
                            index: index,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: const BoxDecoration(
                              color: Colors.black87,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.close,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = _corDestaque;
    final corSobreDestaque = _corSobreDestaque;
    final estaEditando = _osEmEdicaoId != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ordem de Serviço'),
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
                                estaEditando
                                    ? 'Editar Ordem de Serviço'
                                    : 'Nova Ordem de Serviço',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (_clientes.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                DropdownButtonFormField<int>(
                                  initialValue: null,
                                  isExpanded: true,
                                  dropdownColor: _pretoSuperficie,
                                  style: const TextStyle(color: Colors.white),
                                  decoration: _decoracaoCampo(
                                    label: 'Selecionar cliente cadastrado',
                                    corDestaque: corDestaque,
                                    icone: Icons.person_search,
                                  ),
                                  items: _clientes
                                      .where((c) => c.id != null)
                                      .map(
                                        (c) => DropdownMenuItem<int>(
                                          value: c.id,
                                          child: Text(
                                            '${c.nomeOuRazao} • ${c.modelo}',
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (id) {
                                    if (id == null) return;
                                    final encontrado = _clientes
                                        .where((c) => c.id == id)
                                        .firstOrNull;
                                    if (encontrado != null) {
                                      _selecionarCliente(encontrado);
                                    }
                                  },
                                ),
                              ],
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _clienteNomeController,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                                decoration: _decoracaoCampo(
                                  label: 'Nome do cliente',
                                  corDestaque: corDestaque,
                                  icone: Icons.person_outline,
                                ),
                                validator: (v) => (v == null || v.trim().isEmpty)
                                    ? 'Informe o cliente'
                                    : null,
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _clienteTelefoneController,
                                keyboardType: TextInputType.phone,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                                decoration: _decoracaoCampo(
                                  label: 'Telefone / WhatsApp',
                                  corDestaque: corDestaque,
                                  icone: Icons.phone_outlined,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: TextFormField(
                                      controller: _dataAgendadaController,
                                      keyboardType: TextInputType.datetime,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                      decoration: _decoracaoCampo(
                                        label: 'Data agendamento',
                                        corDestaque: corDestaque,
                                        icone: Icons.calendar_today_outlined,
                                        suffixIcon: IconButton(
                                          tooltip: 'Escolher data',
                                          icon: Icon(
                                            Icons.edit_calendar_outlined,
                                            color: corDestaque,
                                          ),
                                          onPressed: _escolherDataAgendamento,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 4,
                                    child: TextFormField(
                                      controller: _horaAgendadaController,
                                      keyboardType: TextInputType.datetime,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                      decoration: _decoracaoCampo(
                                        label: 'Hora',
                                        corDestaque: corDestaque,
                                        icone: Icons.access_time_outlined,
                                        suffixIcon: IconButton(
                                          tooltip: 'Escolher hora',
                                          icon: Icon(
                                            Icons.schedule,
                                            color: corDestaque,
                                          ),
                                          onPressed: _escolherHoraAgendamento,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Duração / validade do orçamento:',
                                style: TextStyle(
                                  color: corDestaque,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children:
                                    _duracoesOrcamentoPadrao.map((duracao) {
                                  final ativa = _duracaoOrcamentoController.text
                                          .trim()
                                          .toLowerCase() ==
                                      duracao.toLowerCase();
                                  return ChoiceChip(
                                    label: Text(duracao),
                                    selected: ativa,
                                    selectedColor: corDestaque,
                                    backgroundColor: _pretoCampo,
                                    labelStyle: TextStyle(
                                      color: ativa
                                          ? corSobreDestaque
                                          : Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                    onSelected: (_) {
                                      setState(() {
                                        _duracaoOrcamentoController.text =
                                            duracao;
                                      });
                                    },
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 10),
                              TextFormField(
                                controller: _duracaoOrcamentoController,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                                decoration: _decoracaoCampo(
                                  label:
                                      'Duração do orçamento (ex.: 7 dias, 15 dias)',
                                  corDestaque: corDestaque,
                                  icone: Icons.timer_outlined,
                                ),
                                onChanged: (_) => setState(() {}),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 6,
                                    child: TextFormField(
                                      controller: _veiculoController,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                      decoration: _decoracaoCampo(
                                        label: 'Veículo',
                                        corDestaque: corDestaque,
                                        icone: Icons.directions_car_outlined,
                                      ),
                                      validator: (v) =>
                                          (v == null || v.trim().isEmpty)
                                              ? 'Informe o veículo'
                                              : null,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    flex: 4,
                                    child: TextFormField(
                                      controller: _placaController,
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                      decoration: _decoracaoCampo(
                                        label: 'Placa',
                                        corDestaque: corDestaque,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_servicosProdutos.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                _buildSeletorServicosProdutos(corDestaque),
                              ],
                              const SizedBox(height: 14),
                              const Text(
                                'Etapa da OS:',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: _etapas.map((etapa) {
                                  final ativa = _etapaSelecionada == etapa;
                                  return ChoiceChip(
                                    label: Text(etapa),
                                    selected: ativa,
                                    selectedColor: corDestaque,
                                    backgroundColor: _pretoCampo,
                                    labelStyle: TextStyle(
                                      color: ativa
                                          ? corSobreDestaque
                                          : Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    onSelected: (_) => setState(
                                      () => _etapaSelecionada = etapa,
                                    ),
                                  );
                                }).toList(),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: TextFormField(
                                      controller: _subtotalController,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                      decoration: _decoracaoCampo(
                                        label: 'Subtotal (R\$)',
                                        corDestaque: corDestaque,
                                        icone: Icons.attach_money,
                                      ),
                                      onChanged: (_) => setState(() {}),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _descontoEntradaController,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                      decoration: _decoracaoCampo(
                                        label: _tipoDesconto == 'PERCENTUAL'
                                            ? 'Desconto (%)'
                                            : 'Desconto (R\$)',
                                        corDestaque: corDestaque,
                                        icone: Icons.discount_outlined,
                                      ),
                                      onChanged: (_) => setState(() {}),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              SegmentedButton<String>(
                                segments: const [
                                  ButtonSegment<String>(
                                    value: 'DINHEIRO',
                                    label: Text('Desconto R\$'),
                                  ),
                                  ButtonSegment<String>(
                                    value: 'PERCENTUAL',
                                    label: Text('Desconto %'),
                                  ),
                                ],
                                selected: {_tipoDesconto},
                                onSelectionChanged: (s) =>
                                    setState(() => _tipoDesconto = s.first),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      initialValue: _formaPagamentoSelecionada,
                                      isExpanded: true,
                                      dropdownColor: _pretoSuperficie,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                      decoration: _decoracaoCampo(
                                        label: 'Forma de pagamento',
                                        corDestaque: corDestaque,
                                        icone: Icons.payments_outlined,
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
                                          setState(
                                            () => _formaPagamentoSelecionada = v,
                                          );
                                        }
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _acrescimoPrazoController,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 14,
                                      ),
                                      decoration: _decoracaoCampo(
                                        label: 'Acréscimo (R\$)',
                                        corDestaque: corDestaque,
                                      ),
                                      onChanged: (_) => setState(() {}),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _observacoesController,
                                maxLines: 2,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                ),
                                decoration: _decoracaoCampo(
                                  label: 'Observações / Checklist',
                                  corDestaque: corDestaque,
                                  icone: Icons.notes_outlined,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Checklist fotográfico (incluído no PDF do orçamento):',
                                style: TextStyle(
                                  color: corDestaque,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _buildSecaoChecklistFotos(
                                titulo: 'Fotos Antes',
                                fotos: _fotosAntes,
                                isAntes: true,
                                corDestaque: corDestaque,
                              ),
                              const SizedBox(height: 10),
                              _buildSecaoChecklistFotos(
                                titulo: 'Fotos Depois',
                                fotos: _fotosDepois,
                                isAntes: false,
                                corDestaque: corDestaque,
                              ),
                              const SizedBox(height: 8),
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                activeThumbColor: corDestaque,
                                title: const Text(
                                  'Marcar como recebido no Financeiro',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                value: _recebidoNoFinanceiro,
                                onChanged: (v) =>
                                    setState(() => _recebidoNoFinanceiro = v),
                              ),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _pretoCampo,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: corDestaque.withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Text(
                                      'Total da OS:',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Text(
                                      _formatarMoeda(_valorTotalCalculado),
                                      style: TextStyle(
                                        color: corDestaque,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                height: 50,
                                child: FilledButton.icon(
                                  onPressed: _salvando ? null : _salvarOrdem,
                                  icon: const Icon(Icons.save_outlined),
                                  label: Text(
                                    estaEditando
                                        ? 'Atualizar OS'
                                        : 'Salvar Ordem de Serviço',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                              ),
                              if (estaEditando)
                                TextButton(
                                  onPressed: _limparFormulario,
                                  child: const Text('Cancelar edição'),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Ordens de Serviço Registradas',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_ordens.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: _pretoSuperficie,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: const Text(
                            'Nenhuma Ordem de Serviço cadastrada ainda.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white70),
                          ),
                        )
                      else
                        ..._ordens.map((os) {
                          final totalFotos =
                              os.fotosAntes.length + os.fotosDepois.length;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _pretoSuperficie,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: _osEmEdicaoId == os.id
                                    ? corDestaque
                                    : Colors.white12,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        os.clienteNome,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: corDestaque.withValues(
                                          alpha: 0.16,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        os.etapa,
                                        style: TextStyle(
                                          color: corDestaque,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${os.veiculoDescricao} ${os.placa.isNotEmpty ? '• ${os.placa}' : ''} • ${os.dataAgendamento} • ${os.formaPagamento}',
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      _formatarMoeda(os.valorTotal),
                                      style: TextStyle(
                                        color: corDestaque,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    Text(
                                      totalFotos > 0
                                          ? 'Fotos: $totalFotos (Antes: ${os.fotosAntes.length} / Depois: ${os.fotosDepois.length})'
                                          : 'Sem fotos',
                                      style: const TextStyle(
                                        color: Colors.white60,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                if (os.itensResumo.isNotEmpty ||
                                    os.checklistObs.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    [
                                      if (os.itensResumo.isNotEmpty)
                                        'Itens: ${os.itensResumo}',
                                      if (os.checklistObs.isNotEmpty)
                                        os.checklistObs,
                                    ].join(' • '),
                                    style: const TextStyle(
                                      color: Colors.white60,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    IconButton(
                                      tooltip: 'Visualizar Ordem de Serviço',
                                      icon: const Icon(
                                        Icons.visibility_outlined,
                                        color: Colors.white70,
                                        size: 20,
                                      ),
                                      onPressed: () =>
                                          _visualizarOrdemServico(os),
                                    ),
                                    IconButton(
                                      tooltip:
                                          'Gerar e compartilhar PDF do orçamento',
                                      icon: Icon(
                                        Icons.picture_as_pdf_outlined,
                                        color: corDestaque,
                                        size: 20,
                                      ),
                                      onPressed: () =>
                                          _gerarECompartilharPdfOrcamento(os),
                                    ),
                                    IconButton(
                                      tooltip: 'Editar',
                                      icon: const Icon(
                                        Icons.edit_outlined,
                                        color: Colors.white70,
                                        size: 20,
                                      ),
                                      onPressed: () => _prepararEdicao(os),
                                    ),
                                    IconButton(
                                      tooltip: 'Excluir',
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        color: Colors.redAccent,
                                        size: 20,
                                      ),
                                      onPressed: () => _excluirOrdem(os),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
