import 'package:flutter/material.dart';
import '../database/database_helper.dart';

class UsuariosScreen extends StatefulWidget {
  const UsuariosScreen({super.key});

  @override
  State<UsuariosScreen> createState() => _UsuariosScreenState();
}

class _UsuariosScreenState extends State<UsuariosScreen> {
  static const Color _pretoSuperficie = Color(0xFF1A1A1E);

  Color get _corDestaque => Theme.of(context).colorScheme.primary;

  bool _carregando = true;
  List<Usuario> _usuarios = [];

  @override
  void initState() {
    super.initState();
    _carregarUsuarios();
  }

  Future<void> _carregarUsuarios() async {
    setState(() => _carregando = true);
    final lista = await DatabaseHelper.instance.listarUsuarios();
    if (!mounted) return;
    setState(() {
      _usuarios = lista;
      _carregando = false;
    });
  }

  Future<void> _editarUsuario(Usuario usuario) async {
    final formKey = GlobalKey<FormState>();
    final nomeController = TextEditingController(text: usuario.nome);
    final telefoneController = TextEditingController(text: usuario.telefone);
    final emailController = TextEditingController(text: usuario.email);
    final senhaController = TextEditingController(text: usuario.senha);
    final nascController =
        TextEditingController(text: usuario.dataNascimento);
    final comidaController =
        TextEditingController(text: usuario.comidaFavorita);
    final personagemController =
        TextEditingController(text: usuario.personagemFavorito);

    final salvou = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _pretoSuperficie,
          title: const Text(
            'Editar Usuário',
            style: TextStyle(color: Colors.white),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nomeController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Nome'),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Informe o nome' : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: telefoneController,
                    keyboardType: TextInputType.phone,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Telefone'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'E-mail'),
                    validator: (v) => (v == null || !v.contains('@'))
                        ? 'E-mail inválido'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: senhaController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(labelText: 'Senha'),
                    validator: (v) => (v == null || v.trim().length < 4)
                        ? 'Mínimo 4 caracteres'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: nascController,
                    style: const TextStyle(color: Colors.white),
                    decoration:
                        const InputDecoration(labelText: 'Data de nascimento'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: comidaController,
                    style: const TextStyle(color: Colors.white),
                    decoration:
                        const InputDecoration(labelText: 'Comida favorita'),
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: personagemController,
                    style: const TextStyle(color: Colors.white),
                    decoration:
                        const InputDecoration(labelText: 'Personagem favorito'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final atualizado = Usuario(
                  id: usuario.id,
                  nome: nomeController.text.trim(),
                  telefone: telefoneController.text.trim(),
                  email: emailController.text.trim().toLowerCase(),
                  senha: senhaController.text.trim(),
                  dataNascimento: nascController.text.trim(),
                  comidaFavorita: comidaController.text.trim(),
                  personagemFavorito: personagemController.text.trim(),
                );
                await DatabaseHelper.instance.atualizarUsuario(atualizado);
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Salvar'),
            ),
          ],
        );
      },
    );

    nomeController.dispose();
    telefoneController.dispose();
    emailController.dispose();
    senhaController.dispose();
    nascController.dispose();
    comidaController.dispose();
    personagemController.dispose();

    if (salvou == true && mounted) {
      await _carregarUsuarios();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Usuário atualizado com sucesso!')),
      );
    }
  }

  Future<void> _excluirUsuario(Usuario usuario) async {
    if (usuario.id == null) return;

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _pretoSuperficie,
        title: const Text(
          'Excluir usuário',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Deseja realmente excluir "${usuario.nome}"?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;

    await DatabaseHelper.instance.excluirUsuario(usuario.id!);
    if (!mounted) return;
    await _carregarUsuarios();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Usuário excluído.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final corDestaque = _corDestaque;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuários'),
      ),
      body: SafeArea(
        child: _carregando
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                color: corDestaque,
                onRefresh: _carregarUsuarios,
                child: _usuarios.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: _pretoSuperficie,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: const Text(
                              'Nenhum usuário cadastrado ainda.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white70),
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(20),
                        itemCount: _usuarios.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final usuario = _usuarios[index];
                          return Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: _pretoSuperficie,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: Row(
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
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        usuario.nome,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        usuario.email,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 13,
                                        ),
                                      ),
                                      if (usuario.telefone.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          usuario.telefone,
                                          style: TextStyle(
                                            color: corDestaque,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Editar',
                                  onPressed: () => _editarUsuario(usuario),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    color: Colors.white70,
                                    size: 20,
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Excluir',
                                  onPressed: () => _excluirUsuario(usuario),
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
              ),
      ),
    );
  }
}