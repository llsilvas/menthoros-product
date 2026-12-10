# Tasks: fix-log-secret-exposure

`IMPLEMENTATION_AUTHORIZATION = GRANTED` pelo fundador em 2026-12-10 — implementação e testes locais.
Merge, deploy em produção, a seção de validação pós-deploy e fechamento de gap **não** estão
autorizados aqui.

TDD (teste primeiro). Em `apps/menthoros-backend`, no worktree da change:

- **Inner loop:** `./mvnw clean test`
- **Gate de entrega:** `./mvnw clean verify`

Branch: `fix/fix-log-secret-exposure`, criada pelo `/menthoros-workflow:implement init`.
Todo valor de segredo, token ou corpo usado em teste é sintético. Nada roda contra produção.

---

## 0. Verificar as premissas antes de escrever a correção

- [ ] 0.1 Teste de integração curto que registra a ordem real dos filtros para uma rota de convite:
      rate-limit antes da cadeia de segurança, `StructuredLoggingFilter` depois (premissa 1).
- [ ] 0.2 Verificar se um prefixo com codificação de URL (`/api/public/founding%2Dinvites/<token>`)
      chega ao controller ou é barrado pelo firewall do Spring Security (premissa 2), e se o
      rate-limit deixa de contar nesse caso. Registrar resultado e severidade no `proposal.md`,
      questão aberta 2 — **sem corrigir o rate-limit** (`D01`): confirmado, o achado vai ao Hermes
      para qualificação. Se comprometer diretamente um critério de aceite desta change, parar a task
      afetada e apresentar a dependência.
- [ ] 0.3 Varrer `@PathVariable` das rotas públicas e todo log de `getRequestURI`/`getServletPath`/
      `getQueryString`/`getResourcePath`/`getRequestURL` em `src/main`; registrar o `grep` e confirmar que os três prefixos e os quatro
      call sites (três filtros e o handler de recurso inexistente) são a lista completa (premissa 4).
- [ ] 0.4 Se 0.1–0.3 contradisserem o `design.md`, **parar e reavaliar** antes do bloco 1.
- [ ] 0.5 (`D03`) Medir, com servidor embarcado (`DispatcherServlet` real, não `MockMvc`) e os níveis
      do perfil `dev`, quais loggers emitem o caminho, a query ou o corpo do `404` das rotas desta
      change: convite, query sensível, rota sensível inexistente e prefixo codificado. Registrar
      loggers e linhas no `design.md`. Emissor fora de `org.springframework.web` → **parar e
      apresentar**.
- **Validação:** premissas 1, 2 e 4 do proposal respondidas por escrito; `./mvnw clean test`

## 1. Máscara de caminho (GAP-183 — A1, A2, A5, A6)

- [ ] 1.1 Teste primeiro (`N2`, `N3`): GET a cada rota de convite com token sintético — nenhuma linha
      capturada contém o token; a linha contém `<prefixo>***`.
- [ ] 1.2 Teste primeiro (`A6`): `/api/public/athlete-invites/aceitar` e `/api/v1/atletas` saem
      intactas; `N7` — query string continua fora do log.
- [ ] 1.3 Teste primeiro (`N8`), parametrizado sobre `uriParaLog`: codificação no prefixo, no
      segmento, dupla codificação, `..`, `;`, `\` e `//` — a saída é o marcador fixo. Asserção sobre
      as formas crua, decodificada e parcialmente decodificada.
- [ ] 1.4 Implementar em `StructuredLoggingFilter.uriParaLog`: três prefixos, exceção literal
      `aceitar`, marcador fixo para URI não canônica, sem decodificar (design D1).
- [ ] 1.5 Teste primeiro (`N1`, `N4`): rate-limit estourado no webhook — a linha
      `Rate-limit excedido` não contém o segredo e contém `/api/v1/garmin/webhook/***`; idem com
      webhook desligado.
- [ ] 1.6 `PublicEndpointRateLimitFilter:141` passa a logar via `uriParaLog`. O casamento de rota
      (`politicaDe`) não muda.
- [ ] 1.7 Teste primeiro: webhook com JWT sem `tenant_id` — o log de rejeição não contém o segredo.
- [ ] 1.8 `JwtTenantFilter:95, 114, 147` passam a logar via `uriParaLog`.
- [ ] 1.9 Teste primeiro: GET a `/api/public/founding-invites/<token>/extra` — o `WARN` de recurso
      inexistente não contém o token; `uriParaLog` casa o prefixo com e sem barra inicial; incluir um caso com prefixo
      codificado.
- [ ] 1.10 `GlobalExceptionHandler.handleNoResourceFound` loga via `uriParaLog` (corpo da resposta
      inalterado).
- [ ] 1.11 Teste pela cadeia real (`MockMvc` com os filtros, níveis do perfil `cloud`): `N2`, `N3`,
      `N7` e a rota sensível inexistente — inspecionar mensagem, MDC e throwable de cada evento.
- [ ] 1.12 (`D03`, opção A) Teste primeiro, com servidor embarcado e os níveis de `dev`: convite,
      query sensível, rota sensível inexistente e prefixo codificado — nenhum logger emite o token
      nem o valor (mensagem, MDC e throwable). Asserção separada: `application-dev.yml` declara
      `org.springframework.web` em `INFO`. Aplicar essa linha. **Parar e apresentar** se a correção
      exigir tocar `logback-spring.xml`, `application-cloud.yml` ou mais de um logger.
- **Validação:** `./mvnw clean test`

## 2. Corpo de resposta do provedor (GAP-184 — A3, A6)

- [ ] 2.1 Teste primeiro (`N5`): `WebClientResponseException` `400` com marcador sintético no corpo na
      troca de token — nenhuma linha capturada contém o marcador; a mensagem da exceção lançada (e a
      da `cause`) não contém o marcador; o log traz status e `authorization_code`.
- [ ] 2.2 Teste primeiro (`N6`): mesma falha no caminho de renovação (`getValidToken` com token a
      expirar) — nenhuma linha contém o marcador; o log traz `refresh_token`; o efeito sobre a
      integração é o mesmo de antes (teste de caracterização — não afirmar desativação persistida).
- [ ] 2.3 Implementar em `StravaOAuthServiceImpl`: `callTokenEndpoint` recebe a operação; log e
      mensagem com status + operação, sem corpo; linha 115 loga a classe da exceção (design D2).
- **Validação:** `./mvnw clean test`

## 3. Rótulo do handler global (GAP-184 — A4)

- [ ] 3.1 Teste primeiro (`N9`): a exceção da falha de token do Strava atravessa o handler — o log
      não contém o marcador do corpo nem o rótulo de tenant, e traz classe e mensagem; a resposta
      segue `403` com o mesmo corpo.
- [ ] 3.2 Teste primeiro: `TenantContext` vazio — o rótulo `SECURITY: Contexto de tenant ausente ou
      inválido` continua sendo emitido; resposta `403` com o mesmo corpo.
      (`GlobalExceptionHandlerTenantTest` existente continua verde sem edição.)
- [ ] 3.3 Criar `TenantContextAusenteException extends IllegalStateException`;
      `TenantContext.getRequiredTenantId()` passa a lançá-la com a mesma mensagem.
- [ ] 3.4 `GlobalExceptionHandler`: handler dedicado (comportamento atual) + `handleIllegalState`
      com rótulo neutro, mantendo `ex.getMessage()` (design D3).
- **Validação:** `./mvnw clean test`

## 4. Regressão e entrega

- [ ] 4.1 (`A5`) Conferir que cada teste de não exposição busca os três valores sintéticos no log
      capturado inteiro (logger raiz), não só na classe sob teste.
- [ ] 4.2 (`A7`) `./mvnw clean verify` verde.
- [ ] 4.3 Atualizar este `tasks.md` e o `proposal.md` (premissas e questões abertas com o resultado
      do bloco 0).
- **Validação:** `./mvnw clean verify`

---

## Validação pós-deploy

Decisão `D02`. Ambiente: **testes (`develop`, Railway)** — nunca produção. Só valores sintéticos,
nenhuma credencial real. **A execução depende de autorização específica do fundador.** Concluir esta
seção não fecha `GAP-183` nem `GAP-184`: fechamento é decisão registrada no G5.
Prazo de cada item: 7 dias depois do deploy em `develop`, contados da autorização de execução.

- [ ] 5.1 (`A2`, `A6`) · testes · backend — GET a `/api/public/founding-invites/<token sintético>` e
      a `/api/public/athlete-invites/<token sintético>`; no log do serviço, as linhas da requisição
      trazem `<prefixo>***` e a busca pelo token devolve zero.
- [ ] 5.2 (`A1`) · testes · backend — POSTs a `/api/v1/garmin/webhook/<valor sintético>` acima do
      limite; a linha `Rate-limit excedido` traz `/api/v1/garmin/webhook/***` e a busca pelo valor
      devolve zero.
- [ ] 5.3 (`A3`, `A4`) · testes · backend — callback do Strava com `code` sintético inválido para um
      atleta de teste; o log traz status e operação, sem corpo de resposta e sem o rótulo de tenant.
      Pré-requisito: um atleta existente no ambiente de testes e o app Strava de testes configurado —
      a chamada vai ao Strava real, que recusa o `code`.
- [ ] 5.4 Registrar em cada item a data, o commit implantado e o resultado da busca.
