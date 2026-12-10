import 'dart:convert';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class Usuario {
  final int? id;
  final String nome;
  final String telefone;
  final String email;
  final String senha;
  final String dataNascimento;
  final String comidaFavorita;
  final String personagemFavorito;

  Usuario({
    this.id,
    required this.nome,
    required this.telefone,
    required this.email,
    required this.senha,
    this.dataNascimento = '',
    this.comidaFavorita = '',
    this.personagemFavorito = '',
  });

  Usuario copyWith({
    int? id,
    String? nome,
    String? telefone,
    String? email,
    String? senha,
    String? dataNascimento,
    String? comidaFavorita,
    String? personagemFavorito,
  }) {
    return Usuario(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      telefone: telefone ?? this.telefone,
      email: email ?? this.email,
      senha: senha ?? this.senha,
      dataNascimento: dataNascimento ?? this.dataNascimento,
      comidaFavorita: comidaFavorita ?? this.comidaFavorita,
      personagemFavorito: personagemFavorito ?? this.personagemFavorito,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nome': nome.trim(),
      'telefone': telefone.trim(),
      'email': email.trim().toLowerCase(),
      'senha': senha,
      'dataNascimento': dataNascimento.trim(),
      'comidaFavorita': comidaFavorita.trim(),
      'personagemFavorito': personagemFavorito.trim(),
    };
  }

  factory Usuario.fromMap(Map<String, dynamic> map) {
    return Usuario(
      id: map['id'] as int?,
      nome: (map['nome'] as String?) ?? '',
      telefone: (map['telefone'] as String?) ?? '',
      email: (map['email'] as String?) ?? '',
      senha: (map['senha'] as String?) ?? '',
      dataNascimento: (map['dataNascimento'] as String?) ?? '',
      comidaFavorita: (map['comidaFavorita'] as String?) ?? '',
      personagemFavorito: (map['personagemFavorito'] as String?) ?? '',
    );
  }
}

class Agendamento {
  final int? id;
  final String cliente;
  final String veiculo;
  final String placa;
  final String servico;
  final String data;
  final double valor;

  Agendamento({
    this.id,
    required this.cliente,
    required this.veiculo,
    required this.placa,
    required this.servico,
    required this.data,
    required this.valor,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'cliente': cliente,
      'veiculo': veiculo,
      'placa': placa.trim().toUpperCase(),
      'servico': servico,
      'data': data,
      'valor': valor,
    };
  }

  factory Agendamento.fromMap(Map<String, dynamic> map) {
    return Agendamento(
      id: map['id'] as int?,
      cliente: map['cliente'] as String,
      veiculo: map['veiculo'] as String,
      placa: map['placa'] as String,
      servico: map['servico'] as String,
      data: map['data'] as String,
      valor: (map['valor'] as num).toDouble(),
    );
  }
}

class ClienteCadastro {
  final int? id;
  final String tipoPessoa; // 'PF' ou 'PJ'
  final String nomeOuRazao;
  final String documento; // CPF ou CNPJ
  final String telefoneWhatsapp;
  final String cep;
  final String logradouro;
  final String numero;
  final String complemento;
  final String bairro;
  final String cidade;
  final String uf;
  final String montadora;
  final String modelo;
  final String cor;
  final String ano;
  final String placa;

  ClienteCadastro({
    this.id,
    required this.tipoPessoa,
    required this.nomeOuRazao,
    required this.documento,
    required this.telefoneWhatsapp,
    required this.cep,
    required this.logradouro,
    required this.numero,
    required this.complemento,
    required this.bairro,
    required this.cidade,
    required this.uf,
    required this.montadora,
    required this.modelo,
    required this.cor,
    required this.ano,
    required this.placa,
  });

  String get enderecoFormatado {
    final partes = <String>[];
    if (logradouro.trim().isNotEmpty) {
      partes.add(
        numero.trim().isNotEmpty
            ? '${logradouro.trim()}, ${numero.trim()}'
            : logradouro.trim(),
      );
    }
    if (complemento.trim().isNotEmpty) {
      partes.add(complemento.trim());
    }
    if (bairro.trim().isNotEmpty) {
      partes.add(bairro.trim());
    }
    if (cidade.trim().isNotEmpty) {
      partes.add(
        uf.trim().isNotEmpty
            ? '${cidade.trim()}/${uf.trim().toUpperCase()}'
            : cidade.trim(),
      );
    }
    if (cep.trim().isNotEmpty) {
      partes.add('CEP ${cep.trim()}');
    }
    return partes.join(' • ');
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tipoPessoa': tipoPessoa,
      'nomeOuRazao': nomeOuRazao.trim(),
      'documento': documento.trim(),
      'telefoneWhatsapp': telefoneWhatsapp.trim(),
      'cep': cep.trim(),
      'logradouro': logradouro.trim(),
      'numero': numero.trim(),
      'complemento': complemento.trim(),
      'bairro': bairro.trim(),
      'cidade': cidade.trim(),
      'uf': uf.trim().toUpperCase(),
      'montadora': montadora.trim(),
      'modelo': modelo.trim(),
      'cor': cor.trim(),
      'ano': ano.trim(),
      'placa': placa.trim().toUpperCase(),
    };
  }

  factory ClienteCadastro.fromMap(Map<String, dynamic> map) {
    return ClienteCadastro(
      id: map['id'] as int?,
      tipoPessoa: (map['tipoPessoa'] as String?) ?? 'PF',
      nomeOuRazao: (map['nomeOuRazao'] as String?) ?? '',
      documento: (map['documento'] as String?) ?? '',
      telefoneWhatsapp: (map['telefoneWhatsapp'] as String?) ?? '',
      cep: (map['cep'] as String?) ?? '',
      logradouro: (map['logradouro'] as String?) ?? '',
      numero: (map['numero'] as String?) ?? '',
      complemento: (map['complemento'] as String?) ?? '',
      bairro: (map['bairro'] as String?) ?? '',
      cidade: (map['cidade'] as String?) ?? '',
      uf: (map['uf'] as String?) ?? '',
      montadora: (map['montadora'] as String?) ?? '',
      modelo: (map['modelo'] as String?) ?? '',
      cor: (map['cor'] as String?) ?? '',
      ano: (map['ano'] as String?) ?? '',
      placa: (map['placa'] as String?) ?? '',
    );
  }
}

class ServicoProduto {
  final int? id;
  final String tipo; // 'SERVICO' ou 'PRODUTO'
  final String nome;
  final String categoria;
  final double valor;
  final int quantidadeEstoque;

  ServicoProduto({
    this.id,
    required this.tipo,
    required this.nome,
    required this.categoria,
    required this.valor,
    required this.quantidadeEstoque,
  });

  ServicoProduto copyWith({
    int? id,
    String? tipo,
    String? nome,
    String? categoria,
    double? valor,
    int? quantidadeEstoque,
  }) {
    return ServicoProduto(
      id: id ?? this.id,
      tipo: tipo ?? this.tipo,
      nome: nome ?? this.nome,
      categoria: categoria ?? this.categoria,
      valor: valor ?? this.valor,
      quantidadeEstoque: quantidadeEstoque ?? this.quantidadeEstoque,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tipo': tipo,
      'nome': nome.trim(),
      'categoria': categoria.trim(),
      'valor': valor,
      'quantidadeEstoque': quantidadeEstoque,
    };
  }

  factory ServicoProduto.fromMap(Map<String, dynamic> map) {
    return ServicoProduto(
      id: map['id'] as int?,
      tipo: (map['tipo'] as String?) ?? 'SERVICO',
      nome: (map['nome'] as String?) ?? '',
      categoria: (map['categoria'] as String?) ?? '',
      valor: (map['valor'] as num?)?.toDouble() ?? 0.0,
      quantidadeEstoque: (map['quantidadeEstoque'] as int?) ?? 0,
    );
  }
}

class OrdemServico {
  final int? id;
  final String clienteNome;
  final String clienteTelefone;
  final String veiculoDescricao;
  final String placa;
  final String dataAgendamento;
  final String itensResumo;
  final double subtotal;
  final String tipoDesconto; // 'DINHEIRO' ou 'PERCENTUAL'
  final double valorDescontoEntrada;
  final double descontoCalculado;
  final String formaPagamento; // 'Dinheiro', 'Cartão', 'PIX', 'Boleto', 'A prazo'
  final double acrescimoPrazo;
  final double valorTotal;
  final String etapa; // 'Orçamento', 'Aprovado', 'Em andamento', 'Concluído'
  final String checklistObs;
  final List<String> fotosAntes;
  final List<String> fotosDepois;
  final String dataCriacao;
  final bool recebidoNoFinanceiro;

  OrdemServico({
    this.id,
    required this.clienteNome,
    required this.clienteTelefone,
    required this.veiculoDescricao,
    required this.placa,
    required this.dataAgendamento,
    required this.itensResumo,
    required this.subtotal,
    required this.tipoDesconto,
    required this.valorDescontoEntrada,
    required this.descontoCalculado,
    required this.formaPagamento,
    required this.acrescimoPrazo,
    required this.valorTotal,
    required this.etapa,
    required this.checklistObs,
    required this.fotosAntes,
    required this.fotosDepois,
    required this.dataCriacao,
    this.recebidoNoFinanceiro = false,
  });

  static List<String> _decodeLista(String? raw) {
    if (raw == null || raw.trim().isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => e.toString()).toList();
    } catch (_) {
      return [];
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'clienteNome': clienteNome.trim(),
      'clienteTelefone': clienteTelefone.trim(),
      'veiculoDescricao': veiculoDescricao.trim(),
      'placa': placa.trim().toUpperCase(),
      'dataAgendamento': dataAgendamento.trim(),
      'itensResumo': itensResumo.trim(),
      'subtotal': subtotal,
      'tipoDesconto': tipoDesconto,
      'valorDescontoEntrada': valorDescontoEntrada,
      'descontoCalculado': descontoCalculado,
      'formaPagamento': formaPagamento,
      'acrescimoPrazo': acrescimoPrazo,
      'valorTotal': valorTotal,
      'etapa': etapa,
      'checklistObs': checklistObs.trim(),
      'fotosAntes': jsonEncode(fotosAntes),
      'fotosDepois': jsonEncode(fotosDepois),
      'dataCriacao': dataCriacao,
      'recebidoNoFinanceiro': recebidoNoFinanceiro ? 1 : 0,
    };
  }

  factory OrdemServico.fromMap(Map<String, dynamic> map) {
    return OrdemServico(
      id: map['id'] as int?,
      clienteNome: (map['clienteNome'] as String?) ?? '',
      clienteTelefone: (map['clienteTelefone'] as String?) ?? '',
      veiculoDescricao: (map['veiculoDescricao'] as String?) ?? '',
      placa: (map['placa'] as String?) ?? '',
      dataAgendamento: (map['dataAgendamento'] as String?) ?? '',
      itensResumo: (map['itensResumo'] as String?) ?? '',
      subtotal: (map['subtotal'] as num?)?.toDouble() ?? 0.0,
      tipoDesconto: (map['tipoDesconto'] as String?) ?? 'DINHEIRO',
      valorDescontoEntrada:
          (map['valorDescontoEntrada'] as num?)?.toDouble() ?? 0.0,
      descontoCalculado: (map['descontoCalculado'] as num?)?.toDouble() ?? 0.0,
      formaPagamento: (map['formaPagamento'] as String?) ?? 'PIX',
      acrescimoPrazo: (map['acrescimoPrazo'] as num?)?.toDouble() ?? 0.0,
      valorTotal: (map['valorTotal'] as num?)?.toDouble() ?? 0.0,
      etapa: (map['etapa'] as String?) ?? 'Orçamento',
      checklistObs: (map['checklistObs'] as String?) ?? '',
      fotosAntes: _decodeLista(map['fotosAntes'] as String?),
      fotosDepois: _decodeLista(map['fotosDepois'] as String?),
      dataCriacao: (map['dataCriacao'] as String?) ?? '',
      recebidoNoFinanceiro: ((map['recebidoNoFinanceiro'] as int?) ?? 0) == 1,
    );
  }
}

class DespesaFinanceira {
  final int? id;
  final String descricao;
  final String categoria;
  final double valor;
  final String formaPagamento;
  final String data;

  DespesaFinanceira({
    this.id,
    required this.descricao,
    required this.categoria,
    required this.valor,
    required this.formaPagamento,
    required this.data,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'descricao': descricao.trim(),
      'categoria': categoria.trim(),
      'valor': valor,
      'formaPagamento': formaPagamento,
      'data': data.trim(),
    };
  }

  factory DespesaFinanceira.fromMap(Map<String, dynamic> map) {
    return DespesaFinanceira(
      id: map['id'] as int?,
      descricao: (map['descricao'] as String?) ?? '',
      categoria: (map['categoria'] as String?) ?? 'Outros',
      valor: (map['valor'] as num?)?.toDouble() ?? 0.0,
      formaPagamento: (map['formaPagamento'] as String?) ?? 'PIX',
      data: (map['data'] as String?) ?? '',
    );
  }
}

class ReceitaFinanceira {
  final int? id;
  final String descricao;
  final String categoria;
  final double valor;
  final String formaPagamento;
  final String data;
  final bool recebido;

  ReceitaFinanceira({
    this.id,
    required this.descricao,
    this.categoria = 'Receita Manual',
    required this.valor,
    this.formaPagamento = 'PIX',
    required this.data,
    this.recebido = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'descricao': descricao.trim(),
      'categoria': categoria.trim(),
      'valor': valor,
      'formaPagamento': formaPagamento,
      'data': data.trim(),
      'recebido': recebido ? 1 : 0,
    };
  }

  factory ReceitaFinanceira.fromMap(Map<String, dynamic> map) {
    return ReceitaFinanceira(
      id: map['id'] as int?,
      descricao: (map['descricao'] as String?) ?? '',
      categoria: (map['categoria'] as String?) ?? 'Receita Manual',
      valor: (map['valor'] as num?)?.toDouble() ?? 0.0,
      formaPagamento: (map['formaPagamento'] as String?) ?? 'PIX',
      data: (map['data'] as String?) ?? '',
      recebido: ((map['recebido'] as int?) ?? 1) == 1,
    );
  }
}

class ResumoDashboard {
  final double totalDespesas; // Total gasto até agora
  final double totalReceitas; // Receitas realizadas (OS recebidas + manuais recebidas)
  final int totalAgendamentos;
  final int totalOrdensServico;
  final double previstoEmCaixa;

  const ResumoDashboard({
    required this.totalDespesas,
    required this.totalReceitas,
    required this.totalAgendamentos,
    required this.totalOrdensServico,
    required this.previstoEmCaixa,
  });
}

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('estetica_automotiva.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return openDatabase(
      path,
      version: 10,
      onCreate: _createDB,
      onUpgrade: _onUpgrade,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE usuarios (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        telefone TEXT NOT NULL,
        email TEXT NOT NULL UNIQUE,
        senha TEXT NOT NULL,
        dataNascimento TEXT NOT NULL DEFAULT '',
        comidaFavorita TEXT NOT NULL DEFAULT '',
        personagemFavorito TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE agendamentos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cliente TEXT NOT NULL,
        veiculo TEXT NOT NULL,
        placa TEXT NOT NULL,
        servico TEXT NOT NULL,
        data TEXT NOT NULL,
        valor REAL NOT NULL
      )
    ''');

    await _criarTabelaClientes(db);
    await _criarTabelaServicosProdutos(db);
    await _criarTabelaOrdensServico(db);
    await _criarTabelaDespesasFinanceiras(db);
    await _criarTabelaReceitasFinanceiras(db);
    await _criarTabelaPreferenciasApp(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _criarTabelaClientes(db);
    }
    if (oldVersion < 3) {
      await _criarTabelaServicosProdutos(db);
    }
    if (oldVersion < 4) {
      await _criarTabelaOrdensServico(db);
    }
    if (oldVersion < 5) {
      try {
        await db.execute(
          "ALTER TABLE ordens_servico ADD COLUMN formaPagamento TEXT NOT NULL DEFAULT 'PIX'",
        );
      } catch (_) {}
      try {
        await db.execute(
          'ALTER TABLE ordens_servico ADD COLUMN acrescimoPrazo REAL NOT NULL DEFAULT 0.0',
        );
      } catch (_) {}
    }
    if (oldVersion < 6) {
      try {
        await db.execute(
          "ALTER TABLE ordens_servico ADD COLUMN dataAgendamento TEXT NOT NULL DEFAULT ''",
        );
      } catch (_) {}
    }
    if (oldVersion < 7) {
      await _criarTabelaDespesasFinanceiras(db);
    }
    if (oldVersion < 8) {
      try {
        await db.execute(
          'ALTER TABLE ordens_servico ADD COLUMN recebidoNoFinanceiro INTEGER NOT NULL DEFAULT 0',
        );
      } catch (_) {}
    }
    if (oldVersion < 9) {
      try {
        await db.execute(
          "ALTER TABLE usuarios ADD COLUMN dataNascimento TEXT NOT NULL DEFAULT ''",
        );
      } catch (_) {}
      try {
        await db.execute(
          "ALTER TABLE usuarios ADD COLUMN comidaFavorita TEXT NOT NULL DEFAULT ''",
        );
      } catch (_) {}
      try {
        await db.execute(
          "ALTER TABLE usuarios ADD COLUMN personagemFavorito TEXT NOT NULL DEFAULT ''",
        );
      } catch (_) {}
    }
    if (oldVersion < 10) {
      await _criarTabelaReceitasFinanceiras(db);
      await _criarTabelaPreferenciasApp(db);
    }
  }

  Future<void> _criarTabelaClientes(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS clientes_veiculos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tipoPessoa TEXT NOT NULL,
        nomeOuRazao TEXT NOT NULL,
        documento TEXT NOT NULL,
        telefoneWhatsapp TEXT NOT NULL,
        cep TEXT NOT NULL,
        logradouro TEXT NOT NULL,
        numero TEXT NOT NULL,
        complemento TEXT NOT NULL,
        bairro TEXT NOT NULL,
        cidade TEXT NOT NULL,
        uf TEXT NOT NULL,
        montadora TEXT NOT NULL,
        modelo TEXT NOT NULL,
        cor TEXT NOT NULL,
        ano TEXT NOT NULL,
        placa TEXT NOT NULL
      )
    ''');
  }

  Future<void> _criarTabelaServicosProdutos(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS servicos_produtos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tipo TEXT NOT NULL,
        nome TEXT NOT NULL,
        categoria TEXT NOT NULL,
        valor REAL NOT NULL,
        quantidadeEstoque INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _criarTabelaOrdensServico(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ordens_servico (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        clienteNome TEXT NOT NULL,
        clienteTelefone TEXT NOT NULL,
        veiculoDescricao TEXT NOT NULL,
        placa TEXT NOT NULL,
        dataAgendamento TEXT NOT NULL DEFAULT '',
        itensResumo TEXT NOT NULL,
        subtotal REAL NOT NULL,
        tipoDesconto TEXT NOT NULL,
        valorDescontoEntrada REAL NOT NULL,
        descontoCalculado REAL NOT NULL,
        formaPagamento TEXT NOT NULL DEFAULT 'PIX',
        acrescimoPrazo REAL NOT NULL DEFAULT 0.0,
        valorTotal REAL NOT NULL,
        etapa TEXT NOT NULL,
        checklistObs TEXT NOT NULL,
        fotosAntes TEXT NOT NULL,
        fotosDepois TEXT NOT NULL,
        dataCriacao TEXT NOT NULL,
        recebidoNoFinanceiro INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _criarTabelaDespesasFinanceiras(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS despesas_financeiras (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        descricao TEXT NOT NULL,
        categoria TEXT NOT NULL,
        valor REAL NOT NULL,
        formaPagamento TEXT NOT NULL DEFAULT 'PIX',
        data TEXT NOT NULL
      )
    ''');
  }

  Future<void> _criarTabelaReceitasFinanceiras(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS receitas_financeiras (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        descricao TEXT NOT NULL,
        categoria TEXT NOT NULL DEFAULT 'Receita Manual',
        valor REAL NOT NULL,
        formaPagamento TEXT NOT NULL DEFAULT 'PIX',
        data TEXT NOT NULL,
        recebido INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  Future<void> _criarTabelaPreferenciasApp(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS preferencias_app (
        chave TEXT PRIMARY KEY,
        valor TEXT NOT NULL
      )
    ''');
  }

  // --- Preferências / Lembrar usuário ---

  Future<void> salvarUsuarioLembrado(String email, bool lembrar) async {
    final db = await instance.database;
    await db.insert(
      'preferencias_app',
      {'chave': 'lembrar_usuario', 'valor': lembrar ? '1' : '0'},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    await db.insert(
      'preferencias_app',
      {
        'chave': 'usuario_lembrado_email',
        'valor': lembrar ? email.trim().toLowerCase() : '',
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<({bool lembrar, String email})> obterUsuarioLembrado() async {
    final db = await instance.database;
    final rows = await db.query(
      'preferencias_app',
      where: "chave IN ('lembrar_usuario', 'usuario_lembrado_email')",
    );
    var lembrar = false;
    var email = '';
    for (final r in rows) {
      if (r['chave'] == 'lembrar_usuario') {
        lembrar = r['valor'] == '1';
      }
      if (r['chave'] == 'usuario_lembrado_email') {
        email = (r['valor'] as String?) ?? '';
      }
    }
    return (lembrar: lembrar, email: email);
  }

  // --- Métodos de Usuário ---

  Future<int> cadastrarUsuario(Usuario usuario) async {
    final db = await instance.database;
    return db.insert(
      'usuarios',
      usuario.toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<Usuario?> buscarPorEmail(String email) async {
    final db = await instance.database;
    final maps = await db.query(
      'usuarios',
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Usuario.fromMap(maps.first);
  }

  Future<Usuario?> autenticar(String email, String senha) async {
    final db = await instance.database;
    final maps = await db.query(
      'usuarios',
      where: 'email = ? AND senha = ?',
      whereArgs: [email.trim().toLowerCase(), senha],
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return Usuario.fromMap(maps.first);
  }

  Future<List<Usuario>> listarUsuarios() async {
    final db = await instance.database;
    final maps = await db.query(
      'usuarios',
      orderBy: 'id DESC',
    );
    return maps.map((map) => Usuario.fromMap(map)).toList();
  }

  Future<int> atualizarUsuario(Usuario usuario) async {
    final db = await instance.database;
    return db.update(
      'usuarios',
      usuario.toMap(),
      where: 'id = ?',
      whereArgs: [usuario.id],
    );
  }

  Future<int> excluirUsuario(int id) async {
    final db = await instance.database;
    return db.delete(
      'usuarios',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<bool> redefinirSenhaPorEmail(String email, String novaSenha) async {
    final db = await instance.database;
    final linhasAfetadas = await db.update(
      'usuarios',
      {'senha': novaSenha.trim()},
      where: 'email = ?',
      whereArgs: [email.trim().toLowerCase()],
    );
    return linhasAfetadas > 0;
  }

  // --- Métodos de Agendamento (CRUD) ---

  Future<int> inserirAgendamento(Agendamento agendamento) async {
    final db = await instance.database;
    return db.insert('agendamentos', agendamento.toMap());
  }

  Future<List<Agendamento>> listarAgendamentos() async {
    final db = await instance.database;
    final maps = await db.query(
      'agendamentos',
      orderBy: 'id DESC',
    );
    return maps.map((map) => Agendamento.fromMap(map)).toList();
  }

  Future<int> atualizarAgendamento(Agendamento agendamento) async {
    final db = await instance.database;
    return db.update(
      'agendamentos',
      agendamento.toMap(),
      where: 'id = ?',
      whereArgs: [agendamento.id],
    );
  }

  Future<int> excluirAgendamento(int id) async {
    final db = await instance.database;
    return db.delete(
      'agendamentos',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Métodos de Cliente e Veículo (CRUD) ---

  Future<int> inserirCliente(ClienteCadastro cliente) async {
    final db = await instance.database;
    return db.insert('clientes_veiculos', cliente.toMap());
  }

  Future<List<ClienteCadastro>> listarClientes() async {
    final db = await instance.database;
    final maps = await db.query(
      'clientes_veiculos',
      orderBy: 'id DESC',
    );
    return maps.map((map) => ClienteCadastro.fromMap(map)).toList();
  }

  Future<int> atualizarCliente(ClienteCadastro cliente) async {
    final db = await instance.database;
    return db.update(
      'clientes_veiculos',
      cliente.toMap(),
      where: 'id = ?',
      whereArgs: [cliente.id],
    );
  }

  Future<int> excluirCliente(int id) async {
    final db = await instance.database;
    return db.delete(
      'clientes_veiculos',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Métodos de Serviços e Produtos (CRUD) ---

  Future<int> inserirServicoProduto(ServicoProduto item) async {
    final db = await instance.database;
    return db.insert('servicos_produtos', item.toMap());
  }

  Future<List<ServicoProduto>> listarServicosProdutos() async {
    final db = await instance.database;
    final maps = await db.query(
      'servicos_produtos',
      orderBy: 'id DESC',
    );
    return maps.map((map) => ServicoProduto.fromMap(map)).toList();
  }

  Future<int> atualizarServicoProduto(ServicoProduto item) async {
    final db = await instance.database;
    return db.update(
      'servicos_produtos',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> excluirServicoProduto(int id) async {
    final db = await instance.database;
    return db.delete(
      'servicos_produtos',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Métodos de Ordem de Serviço (CRUD) ---

  Future<int> inserirOrdemServico(OrdemServico os) async {
    final db = await instance.database;
    return db.insert('ordens_servico', os.toMap());
  }

  Future<List<OrdemServico>> listarOrdensServico() async {
    final db = await instance.database;
    final maps = await db.query(
      'ordens_servico',
      orderBy: 'id DESC',
    );
    return maps.map((map) => OrdemServico.fromMap(map)).toList();
  }

  Future<int> atualizarOrdemServico(OrdemServico os) async {
    final db = await instance.database;
    return db.update(
      'ordens_servico',
      os.toMap(),
      where: 'id = ?',
      whereArgs: [os.id],
    );
  }

  Future<int> excluirOrdemServico(int id) async {
    final db = await instance.database;
    return db.delete(
      'ordens_servico',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Métodos de Despesas Financeiras (CRUD) ---

  Future<int> inserirDespesa(DespesaFinanceira despesa) async {
    final db = await instance.database;
    return db.insert('despesas_financeiras', despesa.toMap());
  }

  Future<List<DespesaFinanceira>> listarDespesas() async {
    final db = await instance.database;
    final maps = await db.query(
      'despesas_financeiras',
      orderBy: 'id DESC',
    );
    return maps.map((map) => DespesaFinanceira.fromMap(map)).toList();
  }

  Future<double> calcularTotalDespesas() async {
    final despesas = await listarDespesas();
    return despesas.fold<double>(0.0, (acc, d) => acc + d.valor);
  }

  Future<int> atualizarDespesa(DespesaFinanceira despesa) async {
    final db = await instance.database;
    return db.update(
      'despesas_financeiras',
      despesa.toMap(),
      where: 'id = ?',
      whereArgs: [despesa.id],
    );
  }

  Future<int> excluirDespesa(int id) async {
    final db = await instance.database;
    return db.delete(
      'despesas_financeiras',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Métodos de Receitas Financeiras Manuais (CRUD) ---

  Future<int> inserirReceitaManual(ReceitaFinanceira receita) async {
    final db = await instance.database;
    return db.insert('receitas_financeiras', receita.toMap());
  }

  Future<List<ReceitaFinanceira>> listarReceitasManuais() async {
    final db = await instance.database;
    final maps = await db.query(
      'receitas_financeiras',
      orderBy: 'id DESC',
    );
    return maps.map((map) => ReceitaFinanceira.fromMap(map)).toList();
  }

  Future<int> atualizarReceitaManual(ReceitaFinanceira receita) async {
    final db = await instance.database;
    return db.update(
      'receitas_financeiras',
      receita.toMap(),
      where: 'id = ?',
      whereArgs: [receita.id],
    );
  }

  Future<int> excluirReceitaManual(int id) async {
    final db = await instance.database;
    return db.delete(
      'receitas_financeiras',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // --- Resumo em tempo real para Financeiro e Dashboard ---

  Future<ResumoDashboard> calcularResumoDashboard() async {
    final despesas = await listarDespesas();
    final receitasManuais = await listarReceitasManuais();
    final ordens = await listarOrdensServico();
    final agendamentos = await listarAgendamentos();

    final totalDespesas = despesas.fold<double>(0.0, (acc, d) => acc + d.valor);

    final receitasManuaisRealizadas = receitasManuais
        .where((r) => r.recebido)
        .fold<double>(0.0, (acc, r) => acc + r.valor);

    final receitasManuaisPrevistas = receitasManuais
        .where((r) => !r.recebido)
        .fold<double>(0.0, (acc, r) => acc + r.valor);

    final receitasOsRealizadas = ordens
        .where((os) => os.recebidoNoFinanceiro || os.etapa == 'Concluído')
        .fold<double>(0.0, (acc, os) => acc + os.valorTotal);

    final receitasOsPrevistas = ordens
        .where((os) =>
            !os.recebidoNoFinanceiro &&
            os.etapa != 'Concluído' &&
            os.etapa != 'Orçamento')
        .fold<double>(0.0, (acc, os) => acc + os.valorTotal);

    final totalReceitas = receitasManuaisRealizadas + receitasOsRealizadas;
    final totalEntradasPrevistas = receitasManuaisPrevistas + receitasOsPrevistas;
    final previstoEmCaixa =
        (totalReceitas - totalDespesas) + totalEntradasPrevistas;

    return ResumoDashboard(
      totalDespesas: totalDespesas,
      totalReceitas: totalReceitas,
      totalAgendamentos: agendamentos.length,
      totalOrdensServico: ordens.length,
      previstoEmCaixa: previstoEmCaixa,
    );
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
      _database = null;
    }
  }
}