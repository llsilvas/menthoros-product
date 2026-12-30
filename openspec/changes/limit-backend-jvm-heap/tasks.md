# Tasks — limit-backend-jvm-heap

## 1. Flags da JVM (backend)

Ordem: 1.1 → 1.2 → 1.3. A 1.4 não depende do código, usa a imagem atual de `develop` e precisa
acontecer antes do merge; é manual (ambiente de testes).

- [x] 1.1 Trocar as flags do `CMD` de `docker/Dockerfile.cloud` pelas de `design.md`.
  verify: `git diff origin/develop...HEAD --stat` lista só `docker/Dockerfile.cloud`.
- [x] 1.2 Validar a imagem: `docker build -f docker/Dockerfile.cloud -t mth-jvm .` e
  `docker run --rm --memory=8g -e JDK_JAVA_OPTIONS=-XX:+PrintFlagsFinal mth-jvm`. Registrar os quatro
  valores efetivos: `MaxHeapSize`=1073741824, `MaxMetaspaceSize`=268435456,
  `MaxDirectMemorySize`=67108864, `ExitOnOutOfMemoryError`=true; e
  linhas de coleta com antes, depois e commitado (o boot pode falhar por falta de banco).
  verify: os quatro valores e o trecho do log de coleta colados sob esta task.
  **2026-12-29** (imagem local, `--memory=8g`, sem banco; o processo saiu com código 1, como previsto):
  `MaxHeapSize`=1073741824, `MaxMetaspaceSize`=268435456, `MaxDirectMemorySize`=67108864,
  `ExitOnOutOfMemoryError`=true; `ReservedCodeCacheSize`=251658240 (padrão). Log:
  `GC(2) Pause Young (Normal) (G1 Evacuation Pause) 16M->11M(129M) 2.704ms` e
  `GC(2) Metaspace: 3325K(3520K)->3325K(3520K)`.
- [x] 1.3 `./mvnw clean verify`.
  verify: `BUILD SUCCESS`, com os `*IT` executados.
  **2026-12-29:** `BUILD SUCCESS`; 16.147 testes unitários (490 ignorados) e 531 `*IT`, sem falhas.
- [ ] 1.4 Antes do merge, em `develop`: registrar a duração da **carga padrão** (2 lotes simultâneos de
  20 atletas, um por assessoria, modo `PROXIMA_SEMANA`, com `gerados` = 40 e `erros` = 0; durante os
  lotes, um upload de `.fit` e uma análise pós-treino, que também precisam concluir). A duração vai
  do primeiro envio até o último job concluir. Registrar a latência média das chamadas ao LLM no
  ledger de custo. Conferir também o limite de memória do serviço, a retenção de log, se
  `BATCH_PLAN_LLM_*` é igual a `production` e se há start command ou `JAVA_TOOL_OPTIONS` no serviço.
  Anotar também se o Railway oferece Rollback (imagem pronta) para o deployment anterior e quanto
  leva um redeploy.
  Sem 40 atletas elegíveis em duas assessorias, parar e reportar.
  verify: duração, contadores, latência e as quatro conferências registrados sob esta task.

## Validação pós-deploy

Responsável por V1 a V7: quem faz o deploy. Prazos contam da data do deploy; um deploy de outra change
não zera a janela. Exportar o log de cada deployment do período, inclusive antes de cada novo deploy.
V1 e V2 antes do V3; V4 no dia do deploy; V5 no primeiro ciclo com lote. Antes de qualquer redeploy
de rollback, conferir se um deploy posterior trouxe migration.

- [ ] V1 (A1) · `develop`, backend: boot completo, o log do deployment mostra as linhas de GC;
  registrar o metaspace.
- [ ] V2 (A5) · `develop`, backend: geração de plano, análise pós-treino e ingestão (upload de um `.fit`) funcionam.
- [ ] V3 (A5) · `develop`, backend, **antes de promover a `main`**: repetir a carga padrão (1.4). Passa só
  com `gerados` = 40, `erros` = 0, sem Full GC e sem `OutOfMemoryError`, `OutOfDirectMemoryError`, `direct buffer memory` ou `of direct memory` no log (busca sem diferenciar maiúsculas), heap após coleta ≤ 768 MiB (o `M` do log de GC),
  pausa máxima ≤ 1 s, duração ≤ 1,5 × a linha de base e memória residente ≤ 1.500 MB. Registrar os
  valores, o metaspace e a latência média do LLM. V3 gera a semana seguinte à da linha de base. Se só
  a duração estourar, repetir a carga uma vez (gera a semana seguinte); se estourar de novo, V3 falha,
  salvo decisão do fundador registrada aqui com as latências das três execuções. Se falhar, reverter em
  `develop` antes de qualquer promoção a `main`.
- [ ] V4 (A1, A5) · `production`, backend: linhas de GC no log e os três fluxos de V2 funcionando.
- [ ] V5 (A4) · `production`, backend: num ciclo com lote, registrar heap usado/commitado, metaspace,
  residente (Railway) e o não-heap estimado. Dentro da retenção de log. Anotar o horário das duas
  amostras e o deployment, usando as mais próximas entre si.
- [ ] V6 (A3) · `production`, backend, 30 dias após o deploy: pico residente ≤ 1.500 MB, sem OOMKill,
  reinício não causado por deploy nem erro de memória no log (termos de V7). Pico acima sem falha não
  dispara rollback: o fundador decide entre rever o A3 e ajustar os tetos, e mudança no heap repete o
  V3. Registrar média de 30 dias e custo de memória, antes e depois.
  Anotar a cada 7 dias o maior ponto do gráfico na janela de 7 dias, os reinícios e a busca no log.
  Registrar também quantos deploys houve no período.
- [ ] V7 (A2) · `production`, backend, 7 dias após o deploy: nenhum crash ou reinício do deployment,
  nenhum `OutOfMemoryError`, `OutOfDirectMemoryError`, `direct buffer memory` ou `of direct memory` (busca sem diferenciar maiúsculas) no log exportado (dias 1,
  3, 5 e 7) e `/actuator/health` 200;
  registrar quantos deploys houve no período.
