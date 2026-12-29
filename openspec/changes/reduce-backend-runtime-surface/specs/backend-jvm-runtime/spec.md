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

### Requirement: Executores sem threads retidas
Os executores assíncronos do backend SHALL encerrar as threads ociosas, inclusive as de core.

#### Scenario: depois do uso
- **WHEN** um executor fica sem tarefa por mais que o seu `keepAlive`
- **THEN** ele não mantém threads vivas

### Requirement: Threads de runtime limitadas na imagem de produção
A imagem de produção SHALL iniciar com o event loop do Reactor Netty em 2 threads e o GC com 2 threads
paralelas e 1 concorrente, e o perfil `cloud` SHALL manter no mínimo 2 threads de requisição.

#### Scenario: serviço recém-iniciado
- **WHEN** o container sobe com 8 CPUs visíveis
- **THEN** há 2 threads de event loop, 2 de GC paralelo e 2 de requisição
