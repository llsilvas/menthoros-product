# Proposal: fix-log-secret-exposure

**Tamanho:** S · **Trilha:** Full (superfície de segurança — o que entra em log de produção — e
incerteza de design no tratamento de URI não canônica e na separação do handler de `IllegalStateException`.
Backend-only, sem migration, sem mudança de contrato de API. O portfólio estimou `XS`; a medição no
código dá `S` — ver "Complexidade determinada")
**Iniciativa:** INI-06
**Gaps:** GAP-183, GAP-184
**Decisões:** D10 (severidade `P2` do GAP-183), R86-D08, G7-D04 alternativa B
**Evidências:** HND-INI-06-20261210 (menthoros-brain `11f6e3a`), EV-20261206-513, EV-20261206-514, EV-20261206-515, EV-20261206-516, EV-20261206-517, EV-20261206-518, RV-018, RV-019, RV-020, RV-046, T4, T5, T6

## Status

- Proposta inicial (2026-12-10) — aguardando DoR em `/menthoros-workflow:implement init`.
- Origem: Engineering Handoff `HND-INI-06-20261210`
  (`menthoros-brain/10-Product/Engineering Handoffs/INI-06/HND-INI-06-20261210.md`), publicado no
  commit `11f6e3a29f6f9b2a607f1db3552dc4b3ade71c79` do `menthoros-brain`; SHA-256 do arquivo
  `cf7e706a2e1def6a1286b4579a44517b39a0bd1cd7ae145ef0e3a75bb8d03cf5` (cópia local = `origin/master`).
  O hash foi conferido entre a cópia local e o blob remoto; **não** foi comparado com um hash
  independente informado pelo Hermes.
- **`IMPLEMENTATION_AUTHORIZATION = GRANTED`** pelo fundador em 2026-12-10, com a classificação
  S · Full e o change-id aprovados. Alcance: implementação e testes locais em worktree dedicado. Fora
  da autorização: merge, deploy em produção, execução da validação pós-deploy (autorização
  específica) e fechamento de gap — nenhum gap é fechado por esta spec nem pelo merge.
- Decisões do fundador (2026-12-10), detalhadas em "Decisões do fundador":
  `D01` rate-limit, `D02` validação pós-deploy, `D03` log `DEBUG`, `D04` exposição histórica.
- Nenhum incidente é declarado. O que existe é mecanismo confirmado em código e reprodução local.

## Decisões do fundador (2026-12-10)

- **D01 — Rate-limit e codificação do prefixo.** Investigar no bloco 0. Confirmado o mecanismo,
  registrar a evidência e encaminhar ao Hermes para qualificação. O escopo desta change **não** se
  amplia sozinho. Se o mecanismo comprometer diretamente um critério de aceite daqui, interromper a
  task afetada e apresentar a dependência.
- **D02 — Validação pós-deploy.** O `tasks.md` ganha a seção `## Validação pós-deploy`, em `develop`
  (ambiente de testes), com valores sintéticos e sem credencial real. A execução depende de
  autorização específica. Os gaps não se encerram com o merge.
- **D03 — Log `DEBUG`.** O requisito vale independentemente do perfil. Verificar se o log do Spring
  em `dev` expõe os valores das superfícies desta change e adotar a menor solução adequada, sem
  reformular a configuração de log. Ampliação material de escopo: apresentar o impedimento antes de
  seguir com a task afetada. **Complemento (2026-12-10, opção A):** o impedimento foi apresentado no
  DoR — o `DispatcherServlet` loga caminho e query em `DEBUG` por um caminho que a máscara não
  alcança — e o fundador autorizou a exceção pontual: logger `org.springframework.web` em `INFO`,
  só em `application-dev.yml`. **Segundo complemento (2026-12-10):** a medição da task 0.5 achou o
  cache de recursos do Tomcat emitindo o caminho de rota inexistente em `DEBUG`; o fundador autorizou
  o segundo logger, `org.apache.catalina` em `INFO`, no mesmo arquivo.
- **D04 — Exposição histórica.** Fora do escopo: rotação de credencial, purga de log, política de
  retenção e investigação de incidente em produção. Fica registrada a necessidade de avaliação
  posterior — sem declarar incidente nem exposição real de credencial válida.

## Why

Log de aplicação sai do perímetro do produto: fica persistido no provedor e pode ser exportado. Um
segredo que entra numa linha de log só sai dali por rotação — que hoje não existe (`GAP-171`, fora
desta change).

Dois defeitos, medidos no `develop` do backend:

1. **Segredo que viaja no caminho da URL é logado cru (`GAP-183`).** A máscara existe
   (`StructuredLoggingFilter.uriParaLog`) e cobre um único prefixo — o webhook do Garmin. O filtro de
   rate-limit, que roda antes, loga o caminho sem máscara; e os dois convites públicos (fundador e
   atleta), cujo token também vai no caminho, não são mascarados em lugar nenhum.
2. **Corpo de resposta de provedor externo é logado (`GAP-184`).** Na falha de troca de token do
   Strava o corpo vai para o log em `ERROR`, é embutido na mensagem da exceção, e essa mensagem é
   logada de novo pelo handler global sob o rótulo "SECURITY: Contexto de tenant ausente ou
   inválido" — que atribui a falha a multi-tenancy e manda o diagnóstico para o lugar errado.

## Verificação no HEAD atual (handoff §5.1 e §7.4)

Repositório `llsilvas/menthoros-backend`, `origin/develop` em 2026-12-10 =
`ba4cd4c4ea7f385b39ef7805e383d79e0aa075c1` — **o mesmo commit da evidência**; zero commits depois
dele, nenhum PR aberto, e o único worktree ativo (`chore/rollback-openai-para-gpt4o`) não toca estes
arquivos. Leitura de código, sem execução.

| # | Mecanismo | Locator @ `ba4cd4c4` | Parecer |
|---|---|---|---|
| `M4`/`M6` | caminho cru no log do rate-limit | `PublicEndpointRateLimitFilter.java:141` | **APPLICABLE** |
| — | máscara cobre um único prefixo | `StructuredLoggingFilter.java:52`, `:109-111` | **APPLICABLE** |
| `M2` | corpo de erro do provedor em `ERROR` | `StravaOAuthServiceImpl.java:218-219` | **APPLICABLE** |
| — | corpo embutido na mensagem da exceção | `StravaOAuthServiceImpl.java:220-221` | **APPLICABLE** (é a origem do `M3` e do log da linha 115) |
| — | mensagem da exceção na renovação de token | `StravaOAuthServiceImpl.java:115` | **APPLICABLE** |
| `M3` | handler global repete a mensagem com rótulo de tenant | `GlobalExceptionHandler.java:354-359` | **APPLICABLE** |
| `M1` | query string em log | os filtros usam `getRequestURI()` | **NOT_APPLICABLE** — refutação confirmada; vira regressão a proteger (`N7`) |

**Inferência do handoff §4.3 — confirmada por leitura, e mais larga do que o enunciado.**
`application-cloud.yml:88-90` põe `root: warn`, mas `logback-spring.xml` declara
`<logger name="br.com.menthoros.backend.security" level="INFO"/>` para todos os perfis. O
`StructuredLoggingFilter` mora nesse pacote, então suas linhas `INFO` (`request_started`,
`request_completed`) **são emitidas no perfil `cloud`**. Consequência: o token de convite aparece em
log a cada consulta normal, não só ao estourar o rate-limit. É coerente com `T6`, que observou as
duas linhas `INFO` rodando em `cloud`.

**Achados adicionais da leitura** (não constam do handoff; marcados `INFERENCE`, sem execução):

- `JwtTenantFilter.java:95`, `:114` e `:147` também logam `getRequestURI()` cru. `/api/public/**` é
  isento desse filtro, mas `/api/v1/garmin/webhook/{segredo}` não: uma chamada ao webhook com um JWT
  sem `tenant_id` gravaria o segredo em `ERROR`. Mesmo mecanismo, mesma correção de uma linha —
  **dentro do escopo**.
- A máscara atual casa por `startsWith` sobre a URI **crua**. Um prefixo com codificação de URL
  (`/api/public/founding%2Dinvites/<token>`) não casa com a máscara e, ao que a leitura indica,
  continua roteando para o controller. É o caso que `N8` pede — **dentro do escopo, no que toca ao
  log**.
- O mesmo `startsWith` cru decide **se o rate-limit se aplica** (`PublicEndpointRateLimitFilter.java:114-127`).
  Se a inferência acima se confirmar, a codificação do prefixo também contorna o limite. Isso é outro
  defeito (controle de abuso, não higiene de log) — **fora do escopo**, registrado em "Open Questions"
  para decisão.
- `GlobalExceptionHandler.java:374` (`handleNoResourceFound`) loga `ex.getResourcePath()` em `WARN`.
  Um GET a `/api/public/founding-invites/<token>/extra` não casa com `/{token}` e cai nesse handler
  com o token no caminho — fora do alcance dos filtros. Achado do pre-mortem, confirmado por leitura
  — **dentro do escopo** (mais um call site da mesma função).
- No perfil `dev`, `application-dev.yml:88-90` põe `root: debug`, e o `DispatcherServlet` do Spring
  loga URI e query string em `DEBUG`. É log do framework, não do código da aplicação, e só existe em
  máquina de desenvolvimento — mas contradiz "nenhum perfil" do handoff §7.1 e limita a refutação de
  `M1`. **Dentro do escopo por decisão `D03`**: a task 0.5 mede e a 1.12 aplica a exceção pontual autorizada.
- `StravaOAuthServiceImpl.getValidToken` é `@Transactional` e lança `IllegalStateException` depois de
  desativar a integração (linhas 102-120): pelo padrão do Spring a exceção desfaz a transação, então
  a desativação provavelmente **não persiste**. Achado do pre-mortem, `INFERENCE`. Não é defeito de
  log — **fora do escopo**; a spec deixou de afirmar a desativação (`N6`). Ver "Open Questions" 8.
- `GlobalExceptionHandler.java:378` também devolve o caminho no **corpo da resposta** `404`. Não é
  log e quem recebe é quem enviou o caminho — **fora do escopo**, registrado para não parecer que o
  log é o único lugar onde o caminho reaparece.
- Só existe um uso de `getResponseBodyAsString()` em `src/main` (o do Strava). O cliente do
  intervals.icu já segue o padrão correto (`IntervalsIcuClientImpl.java:331-337`: status + operação,
  sem corpo) — é o padrão que esta change replica.

## What Changes

Tudo em `apps/menthoros-backend`. Detalhe e alternativas em `design.md`.

- **Uma função de mascaramento, usada por todo log de caminho.** `StructuredLoggingFilter.uriParaLog`
  (já `static`, já no pacote `security`) passa a cobrir os três prefixos com segredo no caminho —
  webhook Garmin, convite de fundador, convite de atleta — e a recusar URI não canônica: caminho com
  `%`, `..`, `;`, `\` ou `//` é logado como um marcador fixo, sem trecho algum da URI. `PublicEndpointRateLimitFilter`, `JwtTenantFilter` e o handler de recurso
  inexistente (`GlobalExceptionHandler.handleNoResourceFound`) passam a chamá-la em vez de logar o
  caminho cru. Nenhuma classe nova para isso.
- **A rota continua legível.** O prefixo fica; só o segmento sensível vira `***`
  (`/api/public/founding-invites/***`). A sub-rota literal `/api/public/athlete-invites/aceitar` não
  é mascarada.
- **Strava: status e operação, sem corpo.** O log da falha de token registra o status HTTP e a
  operação (`authorization_code` ou `refresh_token`); a mensagem da exceção deixa de embutir o corpo;
  o log da renovação deixa de depender de `ex.getMessage()`.
- **Handler global: o rótulo de tenant só para falha de tenant.** `TenantContext.getRequiredTenantId()`
  passa a lançar uma subclasse de `IllegalStateException`; o rótulo "SECURITY: Contexto de tenant…"
  fica só nela. As demais `IllegalStateException` são logadas com rótulo neutro, a classe e a
  mensagem — `ex.getMessage()` **fica** (handoff §5.4: não remover mensagem de toda exceção).
  **Status e corpo da resposta HTTP não mudam** em nenhum dos dois casos.

## Non-goals

- `GAP-171` (segredo em variável de ambiente, vault, rotação, falha de boot) — fora, por decisão do
  handoff §5.2 e §5.4.
- Alterar `application-cloud.yml`, `logback-spring.xml` ou `.gitignore`, e alterar nível de log fora
  da exceção pontual de `D03`: **dois** loggers (`org.springframework.web` e `org.apache.catalina`,
  para `INFO`) em `application-dev.yml`.
- "Sanitizar todo log" ou remover `ex.getMessage()` de toda exceção. O alvo é caminho de requisição
  e corpo de resposta de terceiro.
- Corrigir o casamento de rota do rate-limit (contorno por codificação) — outro defeito, outra change.
- Mudar o status que o callback do Strava devolve na falha (hoje `403` com corpo que fala em tenant).
  Fica enganoso para o cliente, mas é contrato de API; esta change conserta o log.
- Teste em produção, leitura de log de produção, deploy.
- Log fora da aplicação: log de acesso do nginx do front e do proxy do Railway, por onde o mesmo
  caminho trafega. Esta change cobre só o que o backend escreve — ver "Open Questions" 5.
- O que já foi gravado: linhas históricas no provedor não são tocadas — ver "Open Questions" 6.

## Critérios de aceite

Cada critério é verificado por teste automatizado com captura de log (`ListAppender`), em execução
local e com valores sintéticos. **Alcance da garantia (`D03`):** qualquer logger, nível e perfil,
para as superfícies desta change — incluído o log `DEBUG` do framework no perfil `dev`. `A1`–`A7` são os do handoff §7.2; os cenários `N1`–`N9` estão em
`specs/log-secret-hygiene/spec.md`.

- **A1** — *Given* um POST ao webhook do Garmin com segredo sintético no caminho, *when* o
  rate-limit é excedido, *then* nenhuma linha de log contém o segredo. (`N1`, `N4`)
- **A2** — *Given* um GET a `/api/public/founding-invites/{token}` ou
  `/api/public/athlete-invites/{token}` com token sintético, sem autenticação e sem exceder limite,
  *then* nenhuma linha de log, em nenhum nível, contém o token. (`N2`, `N3`)
- **A3** — *Given* o provedor respondendo erro com um marcador sintético no corpo, *when* a troca de
  token falha, *then* nenhuma linha de log e nenhuma mensagem de exceção propagada contém o marcador;
  o mesmo vale no caminho de renovação. (`N5`, `N6`)
- **A4** — *Given* a exceção dessa falha atravessando o handler global, *then* o log não contém o
  marcador **e** não contém o rótulo de tenant; *and given* `TenantContext` vazio, *then* o rótulo de
  tenant continua sendo emitido. (`N9`)
- **A5** — *Given* a execução conjunta dos cenários acima, *then* a busca pelos três valores
  sintéticos (segredo do webhook, token de convite, marcador do corpo) no log capturado devolve zero
  ocorrências — nas formas crua, decodificada e parcialmente decodificada. (`N8`)
- **A6** — *Given* qualquer linha de log que mencione uma rota mascarada, *then* ela contém o prefixo
  literal da rota seguido de `***`; *and* uma rota sem segredo é logada sem alteração; *and* a falha
  de token do Strava registra status HTTP e operação.
- **A7** — *Given* a suíte existente, *then* `./mvnw clean verify` continua verde, e a query string
  continua fora do log. (`N7`)

Mínimo da iniciativa — três testes de não exposição verdes — fica coberto por `A1`, `A2` e `A3`, cada
um com asserção própria.

## Métrica de sucesso

O que esta change consegue medir é o próprio critério de aceite: **zero ocorrências** dos três
valores sintéticos em log capturado, nos nove cenários negativos, em execução local. Isso prova o
mecanismo, não a exposição real — que continua `EVIDENCE_UNAVAILABLE` e só seria medida por uma
validação em ambiente (seção `## Validação pós-deploy`, decisão `D02`).

Esta change não move métrica de rotina do treinador, e não finge mover. A ligação é de confiança: o
link de convite que o treinador manda para o atleta carrega um token de uso único que, pela leitura
da configuração e pela reprodução local `T6`, é gravado em log a cada abertura.

## Complexidade determinada

| | Portfólio (G5-01 §6) | Medido nesta change |
|---|---|---|
| Tamanho | `XS`, até 4 h (`ROM`) | **S** |
| Trilha | — | **Full** |

Por que `S` e não `XS`: são 6 arquivos de produção alterados (os 3 filtros,
`StravaOAuthServiceImpl`, `GlobalExceptionHandler`, `TenantContext`) mais uma exceção nova, e 7 classes de
teste (4 existentes, 3 novas); `N6`, `N8` e `N9` não tinham reprodução e pedem teste novo; `N8` exige decidir o que fazer
com URI não canônica. Por que `Full`: é superfície de segurança e há duas decisões de design — critério do
`config.yaml`. Custo de engenharia: `UNKNOWN` (handoff §5.3 item 5 — não estimado).

Sem split: a change é pequena, e separar os dois gaps daria dois PRs sobre a mesma evidência.

## Impact

| Superfície | Volume |
|---|---|
| Arquivos de produção | 6 alterados + 1 exceção nova |
| Contrato de API | nenhum — status e corpo de resposta preservados |
| Banco / migration | nenhum |
| Configuração | duas linhas em `application-dev.yml` (loggers `org.springframework.web` e `org.apache.catalina` em `INFO`, decisão `D03`). `cloud` e `logback-spring.xml` intocados. Custo: sem `DEBUG` do Spring MVC em desenvolvimento local |
| Frontend | nenhum |
| Formato de log | linhas `request_started`/`request_completed` das rotas de convite passam a sair mascaradas; a linha de falha do Strava perde `body=`; `IllegalStateException` que não é de tenant muda de rótulo. Alerta ou dashboard que filtre por esses textos precisa de conferência — não há nenhum conhecido |

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Máscara larga demais apaga a rota e mata o diagnóstico | `A6` é critério, não detalhe: teste afirma o prefixo legível e que rota sem segredo sai intacta |
| Máscara contornável por codificação | URI não canônica não é interpretada: vira marcador fixo. Tabela de casos `N8` em teste parametrizado |
| Marcador fixo esconder rota legítima com `%` no caminho | as rotas da API usam UUID e literais; a linha mantém método e `request_id`. Se o marcador aparecer em tráfego legítimo, evoluir para normalização (design D1) |
| Perder o motivo exato que o Strava devolve no corpo — hoje é por ele que se distingue code reutilizado de client inválido | fica status + operação, padrão já aceito no intervals.icu; decisão reversível, ver "Open Questions" 1 |
| Subclasse de `IllegalStateException` quebrar `catch`/teste existente | é subclasse — quem captura `IllegalStateException` continua capturando; `GlobalExceptionHandlerTenantTest` é a rede |
| Outro ponto de log de caminho escapar da varredura | task de varredura no bloco 0, com o `grep` registrado — já ampliada para `getResourcePath()` depois que o pre-mortem achou o handler de recurso inexistente |
| Teste de filtro isolado ficar verde com vazamento na cadeia real (pre-mortem) | `N2`/`N3`/`N7` e a rota sensível inexistente rodam também pela cadeia MVC real (`MockMvc` com os filtros), com os níveis do perfil `cloud` |
| Aceite prometer comportamento que o código não tem (pre-mortem, `N6`) | `N6` exige não exposição e comportamento inalterado; não afirma desativação persistida |

## Open Questions & Assumptions

**Premissas assumidas**

1. A ordem real dos filtros é a que as anotações indicam: rate-limit antes da cadeia de segurança,
   `StructuredLoggingFilter` depois. **Confirmada em execução** (task 0.1, 2026-12-10).
2. Prefixo com codificação de URL roteia para o controller. **Confirmado em execução** (task 0.2):
   chega ao controller e **não conta no rate-limit** — achado a encaminhar ao Hermes (`D01`).
   O firewall do Spring Security barra só as formas com `..%2F` (`400`); `;` e `//` caem em `401`.
3. Nenhum alerta ou dashboard depende do texto das linhas que mudam.
4. Token de convite e segredo de webhook são os únicos segredos em caminho. A task 0.3 varre os
   `@PathVariable` de rotas públicas para confirmar.

**Questões levantadas e estado de cada uma**

1. **Motivo do erro do Strava — decisão já tomada pela engenharia, reversível.** A spec fixa status +
   operação (`A3`, `A6`, `N5`). Se o fundador preferir preservar o motivo, a alternativa é extrair do
   corpo os campos `errors[].resource/field/code` por allowlist: muda D2 e acrescenta um parser de
   conteúdo de terceiro, com teste próprio.
2. **Contorno do rate-limit por codificação de prefixo.** Achado de leitura, não verificado. O
   rate-limit das rotas de convite é a proteção contra enumeração de token; se o contorno existir, é
   defeito de abuso, não de log. **Decidido (`D01`):** a task 0.2 verifica e registra a evidência; se
   confirmar, o achado vai ao Hermes para qualificação e não é corrigido aqui.
3. **Resposta `403` "contexto de tenant ausente" para falha do Strava.** O log passa a dizer a
   verdade; a resposta HTTP continua enganosa. Corrigir é mudança de contrato — change própria.
4. **Validação pós-deploy — decidido (`D02`).** O `tasks.md` tem a seção `## Validação pós-deploy`,
   em `develop` (ambiente de testes), com valores sintéticos. É ela que cobre a camada "exposição
   efetiva", hoje `EVIDENCE_UNAVAILABLE`. A execução depende de autorização específica, e concluí-la
   não fecha gap sozinha.
5. **Log de borda.** O token de convite e o segredo do webhook também passam pelo proxy do Railway e,
   no caso do convite, pelo nginx do front. Se esses logs de acesso registram o caminho, a exposição
   persiste fora do backend. Não verificado; fora desta change.
6. **O que já foi logado.** A correção só impede exposição nova. Token de convite expira em 7 dias e é
   de uso único, então o risco decai sozinho. O segredo do webhook do Garmin não expira e não há
   rotação (`GAP-171`). **Decidido (`D04`):** rotação, purga, retenção e investigação de incidente
   ficam fora; a avaliação posterior fica registrada como necessária. Não se declara incidente nem
   exposição real de credencial válida.
7. **Log `DEBUG` do framework no perfil `dev` — decidido (`D03`, opção A).** O requisito vale para
   todo perfil. Exceção pontual autorizada: fixar em `INFO` o logger `org.springframework.web` em
   `application-dev.yml`. A task 0.5 mede os emissores; a 1.12 prova a correção.
8. **Desativação da integração Strava possivelmente desfeita por rollback.** Achado de leitura, não
   verificado, sem relação com log. Sugestão: registrar para triagem; não é tratado aqui.
