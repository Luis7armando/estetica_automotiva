import 'package:flutter/material.dart';
import '../database/database_helper.dart';
import 'cadastro_usuario_screen.dart';
import 'esqueci_senha_screen.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  static const Color _pretoSuperficie = Color(0xFF1A1A1E);
  static const String _caminhoLogo = 'assets/images/logo.png';

  Color get _corDestaque => Theme.of(context).colorScheme.primary;

  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _senhaController = TextEditingController();
  bool _ocultarSenha = true;
  bool _carregando = false;
  bool _lembrarUsuario = false;

  @override
  void initState() {
    super.initState();
    _carregarUsuarioLembrado();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _senhaController.dispose();
    super.dispose();
  }

  Future<void> _carregarUsuarioLembrado() async {
    final pref = await DatabaseHelper.instance.obterUsuarioLembrado();
    if (!mounted) return;
    setState(() {
      _lembrarUsuario = pref.lembrar;
      if (pref.lembrar && pref.email.isNotEmpty) {
        _emailController.text = pref.email;
      }
    });
  }

  Future<void> _entrar() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _carregando = true);

    await DatabaseHelper.instance.salvarUsuarioLembrado(
      _emailController.text.trim(),
      _lembrarUsuario,
    );

    final usuario = await DatabaseHelper.instance.autenticar(
      _emailController.text.trim(),
      _senhaController.text,
    );

    if (!mounted) return;
    setState(() => _carregando = false);

    if (usuario != null) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => HomeScreen(usuario: usuario),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'E-mail ou senha inválidos. Verifique os dados ou faça o cadastro.',
          ),
        ),
      );
    }
  }

  Future<void> _abrirEsqueceuSenha() async {
    final senhaRedefinida = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const EsqueciSenhaScreen(),
      ),
    );

    if (!mounted || senhaRedefinida != true) return;

    _senhaController.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Senha redefinida com sucesso! Entre com sua nova senha.',
        ),
      ),
    );
  }

  Future<void> _abrirCadastro() async {
    final emailCadastrado = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => const CadastroUsuarioScreen(),
      ),
    );

    if (!mounted || emailCadastrado == null || emailCadastrado.isEmpty) return;
    setState(() {
      _emailController.text = emailCadastrado;
    });
  }

  Widget _buildLogomarca() {
    final corDestaque = _corDestaque;
    return Center(
      child: Container(
        width: 136,
        height: 136,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: _pretoSuperficie,
          shape: BoxShape.circle,
          border: Border.all(
            color: corDestaque,
            width: 2.5,
          ),
          boxShadow: [
            BoxShadow(
              color: corDestaque.withValues(alpha: 0.22),
              blurRadius: 18,
              spreadRadius: 2,
            ),
          ],
        ),
        child: ClipOval(
          child: Image.asset(
            _caminhoLogo,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) {
              return Icon(
                Icons.auto_awesome,
                size: 56,
                color: corDestaque,
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = _corDestaque;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildLogomarca(),
                    const SizedBox(height: 16),
                    const Text(
                      'parqzlab',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'E-mail',
                        prefixIcon: Icon(Icons.email_outlined),
                      ),
                      validator: (value) {
                        final texto = value?.trim() ?? '';
                        if (texto.isEmpty) {
                          return 'Informe o e-mail';
                        }
                        if (!texto.contains('@') || !texto.contains('.')) {
                          return 'Informe um e-mail válido';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _senhaController,
                      obscureText: _ocultarSenha,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: 'Senha',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _ocultarSenha
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() => _ocultarSenha = !_ocultarSenha);
                          },
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Informe a senha';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            value: _lembrarUsuario,
                            activeColor: corDestaque,
                            checkColor: const Color(0xFF0E0E10),
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text(
                              'Lembrar usuário',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 13,
                              ),
                            ),
                            onChanged: (val) async {
                              final novoEstado = val ?? false;
                              setState(() => _lembrarUsuario = novoEstado);
                              await DatabaseHelper.instance
                                  .salvarUsuarioLembrado(
                                _emailController.text.trim(),
                                novoEstado,
                              );
                            },
                          ),
                        ),
                        TextButton(
                          onPressed: _abrirEsqueceuSenha,
                          child: const Text('Esqueceu a senha?'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: _carregando ? null : _entrar,
                        child: _carregando
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF0E0E10),
                                ),
                              )
                            : const Text('Entrar'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 48,
                      child: OutlinedButton(
                        onPressed: _abrirCadastro,
                        child: const Text('Cadastro de usuário'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}