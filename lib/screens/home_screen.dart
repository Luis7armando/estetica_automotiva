import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import 'login_screen.dart';
import 'usuarios_screen.dart';
import 'cadastro_cliente_screen.dart';
import 'cadastro_servico_screen.dart';
import 'ordem_servico_screen.dart';
import 'financeiro_screen.dart';
import 'configuracoes_estetica_screen.dart';
import 'reativacao_clientes_screen.dart';
import 'backup_screen.dart';

class HomeScreen extends StatefulWidget {
  final Usuario usuario;

  const HomeScreen({
    super.key,
    required this.usuario,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const Color _pretoSuperficie = Color(0xFF1A1A1E);
  static const String _caminhoLogo = 'assets/images/logo.png';

  Color get _corDestaque => Theme.of(context).colorScheme.primary;

  bool _carregandoResumo = true;
  ResumoDashboard _resumo = const ResumoDashboard(
    totalDespesas: 0.0,
    totalReceitas: 0.0,
    totalAgendamentos: 0,
    totalOrdensServico: 0,
    previstoEmCaixa: 0.0,
  );

  @override
  void initState() {
    super.initState();
    _carregarIndicadores();
  }

  Future<void> _carregarIndicadores() async {
    setState(() => _carregandoResumo = true);

    final resumo = await DatabaseHelper.instance.calcularResumoDashboard();

    if (!mounted) return;
    setState(() {
      _resumo = resumo;
      _carregandoResumo = false;
    });
  }

  Future<void> _abrirModulo(Widget tela) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => tela),
    );
    if (!mounted) return;
    await _carregarIndicadores();
  }

  void _sairParaLogin() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  String _formatarMoeda(double valor) {
    return 'R\$ ${valor.toStringAsFixed(2).replaceAll('.', ',')}';
  }

  Widget _buildMiniLogo() {
    final corDestaque = _corDestaque;
    return Container(
      width: 48,
      height: 48,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: _pretoSuperficie,
        shape: BoxShape.circle,
        border: Border.all(color: corDestaque, width: 1.8),
      ),
      child: ClipOval(
        child: Image.asset(
          _caminhoLogo,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) {
            return Icon(
              Icons.auto_awesome,
              size: 24,
              color: corDestaque,
            );
          },
        ),
      ),
    );
  }

  Widget _buildCardResumo({
    required String titulo,
    String? subtitulo,
    required String valor,
    required IconData icone,
    Color? corValor,
    bool destaqueBorda = false,
  }) {
    final corDestaque = _corDestaque;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _pretoSuperficie,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: destaqueBorda
              ? corDestaque.withValues(alpha: 0.65)
              : Colors.white12,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  titulo,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(icone, color: corDestaque, size: 19),
            ],
          ),
          if (subtitulo != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitulo,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            valor,
            style: TextStyle(
              color: corValor ?? Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDashboardTempoReal() {
    final corCaixa = _resumo.previstoEmCaixa >= 0
        ? const Color(0xFF4CAF50)
        : const Color(0xFFFF5252);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _buildCardResumo(
                titulo: 'Despesas',
                subtitulo: 'Total gasto até agora',
                valor: _formatarMoeda(_resumo.totalDespesas),
                icone: Icons.trending_down,
                corValor: const Color(0xFFFF5252),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildCardResumo(
                titulo: 'Receitas',
                subtitulo: 'Entradas realizadas',
                valor: _formatarMoeda(_resumo.totalReceitas),
                icone: Icons.trending_up,
                corValor: const Color(0xFF4CAF50),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildCardResumo(
                titulo: 'Agendamentos',
                valor: '${_resumo.totalAgendamentos}',
                icone: Icons.calendar_today_outlined,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildCardResumo(
                titulo: 'Ordem de Serviço',
                valor: '${_resumo.totalOrdensServico}',
                icone: Icons.assignment_outlined,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildCardResumo(
          titulo: 'Previsto em Caixa',
          subtitulo: 'Saldo realizado + entradas previstas',
          valor: _formatarMoeda(_resumo.previstoEmCaixa),
          icone: Icons.account_balance_wallet_outlined,
          corValor: corCaixa,
          destaqueBorda: true,
        ),
      ],
    );
  }

  Widget _buildAtalhoModulo({
    required String titulo,
    required String subtitulo,
    required IconData icone,
    required VoidCallback onTap,
  }) {
    final corDestaque = _corDestaque;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _pretoSuperficie,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: corDestaque.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: corDestaque.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icone, color: corDestaque),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitulo,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white54),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = _corDestaque;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          color: corDestaque,
          onRefresh: _carregarIndicadores,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _buildMiniLogo(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'parqzlab',
                            style: TextStyle(
                              color: corDestaque,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.5,
                            ),
                          ),
                          Text(
                            'Olá, ${widget.usuario.nome}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _sairParaLogin,
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Sair'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Dashboard em Tempo Real',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Atualizar indicadores',
                      onPressed: _carregarIndicadores,
                      icon: Icon(Icons.refresh, color: corDestaque, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_carregandoResumo)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else
                  _buildDashboardTempoReal(),
                const SizedBox(height: 28),
                const Text(
                  'Módulos do Sistema',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                _buildAtalhoModulo(
                  titulo: 'Usuários',
                  subtitulo:
                      'Gerenciar contas e perguntas de recuperação de senha',
                  icone: Icons.manage_accounts_outlined,
                  onTap: () => _abrirModulo(const UsuariosScreen()),
                ),
                const SizedBox(height: 12),
                _buildAtalhoModulo(
                  titulo: 'Cadastro de Cliente',
                  subtitulo: 'Gerenciar clientes e veículos',
                  icone: Icons.person_add_alt_1_outlined,
                  onTap: () => _abrirModulo(const CadastroClienteScreen()),
                ),
                const SizedBox(height: 12),
                _buildAtalhoModulo(
                  titulo: 'Serviços e Produtos',
                  subtitulo: 'Valores, estoque, editar e excluir',
                  icone: Icons.build_circle_outlined,
                  onTap: () => _abrirModulo(const CadastroServicoScreen()),
                ),
                const SizedBox(height: 12),
                _buildAtalhoModulo(
                  titulo: 'Ordem de Serviço',
                  subtitulo: 'Etapas, checklist de fotos, desconto e PDF',
                  icone: Icons.assignment_outlined,
                  onTap: () => _abrirModulo(const OrdemServicoScreen()),
                ),
                const SizedBox(height: 12),
                _buildAtalhoModulo(
                  titulo: 'Financeiro',
                  subtitulo:
                      'Receitas manuais, despesas, total gasto e formas de pagamento',
                  icone: Icons.account_balance_wallet_outlined,
                  onTap: () => _abrirModulo(const FinanceiroScreen()),
                ),
                const SizedBox(height: 12),
                _buildAtalhoModulo(
                  titulo: 'Retenção de Clientes (+15 Dias)',
                  subtitulo:
                      'Selecionar clientes inativos e enviar convite (1 - Sim / 2 - Não)',
                  icone: Icons.mark_chat_unread_outlined,
                  onTap: () => _abrirModulo(const ReativacaoClientesScreen()),
                ),
                const SizedBox(height: 12),
                _buildAtalhoModulo(
                  titulo: 'Backup e Restauração',
                  subtitulo:
                      'Exportar, compartilhar e restaurar cópia de segurança',
                  icone: Icons.cloud_upload_outlined,
                  onTap: () => _abrirModulo(const BackupScreen()),
                ),
                const SizedBox(height: 12),
                _buildAtalhoModulo(
                  titulo: 'Configuração do Sistema',
                  subtitulo:
                      'Dados da estética, logomarca e informações do PDF',
                  icone: Icons.settings_outlined,
                  onTap: () =>
                      _abrirModulo(const ConfiguracoesEsteticaScreen()),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}