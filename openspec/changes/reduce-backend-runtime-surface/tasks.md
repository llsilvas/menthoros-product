## 1. Configuração (não depende da onda 1)

- [x] 1.1 Teste que carrega os YAML e exige: no `cloud`, documentação desligada e `min-spare` 2; em
  `dev` e `local`, nada sobrescreve o `springdoc` ligado do perfil base (A2). Depois a configuração.
  verify: `./mvnw clean test`
- [x] 1.2 Teste com contexto completo (`@SpringBootTest`): com o `springdoc` desligado, as rotas do A1
  respondem 404 sem credencial (MockMvc); com o padrão, `/api-docs` responde 200 (A2); com o perfil `cloud` e
  `API_DOCS_ENABLED=true`, a configuração liga JSON e UI.
  verify: `./mvnw clean verify`
- [x] 1.3 `allowCoreThreadTimeOut(true)` nos 6 executores, com um teste para cada um dos seis (A5).
  verify: `./mvnw clean test`

QA da seção 1 (2026-12-29): o springdoc liga com qualquer valor diferente de `false`, então o
`${API_DOCS_ENABLED:false}` do `design.md` reabria a documentação com a variável vazia. O YAML passou a
converter todo valor diferente de `true` em `false` (commit `a04ce59`).

## 2. Imagem (depois de `limit-backend-jvm-heap` em `develop`)

- [ ] 2.1 Com `limit-backend-jvm-heap` já em `develop`, acrescentar ao `CMD` as flags de Reactor e GC e
  remover o `COPY` do agente.
  verify: `docker build -f docker/Dockerfile.cloud .`; container sobe e `ls /app` não lista o jar.
- [ ] 2.2 Remover o `JAVA_OPTS`/`OTEL_*` morto do `docker-compose.cloud.yml`.
  verify: `docker compose -f docker-compose.cloud.yml config`
- [ ] 2.3 Contar as threads do container local ocioso, antes e depois de exercitar os executores.
  verify: registrar no PR o número e os nomes (`cat /proc/<pid-java>/task/*/comm`); menos de 40 é meta,
  não bloqueia. Guardar as duas saídas como evidência da medição.

## Notas do DoR (rodada 2)

- "Event loop" e threads de GC são criadas sob demanda: ler os limites de 2 do delta como "no máximo 2".

## Validação pós-deploy

- [x] V1 (engenharia, antes de promover para `main`) Nomes das threads do serviço atual, por SSH:
  `cat /proc/<pid-java>/task/*/comm` (a imagem é JRE, sem `jstack`), explicando a diferença para as 58
  threads medidas localmente.
  **2027-01-01** (testes, `ccbfe82`, `railway ssh`, serviço recém-acordado): `java` com 50 threads (58 no
  local), RSS 677 MB. Nomes: 8 reactor-http, 8 GC, 5 scheduler, Tomcat, compiladores, Hikari, threads de
  sistema da JVM. A diferença para o local não foi decomposta thread a thread.
- [ ] V2 (engenharia, no deploy) Testes: rotas do A1 respondem 404; `/app` sem o jar; contagem de
  threads ocioso e após um lote (A4, A5).
- [ ] V3 (engenharia, 7 dias) Produção: A1, A4, A5 e a contagem contra a meta, antes e depois de um lote
  (sem lote em 7 dias, medir no ambiente de testes e repetir no primeiro de produção); sem erro de atendimento; um sync concluído de
  Strava, intervals.icu e Garmin; smoke do treinador (dashboard, revisar e aprovar uma semana).
- [ ] V4 (engenharia, 7 dias; exige a onda 1 há pelo menos 7 dias em produção, e este deploy entra na
  janela de 30 dias do V6 dela) Comparar as linhas `Pause` do log de GC do deployment (Railway, ligado pelo
  `-Xlog:gc` de `limit-backend-jvm-heap`) com as dos 7 dias anteriores a este deploy. Pausa acima de
  200 ms sem equivalente na base remove as flags de GC.
