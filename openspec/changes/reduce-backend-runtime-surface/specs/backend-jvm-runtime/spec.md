## ADDED Requirements

### Requirement: Documentação da API fechada no perfil cloud
O backend no perfil `cloud` SHALL NOT servir o documento OpenAPI nem o Swagger UI, salvo reabertura
explícita por variável de ambiente.

#### Scenario: pedido anônimo em produção
- **WHEN** um pedido sem credencial chama `/api-docs` ou o Swagger UI
- **THEN** a resposta é 404

#### Scenario: desenvolvimento
- **WHEN** o perfil é `dev` ou `local` e se pede `/api-docs`
- **THEN** a resposta é 200 com o documento

### Requirement: Threads ociosas limitadas
O serviço em ociosidade SHALL manter menos de 40 threads no processo Java.

#### Scenario: depois de um lote
- **WHEN** um lote de planos termina e o serviço fica ocioso por 30 minutos
- **THEN** o processo tem menos de 40 threads
