import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../database/database_helper.dart';

class ReativacaoClientesScreen extends StatefulWidget {
  const ReativacaoClientesScreen({super.key});

  @override
  State<ReativacaoClientesScreen> createState() =>
      _ReativacaoClientesScreenState();
}

class _ReativacaoClientesScreenState extends State<ReativacaoClientesScreen> {
  static const Color _pretoSuperficie = Color(0xFF1A1A1E);
  static const int _diasLimiteInatividade = 15;

  Color get _corDestaque => Theme.of(context).colorScheme.primary;

  bool _carregando = true;
  List<ClienteCadastro> _clientes = [];
  List<OrdemServico> _ordens = [];
  final Set<int> _selecionadosIds = <int>{};
  String _respostaConvite = '1 - Sim';

  @override
  void initState() {
    super.initState();
    _carregarDados();
  }

  Future<void> _carregarDados() async {
    setState(() => _carregando = true);
    final clientes = await DatabaseHelper.instance.listarClientes();
    final ordens = await DatabaseHelper.instance.listarOrdensServico();

    if (!mounted) return;
    setState(() {
      _clientes = clientes;
      _ordens = ordens;
      _carregando = false;
    });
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

  String _formatarData(DateTime data) {
    final dia = data.day.toString().padLeft(2, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final ano = data.year.toString();
    return '$dia/$mes/$ano';
  }

  String _normalizarPlaca(String placa) {
    return placa.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toLowerCase();
  }

  bool _mesmoCliente(ClienteCadastro cliente, OrdemServico os) {
    final nomeCliente = cliente.nomeOuRazao.trim().toLowerCase();
    final nomeOs = os.clienteNome.trim().toLowerCase();
    if (nomeCliente.isNotEmpty && nomeCliente == nomeOs) {
      return true;
    }
    final placaCliente = _normalizarPlaca(cliente.placa);
    final placaOs = _normalizarPlaca(os.placa);
    return placaCliente.isNotEmpty && placaCliente == placaOs;
  }

  DateTime? _dataUltimaOs(ClienteCadastro cliente) {
    DateTime? maisRecente;
    for (final os in _ordens) {
      if (!_mesmoCliente(cliente, os)) continue;
      final rawData =
          os.dataAgendamento.trim().isNotEmpty ? os.dataAgendamento : os.dataCriacao;
      final dataOs = _parseData(rawData);
      if (dataOs == null) continue;
      final normalizada = DateTime(dataOs.year, dataOs.month, dataOs.day);
      if (maisRecente == null || normalizada.isAfter(maisRecente)) {
        maisRecente = normalizada;
      }
    }
    return maisRecente;
  }

  int? _diasDesdeUltimaVisita(ClienteCadastro cliente) {
    final ultima = _dataUltimaOs(cliente);
    if (ultima == null) return null;
    final agora = DateTime.now();
    final hoje = DateTime(agora.year, agora.month, agora.day);
    return hoje.difference(ultima).inDays;
  }

  String _ultimoAtendimentoTexto(ClienteCadastro cliente) {
    final ultima = _dataUltimaOs(cliente);
    if (ultima == null) return 'Sem OS registrada';
    return 'Última OS: ${_formatarData(ultima)}';
  }

  List<ClienteCadastro> get _clientesInativos {
    return _clientes.where((c) {
      final dias = _diasDesdeUltimaVisita(c);
      return dias == null || dias >= _diasLimiteInatividade;
    }).toList();
  }

  void _alternarSelecao(ClienteCadastro cliente) {
    final id = cliente.id;
    if (id == null) return;
    setState(() {
      if (_selecionadosIds.contains(id)) {
        _selecionadosIds.remove(id);
      } else {
        _selecionadosIds.add(id);
      }
    });
  }

  void _selecionarTodosInativos() {
    final ids = _clientesInativos
        .map((c) => c.id)
        .whereType<int>()
        .toList();
    setState(() {
      if (_selecionadosIds.length == ids.length && ids.isNotEmpty) {
        _selecionadosIds.clear();
      } else {
        _selecionadosIds
          ..clear()
          ..addAll(ids);
      }
    });
  }

  String _montarMensagemConvite(ClienteCadastro cliente) {
    final veiculo = [
      if (cliente.montadora.trim().isNotEmpty) cliente.montadora.trim(),
      if (cliente.modelo.trim().isNotEmpty) cliente.modelo.trim(),
    ].join(' ');
    final veiculoInfo = veiculo.isNotEmpty ? ' para o seu $veiculo' : '';

    return 'Olá ${cliente.nomeOuRazao.trim()}! Sentimos sua falta por aqui na estética$veiculoInfo. '
        'Já faz mais de $_diasLimiteInatividade dias desde o seu último cuidado e preparamos uma condição especial de retorno.\n\n'
        'Deseja agendar ou receber nossa proposta?\n'
        '1 - Sim\n'
        '2 - Não\n\n'
        'Resposta selecionada: $_respostaConvite';
  }

  String _limparTelefone(String telefone) {
    var digitos = telefone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitos.length == 10 || digitos.length == 11) {
      digitos = '55$digitos';
    }
    return digitos;
  }

  Future<void> _enviarConviteWhatsApp(ClienteCadastro cliente) async {
    final telefoneLimpo = _limparTelefone(cliente.telefoneWhatsapp);
    if (telefoneLimpo.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Cliente "${cliente.nomeOuRazao}" não possui telefone válido.',
          ),
        ),
      );
      return;
    }

    final mensagem = Uri.encodeComponent(_montarMensagemConvite(cliente));
    final uri = Uri.parse('https://wa.me/$telefoneLimpo?text=$mensagem');

    final abriu = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abriu && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível abrir o WhatsApp neste dispositivo.'),
        ),
      );
    }
  }

  Future<void> _enviarParaSelecionados() async {
    final selecionados = _clientesInativos
        .where((c) => c.id != null && _selecionadosIds.contains(c.id))
        .toList();

    if (selecionados.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Selecione pelo menos um cliente inativo (+15 dias).'),
        ),
      );
      return;
    }

    if (selecionados.length == 1) {
      await _enviarConviteWhatsApp(selecionados.first);
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _pretoSuperficie,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Enviar Convites (${selecionados.length} selecionados)',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Toque em cada cliente para abrir o WhatsApp com o convite (1 - Sim / 2 - Não):',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: selecionados.length,
                    separatorBuilder: (_, _) =>
                        const Divider(color: Colors.white12),
                    itemBuilder: (_, i) {
                      final c = selecionados[i];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          c.nomeOuRazao,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          c.telefoneWhatsapp,
                          style: const TextStyle(color: Colors.white60),
                        ),
                        trailing: FilledButton.icon(
                          onPressed: () => _enviarConviteWhatsApp(c),
                          icon: const Icon(Icons.send, size: 16),
                          label: const Text('Enviar'),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = _corDestaque;
    final inativos = _clientesInativos;
    final todosSelecionados =
        inativos.isNotEmpty && _selecionadosIds.length == inativos.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Retenção de Clientes (+15 Dias)'),
        actions: [
          if (inativos.isNotEmpty)
            TextButton(
              onPressed: _selecionarTodosInativos,
              child: Text(todosSelecionados ? 'Limpar' : 'Todos'),
            ),
        ],
      ),
      bottomNavigationBar: inativos.isEmpty
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                decoration: const BoxDecoration(
                  color: _pretoSuperficie,
                  border: Border(top: BorderSide(color: Colors.white12)),
                ),
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    onPressed: _enviarParaSelecionados,
                    icon: const Icon(Icons.mark_chat_unread_outlined),
                    label: Text(
                      'Enviar Convite (${_selecionadosIds.length} selecionado(s))',
                    ),
                  ),
                ),
              ),
            ),
      body: SafeArea(
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                color: corDestaque,
                onRefresh: _carregarDados,
                child: ListView(
                  padding: const EdgeInsets.all(18),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _pretoSuperficie,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: corDestaque.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Opção padrão do convite:',
                            style: TextStyle(
                              color: corDestaque,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment<String>(
                                value: '1 - Sim',
                                label: Text('1 - Sim'),
                              ),
                              ButtonSegment<String>(
                                value: '2 - Não',
                                label: Text('2 - Não'),
                              ),
                            ],
                            selected: {_respostaConvite},
                            onSelectionChanged: (nova) {
                              setState(() => _respostaConvite = nova.first);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (inativos.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: _pretoSuperficie,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: const Text(
                          'Nenhum cliente com mais de 15 dias sem atendimento no momento.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.white70),
                        ),
                      )
                    else
                      ...inativos.map((cliente) {
                        final id = cliente.id;
                        final selecionada =
                            id != null && _selecionadosIds.contains(id);
                        final dias = _diasDesdeUltimaVisita(cliente);
                        final statusDias = dias == null
                            ? 'Sem OS há +15 dias'
                            : '$dias dias sem retorno';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          decoration: BoxDecoration(
                            color: _pretoSuperficie,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selecionada ? corDestaque : Colors.white12,
                            ),
                          ),
                          child: ListTile(
                            onTap: () => _alternarSelecao(cliente),
                            leading: Checkbox(
                              value: selecionada,
                              activeColor: corDestaque,
                              checkColor: Colors.black,
                              onChanged: (_) => _alternarSelecao(cliente),
                            ),
                            title: Text(
                              cliente.nomeOuRazao,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            subtitle: Text(
                              '${_ultimoAtendimentoTexto(cliente)} • $statusDias',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                            trailing: IconButton(
                              tooltip: 'Enviar convite via WhatsApp',
                              icon: Icon(Icons.send_outlined, color: corDestaque),
                              onPressed: () => _enviarConviteWhatsApp(cliente),
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              ),
      ),
    );
  }
}
