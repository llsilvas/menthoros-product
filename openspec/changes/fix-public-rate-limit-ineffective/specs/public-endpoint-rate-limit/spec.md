## ADDED Requirements

### Requirement: Limite por IP do cliente nas rotas públicas
O backend SHALL contar as requisições das rotas públicas protegidas pelo endereço do cliente, também atrás
dos proxies do ambiente publicado, e SHALL NOT permitir que cabeçalhos enviados pelo cliente mudem a chave.

#### Scenario: Limite excedido
- **WHEN** um cliente excede o limite da rota
- **THEN** recebe `429` com `Retry-After`

#### Scenario: Cabeçalho forjado
- **WHEN** o cliente varia `X-Forwarded-For` a cada requisição
- **THEN** continua contado na mesma chave

#### Scenario: Outro cliente
- **WHEN** um cliente está bloqueado e outro chama a rota de outro IP
- **THEN** o segundo não é bloqueado

#### Scenario: Caminho codificado
- **WHEN** o cliente codifica parte do prefixo da rota e a requisição ainda chega ao controller
- **THEN** ela conta no mesmo limite
