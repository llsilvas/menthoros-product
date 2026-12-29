**Tamanho:** S · **Trilha:** Full
**Iniciativa:** nenhuma — achado da auditoria de memória do backend no Railway (infraestrutura)
**Gaps:** nenhum
**Evidências:** HND-superficie-runtime-backend-20261228 · `menthoros-brain/20-Engineering/Railway Backend - Memoria (Audit 2026-12-28).md`

# Documentação da API fechada em produção e menos threads ociosas no backend

Onda 2 de 3 da auditoria de memória. Trilha Full apesar do tamanho: mexe em superfície exposta e nos
limites de threads de um serviço de produção único.

## Why

Em produção, `GET /api-docs` responde 200 sem credencial com 358 KB (medição de 2026-12-28): o mapa
completo da API fica público. O serviço também mantém 67 threads com CPU quase parada e carrega um
jar de agente OpenTelemetry que nunca é iniciado.

## What Changes

- Perfil `cloud`: documentação da API e Swagger UI desligados.
- Perfil `cloud`: mínimo de threads do Tomcat de 10 para 2. O scheduler fica como está (5).
- Os 6 executores `ThreadPoolTaskExecutor` passam a liberar as threads ociosas.
- `docker/Dockerfile.cloud`: event loop do Reactor Netty com 2 threads; GC com 2 threads paralelas
  e 1 concorrente; jar do agente OTel deixa de ser copiado.
- `docker-compose.cloud.yml`: sai o `JAVA_OPTS` que aponta para o jar (o `CMD` já o ignora).

## Impact

- Repositório: `menthoros-backend`. Sem API de negócio, schema, dependência ou contrato.
- O perfil `cloud` e o Dockerfile também servem o ambiente de testes: a documentação fecha lá também
  (a variável `API_DOCS_ENABLED=true` reabre o JSON e o Swagger UI juntos, sem deploy de código).
- **Só a parte de imagem depende de `limit-backend-jvm-heap`** (onda 1), porque as duas editam o mesmo
  `CMD`. A configuração do perfil `cloud`, que fecha a documentação, pode sair antes.
- Efeito de memória só é atribuível a esta onda com a onda 1 já medida.
- Rotina do treinador: nada muda. Enabler de custo e de superfície exposta.
- Rollback: redeployar o deployment anterior no Railway; depois reverter por PR.

### Non-goals

- Heap, metaspace, memória direta, code cache e log de GC (onda 1).
- Limite de memória do serviço e variáveis do Railway (onda 3).
- Autenticação do `springdoc` fora de produção; remoção das rotas de `public-paths`.
- Máximo de threads e fila de aceitação do Tomcat, pool do scheduler (ver `design.md`), filas dos executores.
- `Dockerfile`, `Dockerfile.multi-tenancy`, `Dockerfile.local`, Keycloak.

## Critérios de aceite

- **A1** — Given o serviço em produção, When um pedido anônimo chama `/api-docs`, `/swagger-ui.html`,
  `/swagger-ui/index.html` ou `/v3/api-docs`, Then a resposta é 404 e não traz o documento.
- **A2** — Given o perfil `dev` ou `local`, When se pede `/api-docs` sem credencial, Then responde 200
  com o documento.
- **A3** — Given a mudança, Then `./mvnw clean verify` passa, inclusive `LotePlanosFundadorasIT`
  (lote de planos junto com geração interativa).
- **A4** — Given o container de produção, Then `/app` não tem `opentelemetry-javaagent.jar`.
- **A5** — Given o `CMD` e o perfil `cloud` desta change, When o serviço está ocioso há 30 minutos
  (sem requisição de usuário nem lote; os jobs agendados seguem), Then os executores não retêm
  threads, e a contagem de threads do processo Java é registrada contra a meta abaixo.

## Meta (não bloqueia deploy nem causa rollback)

Menos de 40 threads ociosas. Decidido pelo fundador em 2026-12-29: A1 é a entrega principal; se a
contagem passar de 40, registra-se o número e os nomes, sem apertar mais os limites.

## Métrica de sucesso

Rotas de documentação fechadas em produção, sem erro de atendimento em 7 dias. Threads ociosas (hoje
67) com meta de menos de 40. Não há meta de memória: o ganho é hipótese (ver abaixo). Não há métrica direta
de rotina do treinador; a condição é que ela não piore.

## Premissas conferidas (backend `41dceb9`, 2026-12-29)

| Premissa | Evidência |
|---|---|
| `springdoc` ligado no perfil base; `cloud` não sobrescreve | `application.yml:138-146`; `application-cloud.yml` sem `springdoc` |
| Rotas de documentação sem autenticação | `application.yml:362-369`; `config/core/CoreSecurityConfig.java:43-44` |
| Rota desligada responde 404, não 500 | `exception/handler/GlobalExceptionHandler.java:388` |
| Sem configuração de threads do Tomcat; scheduler com 5 | `application.yml:36-43` |
| 6 `ThreadPoolTaskExecutor` sem `allowCoreThreadTimeOut` | `config/external/{WorkoutAnalysis,IntervalsIcuPush,WeeklyFocus,WaitlistNotification,StravaWebhook}AsyncConfig.java`, `LLMConfig.java` |
| Lote de planos usa virtual thread por tarefa | `config/external/BatchPlanAsyncConfig.java:26` |
| Jar do OTel copiado e nunca iniciado | `docker/Dockerfile.cloud:41,62-71` |
| `generate:api` do front usa o backend local | `menthoros-front` `package.json:11` |

**Correção ao handoff:** o Tomcat cria threads sob demanda. Baixar o máximo para 50 não reduz thread
ociosa; o que reduz é o mínimo (`min-spare`).

### Medição local (2026-12-29)

Jar de `41dceb9`, Postgres descartável, `-XX:ActiveProcessorCount=8`, credenciais fictícias, macOS,
`jstack` 100 s após a subida.

| Cenário | Threads | `/api-docs` |
|---|---|---|
| Hoje | 58 | 200 (366.633 bytes) |
| Docs desligadas, `min-spare` 4, Reactor 2, scheduler 2 | 43 | 404 |
| Idem, mais GC paralelo 2 e concorrente 1 | 36 | 404 |
| **Proposto:** docs desligadas, `min-spare` 2, Reactor 2, GC 2/1, scheduler 5 | **37** | 404 |

Os executores ainda não tinham rodado: em uso, retêm até
9 threads se não as liberarem. Produção mostra 67, 9 acima do local; a origem não foi confirmada.
A memória residente local variou sem padrão entre execuções (694 a 1.020 MB) e **não serve** de
evidência de ganho.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| A meta de 40 não é atingida em produção: margem de 3 threads e 9 de diferença não explicados. | Explicar a diferença pelo thread dump antes do deploy (V1) e registrar o resultado. |
| A configuração chega à produção antes do V1 e mistura as medições das duas ondas. | V1 é condição para promover `develop` → `main` com esta change; a trava é manual e fica no card do Kanban. |
| Menos threads de GC alongam as pausas. | V4 reprova pausa acima de 200 ms (meta padrão do G1) que não existia antes: saem as duas flags de GC. |
| Strava, intervals.icu e Garmin passam a dividir 2 event loops; o `LotePlanosFundadorasIT` usa IA simulada e não exercita isso. | Os `.block()` ficam nos chamadores, não nos loops; conferir um sync de cada integração (V3). |
| Documentação fechada também no ambiente de testes surpreende quem a usava lá. | Variável `API_DOCS_ENABLED=true` no ambiente de testes. |

## Open Questions & Assumptions

| Item | Recomendação | Quem responde |
|---|---|---|
| Jar do OTel: remover ou ligar o agente? | decidido pelo fundador em 2026-12-29: a imagem sai sem o OTel | resolvido |
| O ambiente de testes precisa da documentação aberta? | decidido pelo fundador em 2026-12-29: não; reabre por variável se precisar | resolvido |
| Limitar as threads de GC no `CMD` é aceitável para buscar a meta? Sem isso o piso medido é 43. | aceitar; V4 as remove se as pausas piorarem, e a meta deixa de ser atingida | engenharia (DoR) |
| Quais são as 9 threads a mais em produção? | executores já usados; confirmar com o dump | engenharia (V1) |
| Hipótese não medida: menos threads e sem `springdoc` baixam a memória residente. | não prometer | engenharia, na validação |
| Premissa: `LotePlanosFundadorasIT` é o cenário de pico coberto. Não há teste de carga por HTTP; o máximo do Tomcat não muda. | aceitar | engenharia (DoR) |
