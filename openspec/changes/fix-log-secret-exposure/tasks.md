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

- [x] 0.1 Teste de integração curto que registra a ordem real dos filtros para uma rota de convite:
      rate-limit antes da cadeia de segurança, `StructuredLoggingFilter` depois (premissa 1).
- [x] 0.2 Verificar se um prefixo com codificação de URL (`/api/public/founding%2Dinvites/<token>`)
      chega ao controller ou é barrado pelo firewall do Spring Security (premissa 2), e se o
      rate-limit deixa de contar nesse caso. Registrar resultado e severidade no `proposal.md`,
      questão aberta 2 — **sem corrigir o rate-limit** (`D01`): confirmado, o achado vai ao Hermes
      para qualificação. Se comprometer diretamente um critério de aceite desta change, parar a task
      afetada e apresentar a dependência.
- [x] 0.3 Varrer `@PathVariable` das rotas públicas e todo log de `getRequestURI`/`getServletPath`/
      `getQueryString`/`getResourcePath`/`getRequestURL` em `src/main`; registrar o `grep` e confirmar que os três prefixos e os quatro
      call sites (três filtros e o handler de recurso inexistente) são a lista completa (premissa 4).
- [x] 0.4 Se 0.1–0.3 contradisserem o `design.md`, **parar e reavaliar** antes do bloco 1.
- [x] 0.5 (`D03`) Medir, com servidor embarcado (`DispatcherServlet` real, não `MockMvc`) e os níveis
      do perfil `dev`, quais loggers emitem o caminho, a query ou o corpo do `404` das rotas desta
      change: convite, query sensível, rota sensível inexistente e prefixo codificado. Registrar
      loggers e linhas no `design.md`. Emissor fora de `org.springframework.web` → **parar e
      apresentar**.
- **Validação:** premissas 1, 2 e 4 do proposal respondidas por escrito; `./mvnw clean test`
- **Resultado (2026-12-10, servidor embarcado, `fix/fix-log-secret-exposure`):**
  - 0.1 confirmada: 12 GETs de convite com limite 10 → 10 `request_started` e duas `429` sem linha do
    filtro de log; o rate-limit roda antes.
  - 0.2 **confirmada**: `/api/public/athlete%2Dinvites/<token>` chega ao controller (`404` "Convite
    inválido ou expirado") e 14 chamadas seguidas não recebem `429` com limite 10. `%74<token>` e
    `x/../<token>` no segmento contam no limite; `..%2F` dá `400`; `;` e `//` dão `401`. Não
    compromete critério desta change (o log vira marcador). Encaminhar ao Hermes (`D01`).
  - 0.3: quatro call sites de log de caminho (três filtros + `handleNoResourceFound`); segredo em
    caminho só nos três prefixos.
  - 0.4: sem contradição com o design. Observação: na cadeia real a `NoResourceFoundException` é
    resolvida pelo `ProblemDetailsExceptionHandler` do Spring Boot, não pelo `GlobalExceptionHandler`
    — o handler da aplicação não é alcançado hoje; a máscara nele fica como defesa.
  - 0.5: com raiz em `DEBUG`, emitem o caminho `DispatcherServlet`, `ResourceHttpRequestHandler`,
    `ExceptionHandlerExceptionResolver` e `HttpEntityMethodProcessor` (todos sob
    `org.springframework.web`) **e `org.apache.catalina.webresources.Cache`** — este só para rota
    inexistente sob prefixo sensível. Query: só o `DispatcherServlet`. Emissor fora de
    `org.springframework.web` → critério de parada da 1.12 acionado para esse cenário.

## 1. Máscara de caminho (GAP-183 — A1, A2, A5, A6)

- [x] 1.1 Teste primeiro (`N2`, `N3`): GET a cada rota de convite com token sintético — nenhuma linha
      capturada contém o token; a linha contém `<prefixo>***`.
- [x] 1.2 Teste primeiro (`A6`): `/api/public/athlete-invites/aceitar` e `/api/v1/atletas` saem
      intactas; `N7` — query string continua fora do log.
- [x] 1.3 Teste primeiro (`N8`), parametrizado sobre `uriParaLog`: codificação no prefixo, no
      segmento, dupla codificação, `..`, `;`, `\` e `//` — a saída é o marcador fixo. Asserção sobre
      as formas crua, decodificada e parcialmente decodificada.
- [x] 1.4 Implementar em `StructuredLoggingFilter.uriParaLog`: três prefixos, exceção literal
      `aceitar`, marcador fixo para URI não canônica, sem decodificar (design D1).
- [x] 1.5 Teste primeiro (`N1`, `N4`): rate-limit estourado no webhook — a linha
      `Rate-limit excedido` não contém o segredo e contém `/api/v1/garmin/webhook/***`; idem com
      webhook desligado.
- [x] 1.6 `PublicEndpointRateLimitFilter:141` passa a logar via `uriParaLog`. O casamento de rota
      (`politicaDe`) não muda.
- [x] 1.7 Teste primeiro: webhook com JWT sem `tenant_id` — o log de rejeição não contém o segredo.
- [x] 1.8 `JwtTenantFilter:95, 114, 147` passam a logar via `uriParaLog`.
- [x] 1.9 Teste primeiro: GET a `/api/public/founding-invites/<token>/extra` — o `WARN` de recurso
      inexistente não contém o token; `uriParaLog` casa o prefixo com e sem barra inicial; incluir um caso com prefixo
      codificado.
- [x] 1.10 `GlobalExceptionHandler.handleNoResourceFound` loga via `uriParaLog` (corpo da resposta
      inalterado).
- [x] 1.11 Teste pela cadeia real (servidor embarcado em vez de `MockMvc` — cobre Tomcat e o
      `DispatcherServlet` real; níveis do perfil `cloud`): `N2`, `N3`,
      `N7` e a rota sensível inexistente — inspecionar mensagem, MDC e throwable de cada evento.
- [x] 1.12 (`D03`, opção A) Teste primeiro, com servidor embarcado e os níveis de `dev`: convite,
      query sensível, rota sensível inexistente e prefixo codificado — nenhum logger emite o token
      nem o valor (mensagem, MDC e throwable). Asserção separada: `application-dev.yml` declara
      `org.springframework.web` em `INFO`. Aplicar essa linha. **Parar e apresentar** se a correção
      exigir tocar `logback-spring.xml`, `application-cloud.yml` ou mais de um logger.
      **Concluída (2026-12-10):** a 0.5 achou um emissor fora de `org.springframework.web`
      (`org.apache.catalina.webresources.Cache`, rota inexistente sob prefixo sensível); o impedimento
      foi apresentado e o fundador autorizou o segundo logger (`org.apache.catalina` em `INFO`), só em
      `application-dev.yml`. O IT de `dev` cobre convite, prefixo codificado, query, webhook e rota
      inexistente, e confere as duas linhas no arquivo.
- **Validação:** `./mvnw clean test`

## 2. Corpo de resposta do provedor (GAP-184 — A3, A6)

- [x] 2.1 Teste primeiro (`N5`): `WebClientResponseException` `400` com marcador sintético no corpo na
      troca de token — nenhuma linha capturada contém o marcador; a mensagem da exceção lançada (e a
      da `cause`) não contém o marcador; o log traz status e `authorization_code`.
- [x] 2.2 Teste primeiro (`N6`): mesma falha no caminho de renovação (`getValidToken` com token a
      expirar) — nenhuma linha contém o marcador; o log traz `refresh_token`; o efeito sobre a
      integração é o mesmo de antes (teste de caracterização — não afirmar desativação persistida).
- [x] 2.3 Implementar em `StravaOAuthServiceImpl`: `callTokenEndpoint` recebe a operação; log e
      mensagem com status + operação, sem corpo; linha 115 loga a classe da exceção (design D2).
- **Validação:** `./mvnw clean test`

## 3. Rótulo do handler global (GAP-184 — A4)

- [x] 3.1 Teste primeiro (`N9`): a exceção da falha de token do Strava atravessa o handler — o log
      não contém o marcador do corpo nem o rótulo de tenant, e traz classe e mensagem; a resposta
      segue `403` com o mesmo corpo.
- [x] 3.2 Teste primeiro: `TenantContext` vazio — o rótulo `SECURITY: Contexto de tenant ausente ou
      inválido` continua sendo emitido; resposta `403` com o mesmo corpo.
      (`GlobalExceptionHandlerTenantTest` existente continua verde sem edição.)
- [x] 3.3 Criar `TenantContextMissingException extends IllegalStateException`;
      `TenantContext.getRequiredTenantId()` passa a lançá-la com a mesma mensagem.
- [x] 3.4 `GlobalExceptionHandler`: handler dedicado (comportamento atual) + `handleIllegalState`
      com rótulo neutro, mantendo `ex.getMessage()` (design D3).
- **Validação:** `./mvnw clean test`

## 4. Regressão e entrega

- [x] 4.1 (`A5`) Conferir que cada teste de não exposição busca os três valores sintéticos no log
      capturado inteiro (logger raiz), não só na classe sob teste.
- [x] 4.2 (`A7`) `./mvnw clean verify` verde.
- [x] 4.3 Atualizar este `tasks.md` e o `proposal.md` (premissas e questões abertas com o resultado
      do bloco 0).
- **Validação:** `./mvnw clean verify`
- **Resultado (2026-12-10):** `./mvnw clean verify` verde — 15.593 testes unitários e 383 de integração,
  0 falhas (repetido verde depois do segundo logger). Uma rodada anterior teve 1 falha em `StravaActivityPullTest` (teste que não toca o código
  desta change); não reproduziu em 12 repetições (6 na branch, 6 em `develop`) nem na segunda rodada
  completa. Causa não identificada — tratar como intermitência a observar.

---

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

Engenharia concluída em 2026-12-11: PR backend #285 mergeado em `develop` (merge `d4ae47d3`). Deploy no
ambiente de testes não conferido. Os itens abaixo aguardam a autorização de execução do fundador
(`D02`); o prazo de 7 dias só começa a contar a partir dela.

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
