# Estética Automotiva (`estetica_automotiva`)

Aplicação Flutter para gestão operacional, orçamentos e Ordens de Serviço (OS) voltada para estética automotiva.

## Funcionalidades

- **Gestão de Ordens de Serviço:** criação, edição, visualização detalhada em modal e remoção de OS.
- **Cálculos financeiros:** gestão de subtotal, descontos (em valor ou percentagem), acréscimos, formas de pagamento e controlo financeiro.
- **Checklist fotográfico:** registo de fotos antes e depois do serviço com câmara ou galeria.
- **Orçamento em PDF:** geração de documento em PDF com dados da estética, cliente, veículo, itens, valores, fotos e partilha direta.
- **Cadastros de apoio:** integração com clientes e serviços/produtos cadastrados na base local.

## Tecnologias utilizadas

- **Flutter / Dart**
- **SQLite** (via `DatabaseHelper`)
- **Pacotes principais:** `pdf`, `image_picker`, `path_provider`, `share_plus`

## Estrutura principal

```text
lib/
├── database/
│   └── database_helper.dart
└── screens/
    ├── home_screen.dart
    ├── ordem_servico_screen.dart
    └── configuracoes_estetica_screen.dart


## Como executar o projeto

```bash
flutter pub get
flutter analyze
flutter run
