# Spec delta: log-secret-hygiene

> Capability nova: o que **não** pode aparecer em log de aplicação do backend — segredo que viaja no
> caminho da requisição e corpo de resposta de provedor externo — e o que **precisa** continuar
> aparecendo para diagnóstico. Os cenários `N1`–`N9` são os do Engineering Handoff
> `HND-INI-06-20261210` §7.3. "Nenhuma linha" significa: qualquer logger — da aplicação ou do
> framework —, qualquer nível, qualquer perfil, para as rotas e respostas desta capability (decisão
> `D03` do fundador). Todos os valores são sintéticos.

## Requirement: Segredo em caminho de requisição não aparece em log

O backend NÃO DEVE gravar em log o segmento sensível das rotas `/api/v1/garmin/webhook/{segredo}`,
`/api/public/founding-invites/{token}` e `/api/public/athlete-invites/{token}`. Todo log que mencione
a URI da requisição DEVE passar pela mesma função de mascaramento.

#### Scenario: N1 — segredo do webhook com rate-limit estourado
- **Given** POSTs a `/api/v1/garmin/webhook/<segredo>` acima do limite configurado
- **When** o filtro de rate-limit responde `429`
- **Then** nenhuma linha de log contém `<segredo>`

#### Scenario: N2 — token de convite de fundador em tráfego normal
- **Given** um GET não autenticado a `/api/public/founding-invites/<token>`, dentro do limite
- **Then** nenhuma linha de log contém `<token>`

#### Scenario: N3 — token de convite de atleta
- **Given** um GET não autenticado a `/api/public/athlete-invites/<token>`
- **Then** nenhuma linha de log contém `<token>`

#### Scenario: N4 — webhook desligado
- **Given** o segredo configurado do webhook com menos de 32 caracteres (rota responde `404`)
- **When** chega um POST a `/api/v1/garmin/webhook/<valor>`, dentro ou acima do limite
- **Then** nenhuma linha de log contém `<valor>`

#### Scenario: Webhook com JWT sem tenant
- **Given** um POST a `/api/v1/garmin/webhook/<segredo>` com JWT válido sem `tenant_id`
- **When** o filtro de tenant rejeita a requisição
- **Then** nenhuma linha de log contém `<segredo>`

#### Scenario: Perfil de desenvolvimento
- **Given** os níveis de log do perfil `dev` (raiz em `DEBUG`)
- **When** chegam, pelo servidor real, um GET a `/api/public/founding-invites/<token>`, um GET a
  `/api/public/founding-invites/<token>/extra` e uma requisição com `<valor>` sensível na query string
- **Then** nenhuma linha de log, de nenhum logger, contém `<token>` nem `<valor>`

#### Scenario: Rota sensível inexistente
- **Given** um GET a `/api/public/founding-invites/<token>/extra`, que não casa com rota alguma
- **When** o handler de recurso inexistente responde `404`
- **Then** nenhuma linha de log contém `<token>`

## Requirement: A máscara não é contornável por codificação do caminho

Uma URI não canônica — que contenha `%`, `..`, `;`, `\` ou `//` — NÃO DEVE ter trecho algum gravado em
log: no lugar dela o log registra um marcador fixo.

#### Scenario: N8 — codificação simples, dupla e `..`
- **Given** uma URI de rota sensível com codificação percentual no prefixo ou no segmento sensível,
  com dupla codificação, ou com `..` no caminho
- **Then** nenhuma linha de log contém o valor sensível nas formas crua, decodificada ou parcialmente
  decodificada
- **And** o log registra o marcador fixo no lugar da URI, mantendo o método da requisição

## Requirement: A rota continua diagnosticável

Uma linha de log sobre rota mascarada DEVE manter o prefixo literal da rota, com o segmento sensível
substituído por `***`. Rota sem segredo DEVE ser logada sem alteração.

#### Scenario: Prefixo legível
- **Given** uma requisição a `/api/public/founding-invites/<token>`
- **Then** o log contém `/api/public/founding-invites/***`

#### Scenario: Sub-rota literal
- **Given** um POST a `/api/public/athlete-invites/aceitar`
- **Then** o log contém `/api/public/athlete-invites/aceitar`

#### Scenario: Rota comum
- **Given** uma requisição a `/api/v1/atletas`
- **Then** o log contém `/api/v1/atletas`

#### Scenario: N7 — query string continua fora do log
- **Given** uma requisição com parâmetro sensível na query string
- **Then** nenhuma linha de log contém o valor do parâmetro

## Requirement: Corpo de resposta de provedor externo não aparece em log

O backend NÃO DEVE gravar em log, nem embutir em mensagem de exceção propagada, o corpo de uma
resposta de erro de provedor externo. O log da falha DEVE registrar o status HTTP e a operação.

#### Scenario: N5 — falha na troca de token
- **Given** o endpoint de token do Strava respondendo `400` com `<marcador>` no corpo
- **When** o callback troca o `code` por token
- **Then** nenhuma linha de log contém `<marcador>`
- **And** a mensagem da exceção lançada não contém `<marcador>`
- **And** o log registra o status `400` e a operação `authorization_code`

#### Scenario: N6 — falha na renovação de token
- **Given** uma integração Strava com token a expirar e o endpoint de token respondendo erro com
  `<marcador>` no corpo
- **When** o serviço tenta renovar
- **Then** nenhuma linha de log contém `<marcador>`
- **And** o log registra a operação `refresh_token`
- **And** o efeito sobre a integração é o mesmo de antes da mudança

## Requirement: O log do handler global descreve a causa real

O rótulo de segurança de tenant DEVE ser emitido somente quando a causa é ausência de contexto de
tenant. O status e o corpo da resposta HTTP NÃO mudam.

#### Scenario: N9 — exceção de provedor atravessa o handler
- **Given** a falha de troca de token do Strava chegando ao handler global
- **Then** nenhuma linha de log contém `<marcador>`
- **And** nenhuma linha contém o rótulo `Contexto de tenant ausente`
- **And** o log identifica a classe da exceção e traz a mensagem dela, que registra status e operação
- **And** a resposta continua `403` com o mesmo corpo

#### Scenario: Ausência real de tenant
- **Given** uma requisição que chega a `TenantContext.getRequiredTenantId()` sem tenant
- **Then** o log contém o rótulo `SECURITY: Contexto de tenant ausente ou inválido`
- **And** a resposta é `403` com o mesmo corpo
