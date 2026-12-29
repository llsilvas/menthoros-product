## 1. Configuração (não depende da onda 1)

- [ ] 1.1 Teste que carrega os YAML e exige: no `cloud`, documentação desligada e `min-spare` 2; em
  `dev` e `local`, nada sobrescreve o `springdoc` ligado do perfil base (A2). Depois a configuração.
  verify: `./mvnw clean test`
- [ ] 1.2 Teste web com as três propriedades do `springdoc` desligadas: as rotas do A1 respondem 404
  sem credencial; com o padrão, `/api-docs` responde 200 (A2).
  verify: `./mvnw clean verify`
- [ ] 1.3 `allowCoreThreadTimeOut(true)` nos 6 executores, com teste por executor.
  verify: `./mvnw clean test`

## 2. Imagem (depois de `limit-backend-jvm-heap` em `develop`)

- [ ] 2.1 Com `limit-backend-jvm-heap` já em `develop`, acrescentar ao `CMD` as flags de Reactor e GC e
  remover o `COPY` do agente.
  verify: `docker build -f docker/Dockerfile.cloud .`; container sobe e `ls /app` não lista o jar.
- [ ] 2.2 Remover o `JAVA_OPTS`/`OTEL_*` morto do `docker-compose.cloud.yml`.
  verify: `docker compose -f docker-compose.cloud.yml config`
- [ ] 2.3 Contar as threads do container local ocioso, antes e depois de exercitar os executores.
  verify: menos de 40 em `ls /proc/<pid-java>/task`; registrar o número no PR.

## Validação pós-deploy

- [ ] V1 (engenharia, antes do deploy em produção) Thread dump do serviço atual, por nome, explicando a
  diferença para as 58 threads medidas localmente.
- [ ] V2 (engenharia, no deploy) Testes: rotas do A1 respondem 404; `/app` sem o jar; contagem de
  threads ocioso e após um lote (A4, A5).
- [ ] V3 (engenharia, 7 dias) Produção: A1, A4 e A5; sem erro de atendimento; um sync concluído de
  Strava, intervals.icu e Garmin; smoke do treinador (dashboard, revisar e aprovar uma semana).
- [ ] V4 (engenharia, 7 dias) Nenhuma pausa de GC acima de 200 ms que não existisse na onda 1; se houver,
  remover as flags de GC.
