import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../database/database_helper.dart';
import 'configuracoes_estetica_screen.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  static const Color _pretoSuperficie = Color(0xFF1A1A1E);
  static const Color _pretoCampo = Color(0xFF121215);

  Color get _corDestaque => Theme.of(context).colorScheme.primary;
  Color get _corSobreDestaque => Theme.of(context).colorScheme.onPrimary;

  bool _carregando = true;
  bool _processando = false;

  int _totalClientes = 0;
  int _totalItens = 0;
  int _totalOrdens = 0;
  String? _ultimoBackupCaminho;
  String? _ultimoBackupData;

  @override
  void initState() {
    super.initState();
    _carregarEstatisticas();
  }

  Future<void> _carregarEstatisticas() async {
    setState(() => _carregando = true);
    try {
      final clientes = await DatabaseHelper.instance.listarClientes();
      final itens = await DatabaseHelper.instance.listarServicosProdutos();
      final ordens = await DatabaseHelper.instance.listarOrdensServico();

      if (!mounted) return;
      setState(() {
        _totalClientes = clientes.length;
        _totalItens = itens.length;
        _totalOrdens = ordens.length;
        _carregando = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _carregando = false);
    }
  }

  String _formatarDataHoraArquivo() {
    final agora = DateTime.now();
    final ano = agora.year.toString();
    final mes = agora.month.toString().padLeft(2, '0');
    final dia = agora.day.toString().padLeft(2, '0');
    final hora = agora.hour.toString().padLeft(2, '0');
    final min = agora.minute.toString().padLeft(2, '0');
    return '$ano-$mes-${dia}_$hora-$min';
  }

  Future<void> _exportarBackup() async {
    if (_processando) return;
    setState(() => _processando = true);

    try {
      final clientes = await DatabaseHelper.instance.listarClientes();
      final itens = await DatabaseHelper.instance.listarServicosProdutos();
      final ordens = await DatabaseHelper.instance.listarOrdensServico();
      final estetica = await DadosEstetica.carregar();

      final payload = <String, dynamic>{
        'app': 'parqzlab',
        'versaoBackup': 1,
        'geradoEm': DateTime.now().toIso8601String(),
        'estetica': {
          'nomeEstetica': estetica.nomeEstetica,
          'documento': estetica.documento,
          'telefone': estetica.telefone,
          'endereco': estetica.endereco,
          'logoPath': estetica.logoPath,
        },
        'clientes': clientes
            .map(
              (c) => {
                'id': c.id,
                'tipoPessoa': c.tipoPessoa,
                'nomeOuRazao': c.nomeOuRazao,
                'documento': c.documento,
                'telefoneWhatsapp': c.telefoneWhatsapp,
                'cep': c.cep,
                'logradouro': c.logradouro,
                'numero': c.numero,
                'complemento': c.complemento,
                'bairro': c.bairro,
                'cidade': c.cidade,
                'uf': c.uf,
                'montadora': c.montadora,
                'modelo': c.modelo,
                'cor': c.cor,
                'ano': c.ano,
                'placa': c.placa,
              },
            )
            .toList(),
        'servicosProdutos': itens
            .map(
              (i) => {
                'id': i.id,
                'tipo': i.tipo,
                'nome': i.nome,
                'categoria': i.categoria,
                'valor': i.valor,
                'quantidadeEstoque': i.quantidadeEstoque,
              },
            )
            .toList(),
        'ordensServico': ordens
            .map(
              (o) => {
                'id': o.id,
                'clienteNome': o.clienteNome,
                'clienteTelefone': o.clienteTelefone,
                'veiculoDescricao': o.veiculoDescricao,
                'placa': o.placa,
                'dataAgendamento': o.dataAgendamento,
                'itensResumo': o.itensResumo,
                'subtotal': o.subtotal,
                'tipoDesconto': o.tipoDesconto,
                'valorDescontoEntrada': o.valorDescontoEntrada,
                'descontoCalculado': o.descontoCalculado,
                'formaPagamento': o.formaPagamento,
                'acrescimoPrazo': o.acrescimoPrazo,
                'valorTotal': o.valorTotal,
                'etapa': o.etapa,
                'checklistObs': o.checklistObs,
                'fotosAntes': o.fotosAntes,
                'fotosDepois': o.fotosDepois,
                'dataCriacao': o.dataCriacao,
                'recebidoNoFinanceiro': o.recebidoNoFinanceiro,
              },
            )
            .toList(),
      };

      final dir = await getApplicationDocumentsDirectory();
      final nomeArquivo = 'parqzlab_backup_${_formatarDataHoraArquivo()}.json';
      final arquivo = File('${dir.path}/$nomeArquivo');
      await arquivo.writeAsString(
        const JsonEncoder.withIndent('  ').convert(payload),
        flush: true,
      );

      if (!mounted) return;
      setState(() {
        _ultimoBackupCaminho = arquivo.path;
        _ultimoBackupData = DateTime.now().toString().substring(0, 16);
      });

      await Share.shareXFiles(
        [XFile(arquivo.path, mimeType: 'application/json')],
        text: 'Backup parqzlab — Clientes: $_totalClientes, Itens: $_totalItens, OS: $_totalOrdens',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup gerado com sucesso!')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível gerar o backup.')),
      );
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  Future<void> _restaurarUltimoBackupLocal() async {
    final caminho = _ultimoBackupCaminho;
    if (caminho == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gere um backup primeiro ou selecione um ficheiro de backup.'),
        ),
      );
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: _pretoSuperficie,
        title: const Text(
          'Restaurar backup',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'Os dados do backup selecionado serão importados para a aplicação. Deseja continuar?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restaurar'),
          ),
        ],
      ),
    );

    if (confirmar != true || !mounted) return;

    setState(() => _processando = true);
    try {
      final file = File(caminho);
      if (!await file.exists()) {
        throw Exception('Ficheiro não encontrado');
      }

      final conteudo = await file.readAsString();
      final dados = jsonDecode(conteudo) as Map<String, dynamic>;
      if (dados['app'] != 'parqzlab') {
        throw Exception('Formato de backup inválido');
      }

      final clientesRaw = (dados['clientes'] as List<dynamic>? ?? []);
      for (final raw in clientesRaw) {
        final m = raw as Map<String, dynamic>;
        final cliente = ClienteCadastro(
          tipoPessoa: (m['tipoPessoa'] as String?) ?? 'PF',
          nomeOuRazao: (m['nomeOuRazao'] as String?) ?? '',
          documento: (m['documento'] as String?) ?? '',
          telefoneWhatsapp: (m['telefoneWhatsapp'] as String?) ?? '',
          cep: (m['cep'] as String?) ?? '',
          logradouro: (m['logradouro'] as String?) ?? '',
          numero: (m['numero'] as String?) ?? '',
          complemento: (m['complemento'] as String?) ?? '',
          bairro: (m['bairro'] as String?) ?? '',
          cidade: (m['cidade'] as String?) ?? '',
          uf: (m['uf'] as String?) ?? '',
          montadora: (m['montadora'] as String?) ?? '',
          modelo: (m['modelo'] as String?) ?? '',
          cor: (m['cor'] as String?) ?? '',
          ano: (m['ano'] as String?) ?? '',
          placa: (m['placa'] as String?) ?? '',
        );
        if (cliente.nomeOuRazao.trim().isNotEmpty) {
          await DatabaseHelper.instance.inserirCliente(cliente);
        }
      }

      final itensRaw = (dados['servicosProdutos'] as List<dynamic>? ?? []);
      for (final raw in itensRaw) {
        final m = raw as Map<String, dynamic>;
        final item = ServicoProduto(
          tipo: (m['tipo'] as String?) ?? 'SERVICO',
          nome: (m['nome'] as String?) ?? '',
          categoria: (m['categoria'] as String?) ?? '',
          valor: ((m['valor'] as num?) ?? 0).toDouble(),
          quantidadeEstoque: ((m['quantidadeEstoque'] as num?) ?? 0).toInt(),
        );
        if (item.nome.trim().isNotEmpty) {
          await DatabaseHelper.instance.inserirServicoProduto(item);
        }
      }

      final ordensRaw = (dados['ordensServico'] as List<dynamic>? ?? []);
      for (final raw in ordensRaw) {
        final m = raw as Map<String, dynamic>;
        final os = OrdemServico(
          clienteNome: (m['clienteNome'] as String?) ?? '',
          clienteTelefone: (m['clienteTelefone'] as String?) ?? '',
          veiculoDescricao: (m['veiculoDescricao'] as String?) ?? '',
          placa: (m['placa'] as String?) ?? '',
          dataAgendamento: (m['dataAgendamento'] as String?) ?? '',
          itensResumo: (m['itensResumo'] as String?) ?? '',
          subtotal: ((m['subtotal'] as num?) ?? 0).toDouble(),
          tipoDesconto: (m['tipoDesconto'] as String?) ?? 'DINHEIRO',
          valorDescontoEntrada:
              ((m['valorDescontoEntrada'] as num?) ?? 0).toDouble(),
          descontoCalculado: ((m['descontoCalculado'] as num?) ?? 0).toDouble(),
          formaPagamento: (m['formaPagamento'] as String?) ?? 'PIX',
          acrescimoPrazo: ((m['acrescimoPrazo'] as num?) ?? 0).toDouble(),
          valorTotal: ((m['valorTotal'] as num?) ?? 0).toDouble(),
          etapa: (m['etapa'] as String?) ?? 'Orçamento',
          checklistObs: (m['checklistObs'] as String?) ?? '',
          fotosAntes: ((m['fotosAntes'] as List<dynamic>?) ?? [])
              .map((e) => e.toString())
              .toList(),
          fotosDepois: ((m['fotosDepois'] as List<dynamic>?) ?? [])
              .map((e) => e.toString())
              .toList(),
          dataCriacao: (m['dataCriacao'] as String?) ?? '',
          recebidoNoFinanceiro: (m['recebidoNoFinanceiro'] as bool?) ?? false,
        );
        if (os.clienteNome.trim().isNotEmpty) {
          await DatabaseHelper.instance.inserirOrdemServico(os);
        }
      }

      await _carregarEstatisticas();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restaurado com sucesso!')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível restaurar o backup selecionado.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  Widget _buildCardResumo(String titulo, int valor, IconData icone, Color cor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: _pretoCampo,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          children: [
            Icon(icone, color: cor, size: 22),
            const SizedBox(height: 6),
            Text(
              valor.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white60, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = _corDestaque;
    final corSobreDestaque = _corSobreDestaque;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Backup e Restauração'),
      ),
      body: SafeArea(
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Text(
                            'Resumo dos Dados Locais',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Exporte uma cópia de segurança para guardar na nuvem, WhatsApp ou computador.',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              _buildCardResumo(
                                'Clientes',
                                _totalClientes,
                                Icons.people_outline,
                                corDestaque,
                              ),
                              const SizedBox(width: 10),
                              _buildCardResumo(
                                'Itens',
                                _totalItens,
                                Icons.inventory_2_outlined,
                                corDestaque,
                              ),
                              const SizedBox(width: 10),
                              _buildCardResumo(
                                'Ordens OS',
                                _totalOrdens,
                                Icons.assignment_outlined,
                                corDestaque,
                              ),
                            ],
                          ),
                          if (_ultimoBackupData != null) ...[
                            const SizedBox(height: 14),
                            Text(
                              'Último backup gerado: $_ultimoBackupData',
                              style: TextStyle(
                                color: corDestaque,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 50,
                            child: FilledButton.icon(
                              onPressed: _processando ? null : _exportarBackup,
                              icon: _processando
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: corSobreDestaque,
                                      ),
                                    )
                                  : const Icon(Icons.cloud_upload_outlined),
                              label: const Text(
                                'Exportar e Compartilhar Backup',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: _processando
                                  ? null
                                  : _restaurarUltimoBackupLocal,
                              icon: Icon(
                                Icons.restore_outlined,
                                color: corDestaque,
                              ),
                              label: const Text('Restaurar Último Backup'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}