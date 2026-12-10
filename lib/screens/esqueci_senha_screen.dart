import 'dart:async';
import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class EsqueciSenhaScreen extends StatefulWidget {
  const EsqueciSenhaScreen({super.key});

  @override
  State<EsqueciSenhaScreen> createState() => _EsqueciSenhaScreenState();
}

class _EsqueciSenhaScreenState extends State<EsqueciSenhaScreen> {
  static const Color _pretoSuperficie = Color(0xFF1A1A1E);
  static const int _maxTentativas = 3;
  static const int _duracaoBloqueioSegundos = 60;

  Color get _corDestaque => Theme.of(context).colorScheme.primary;

  final _emailController = TextEditingController();
  final _dataNascimentoController = TextEditingController();
  final _comidaFavoritaController = TextEditingController();
  final _personagemFavoritoController = TextEditingController();
  final _novaSenhaController = TextEditingController();
  final _confirmarSenhaController = TextEditingController();

  Timer? _timerBloqueio;
  int _segundosRestantesBloqueio = 0;

  bool _verificandoEmail = false;
  bool _validandoRespostas = false;
  bool _salvandoSenha = false;

  bool _ocultarNovaSenha = true;
  bool _ocultarConfirmarSenha = true;

  Usuario? _usuarioEncontrado;
  bool _perguntasAprovadas = false;
  int _tentativasRestantes = _maxTentativas;

  String? _mensagemFeedback;
  bool _feedbackErro = false;

  bool get _bloqueadoTemporariamente => _segundosRestantesBloqueio > 0;

  @override
  void dispose() {
    _timerBloqueio?.cancel();
    _emailController.dispose();
    _dataNascimentoController.dispose();
    _comidaFavoritaController.dispose();
    _personagemFavoritoController.dispose();
    _novaSenhaController.dispose();
    _confirmarSenhaController.dispose();
    super.dispose();
  }

  String _normalizar(String texto) {
    return texto.trim().toLowerCase();
  }

  String _formatarTempo(int totalSegundos) {
    final minutos = (totalSegundos ~/ 60).toString().padLeft(2, '0');
    final segundos = (totalSegundos % 60).toString().padLeft(2, '0');
    return '$minutos:$segundos';
  }

  void _pararTimerBloqueio() {
    _timerBloqueio?.cancel();
    _timerBloqueio = null;
    _segundosRestantesBloqueio = 0;
  }

  void _iniciarBloqueioUmMinuto() {
    _pararTimerBloqueio();
    setState(() {
      _segundosRestantesBloqueio = _duracaoBloqueioSegundos;
      _feedbackErro = true;
      _mensagemFeedback =
          'Você errou as $_maxTentativas tentativas. Aguarde ${_formatarTempo(_segundosRestantesBloqueio)} para tentar novamente.';
    });

    _timerBloqueio = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_segundosRestantesBloqueio <= 1) {
        timer.cancel();
        _timerBloqueio = null;
        setState(() {
          _segundosRestantesBloqueio = 0;
          _tentativasRestantes = _maxTentativas;
          _feedbackErro = false;
          _mensagemFeedback =
              'Tempo encerrado! Você tem $_maxTentativas novas tentativas para responder às 3 perguntas.';
        });
      } else {
        setState(() {
          _segundosRestantesBloqueio -= 1;
          _feedbackErro = true;
          _mensagemFeedback =
              'Você errou as $_maxTentativas tentativas. Aguarde ${_formatarTempo(_segundosRestantesBloqueio)} para tentar novamente.';
        });
      }
    });
  }

  void _limparMensagens() {
    if (_mensagemFeedback != null && !_bloqueadoTemporariamente) {
      setState(() => _mensagemFeedback = null);
    }
  }

  void _trocarEmail() {
    FocusManager.instance.primaryFocus?.unfocus();
    _pararTimerBloqueio();
    setState(() {
      _usuarioEncontrado = null;
      _perguntasAprovadas = false;
      _tentativasRestantes = _maxTentativas;
      _dataNascimentoController.clear();
      _comidaFavoritaController.clear();
      _personagemFavoritoController.clear();
      _novaSenhaController.clear();
      _confirmarSenhaController.clear();
      _mensagemFeedback = null;
      _feedbackErro = false;
    });
  }

  Future<void> _verificarEmail() async {
    if (_verificandoEmail) return;

    final email = _normalizar(_emailController.text);
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      setState(() {
        _usuarioEncontrado = null;
        _perguntasAprovadas = false;
        _tentativasRestantes = _maxTentativas;
        _feedbackErro = true;
        _mensagemFeedback = 'Digite um e-mail válido.';
      });
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    _pararTimerBloqueio();
    setState(() {
      _verificandoEmail = true;
      _mensagemFeedback = null;
      _feedbackErro = false;
    });

    try {
      final usuario = await DatabaseHelper.instance.buscarPorEmail(email);
      if (!mounted) return;

      if (usuario == null) {
        setState(() {
          _usuarioEncontrado = null;
          _perguntasAprovadas = false;
          _tentativasRestantes = _maxTentativas;
          _feedbackErro = true;
          _mensagemFeedback = 'e-mail e usuario não cadastrado';
        });
        return;
      }

      final temPerguntas = usuario.dataNascimento.trim().isNotEmpty &&
          usuario.comidaFavorita.trim().isNotEmpty &&
          usuario.personagemFavorito.trim().isNotEmpty;

      if (!temPerguntas) {
        setState(() {
          _usuarioEncontrado = null;
          _perguntasAprovadas = false;
          _tentativasRestantes = _maxTentativas;
          _feedbackErro = true;
          _mensagemFeedback =
              'Este usuário ainda não possui as 3 perguntas cadastradas. Preencha no cadastro de usuários.';
        });
        return;
      }

      setState(() {
        _usuarioEncontrado = usuario;
        _perguntasAprovadas = false;
        _tentativasRestantes = _maxTentativas;
        _feedbackErro = false;
        _mensagemFeedback =
            'E-mail localizado (${usuario.nome}). Você tem $_maxTentativas tentativas para responder às 3 perguntas.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _usuarioEncontrado = null;
        _perguntasAprovadas = false;
        _feedbackErro = true;
        _mensagemFeedback = 'Erro ao consultar o e-mail no banco de dados.';
      });
    } finally {
      if (mounted) {
        setState(() => _verificandoEmail = false);
      }
    }
  }

  void _validarRespostas() {
    if (_validandoRespostas ||
        _usuarioEncontrado == null ||
        _bloqueadoTemporariamente) {
      return;
    }

    final nascDigitado = _normalizar(_dataNascimentoController.text);
    final comidaDigitada = _normalizar(_comidaFavoritaController.text);
    final personagemDigitado = _normalizar(_personagemFavoritoController.text);

    if (nascDigitado.isEmpty ||
        comidaDigitada.isEmpty ||
        personagemDigitado.isEmpty) {
      setState(() {
        _perguntasAprovadas = false;
        _feedbackErro = true;
        _mensagemFeedback = 'Preencha as 3 respostas para continuar.';
      });
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _validandoRespostas = true);

    final usuario = _usuarioEncontrado!;
    final acertouTudo = nascDigitado == _normalizar(usuario.dataNascimento) &&
        comidaDigitada == _normalizar(usuario.comidaFavorita) &&
        personagemDigitado == _normalizar(usuario.personagemFavorito);

    if (acertouTudo) {
      _pararTimerBloqueio();
      setState(() {
        _validandoRespostas = false;
        _perguntasAprovadas = true;
        _feedbackErro = false;
        _mensagemFeedback =
            'Respostas confirmadas! Agora informe e salve sua nova senha.';
      });
      return;
    }

    final novasTentativas = _tentativasRestantes - 1;
    setState(() {
      _validandoRespostas = false;
      _perguntasAprovadas = false;
      _tentativasRestantes = novasTentativas < 0 ? 0 : novasTentativas;
    });

    if (_tentativasRestantes <= 0) {
      _iniciarBloqueioUmMinuto();
    } else {
      final sufixo = _tentativasRestantes == 1 ? 'tentativa' : 'tentativas';
      setState(() {
        _feedbackErro = true;
        _mensagemFeedback =
            'Respostas incorretas. Você ainda tem $_tentativasRestantes $sufixo.';
      });
    }
  }

  Future<void> _salvarNovaSenha() async {
    if (_salvandoSenha || _usuarioEncontrado == null || !_perguntasAprovadas) {
      return;
    }

    final email = _normalizar(_usuarioEncontrado!.email);
    final novaSenha = _novaSenhaController.text;
    final confirmarSenha = _confirmarSenhaController.text;

    if (novaSenha.trim().length < 4) {
      setState(() {
        _feedbackErro = true;
        _mensagemFeedback = 'A nova senha deve ter pelo menos 4 caracteres.';
      });
      return;
    }

    if (novaSenha != confirmarSenha) {
      setState(() {
        _feedbackErro = true;
        _mensagemFeedback = 'As senhas não conferem.';
      });
      return;
    }

    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _salvandoSenha = true;
      _mensagemFeedback = null;
      _feedbackErro = false;
    });

    try {
      final atualizou = await DatabaseHelper.instance.redefinirSenhaPorEmail(
        email,
        novaSenha.trim(),
      );
      if (!mounted) return;

      if (!atualizou) {
        setState(() {
          _feedbackErro = true;
          _mensagemFeedback = 'Não foi possível atualizar a senha.';
        });
        return;
      }

      _pararTimerBloqueio();
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _feedbackErro = true;
        _mensagemFeedback = 'Erro ao salvar a nova senha no banco.';
      });
    } finally {
      if (mounted) {
        setState(() => _salvandoSenha = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = _corDestaque;
    final emailConfirmado = _usuarioEncontrado != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Esqueceu a Senha'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _pretoSuperficie,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: corDestaque.withValues(alpha: 0.45),
                  ),
                ),
                child: const Text(
                  'Digite o e-mail cadastrado. Se ele estiver no banco, você terá 3 tentativas para responder às 3 perguntas (em caso de 3 erros, haverá espera de 1 minuto).',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                enabled: !emailConfirmado,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'E-mail cadastrado',
                  prefixIcon: Icon(Icons.email_outlined),
                ),
                onChanged: (_) => _limparMensagens(),
              ),
              const SizedBox(height: 14),
              if (!emailConfirmado)
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _verificandoEmail ? null : _verificarEmail,
                    icon: const Icon(Icons.search),
                    label: Text(
                      _verificandoEmail ? 'Verificando...' : 'Verificar e-mail',
                    ),
                  ),
                )
              else
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _trocarEmail,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Alterar e-mail'),
                  ),
                ),
              if (_mensagemFeedback != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _pretoSuperficie,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _feedbackErro
                          ? const Color(0xFFFF5252)
                          : const Color(0xFF4CAF50),
                    ),
                  ),
                  child: Text(
                    _mensagemFeedback!,
                    style: TextStyle(
                      color: _feedbackErro
                          ? const Color(0xFFFF5252)
                          : const Color(0xFF81C784),
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
              if (emailConfirmado && !_perguntasAprovadas) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _pretoSuperficie,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Responda às 3 perguntas',
                            style: TextStyle(
                              color: corDestaque,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            _bloqueadoTemporariamente
                                ? 'Aguarde ${_formatarTempo(_segundosRestantesBloqueio)}'
                                : 'Tentativas: $_tentativasRestantes/$_maxTentativas',
                            style: TextStyle(
                              color: _bloqueadoTemporariamente
                                  ? const Color(0xFFFF5252)
                                  : Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _dataNascimentoController,
                        enabled: !_bloqueadoTemporariamente,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Qual sua data de nascimento?',
                          prefixIcon: Icon(Icons.cake_outlined),
                        ),
                        onChanged: (_) => _limparMensagens(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _comidaFavoritaController,
                        enabled: !_bloqueadoTemporariamente,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Qual sua comida favorita?',
                          prefixIcon: Icon(Icons.restaurant_outlined),
                        ),
                        onChanged: (_) => _limparMensagens(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _personagemFavoritoController,
                        enabled: !_bloqueadoTemporariamente,
                        style: const TextStyle(color: Colors.white),
                        decoration: const InputDecoration(
                          labelText: 'Qual seu personagem favorito?',
                          prefixIcon: Icon(Icons.star_outline),
                        ),
                        onChanged: (_) => _limparMensagens(),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: (_validandoRespostas ||
                                  _bloqueadoTemporariamente)
                              ? null
                              : _validarRespostas,
                          icon: const Icon(Icons.verified_outlined),
                          label: Text(
                            _bloqueadoTemporariamente
                                ? 'Aguarde ${_formatarTempo(_segundosRestantesBloqueio)}'
                                : _validandoRespostas
                                    ? 'Validando...'
                                    : 'Confirmar respostas',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_perguntasAprovadas) ...[
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _pretoSuperficie,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.6),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Alterar senha',
                        style: TextStyle(
                          color: corDestaque,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _novaSenhaController,
                        obscureText: _ocultarNovaSenha,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Nova senha',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _ocultarNovaSenha = !_ocultarNovaSenha,
                            ),
                            icon: Icon(
                              _ocultarNovaSenha
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),
                        onChanged: (_) => _limparMensagens(),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _confirmarSenhaController,
                        obscureText: _ocultarConfirmarSenha,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Confirmar nova senha',
                          prefixIcon: const Icon(Icons.lock_reset_outlined),
                          suffixIcon: IconButton(
                            onPressed: () => setState(
                              () => _ocultarConfirmarSenha =
                                  !_ocultarConfirmarSenha,
                            ),
                            icon: Icon(
                              _ocultarConfirmarSenha
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),
                        onChanged: (_) => _limparMensagens(),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 50,
                        child: FilledButton.icon(
                          onPressed: _salvandoSenha ? null : _salvarNovaSenha,
                          icon: const Icon(Icons.check_circle_outline),
                          label: Text(
                            _salvandoSenha ? 'Salvando...' : 'Salvar nova senha',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
