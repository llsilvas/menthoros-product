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
  lotes, também: (a) uma geração de plano individual, de um atleta fora dos dois lotes; (b) upload de um `.fit` ainda não importado, que
  cria um treino novo; (c) informar o RPE num treino recente sem análise e conferir a análise nova
  `COMPLETED`. Os três precisam concluir). A duração vai
  do primeiro envio até o último job concluir. Registrar a latência média das chamadas ao LLM no
  ledger de custo. Conferir também o limite de memória do serviço, a retenção de log, se
  `BATCH_PLAN_LLM_*`, `PLANNER_ENGINE_ENABLED` e `SEASON_PLAN_*` são iguais a `production` e se há start
  command, `JAVA_TOOL_OPTIONS` ou `JDK_JAVA_OPTIONS` no serviço. Registrar o commit de `develop` medido.
  Se houver start command ou variável de opções da JVM, ou se algum desses valores divergir, parar e reportar.
  Anotar também se o Railway oferece Rollback (imagem pronta) para o deployment anterior e quanto
  leva um redeploy.
  Sem 40 atletas elegíveis em duas assessorias, parar e reportar.
  verify: duração, contadores, latência, commit, conferências, Rollback e tempo de redeploy registrados sob esta task.

### Minor do DoR (rodada 1) sem correção

- Encerramento em OOM conferido só pela flag, e sem contraprova na imagem antiga: flag padrão da JVM.
- Duração entre execuções com semanas diferentes, e fluxos paralelos sem limite de tempo: a latência
  do LLM é registrada; para os fluxos basta concluir.
- `reduce-backend-runtime-surface` já está em `develop`, então a linha de base da 1.4 a inclui. Se for
  a `main` junto com esta, anotar no V6 que o pico não isola esta change.

## Validação pós-deploy

Responsável por V1 a V7: quem faz o deploy. Prazos contam da data do deploy; um deploy de outra change
não zera a janela. Exportar o log de cada deployment do período, inclusive antes de cada novo deploy.
V1 e V2 antes do V3; V4 no dia do deploy; V5 no primeiro ciclo com lote. Antes de qualquer redeploy
de rollback, conferir se um deploy posterior trouxe migration; se trouxe, reverter por PR em vez de
redeployar a imagem antiga. Lote interrompido com menos de 30 min só se encerra num segundo restart,
feito depois desse prazo.

- [x] V1 (A1) · `develop`, backend: boot completo, o log do deployment mostra as linhas de GC;
  registrar o metaspace.
  **2027-01-01** (testes, `ccbfe82`, leitura de log e `curl`): `/actuator/health` 200; linhas de GC no log,
  `Heap Max Capacity: 1G`; metaspace 86 MiB no boot e 121 MiB após uso; nas 5.000 linhas lidas
  (12-31 19:13 a 01-01 11:50), zero `Pause Full` e zero erro de memória.
- [ ] V2 (A5) · `develop`, backend: geração de plano, análise pós-treino (RPE informado, análise nova `COMPLETED`) e ingestão (upload de um `.fit` novo) funcionam.
  **2027-01-01, parcial** (testes, `ccbfe82`, pela interface): geração de plano em lote de 1 atleta OK
  (04/01 a 10/01, 4 treinos); análise pós-treino OK (treino de 12/12 marcado como realizado, RPE 5, insight
  exibido); nenhum erro de memória no log lido. **Falta o upload de `.fit`** (rota do atleta,
  `/me/treinos/importar-fit`).
- [ ] V3 (A5) · `develop`, backend, **antes de promover a `main`**: repetir a carga padrão (1.4). Passa só
  com `gerados` = 40, `erros` = 0, sem Full GC e sem `OutOfMemoryError`, `OutOfDirectMemoryError`, `direct buffer memory` ou `of direct memory` no log (busca sem diferenciar maiúsculas), heap após coleta ≤ 768 MiB (o `M` do log de GC),
  pausa máxima ≤ 1 s, duração ≤ 1,5 × a linha de base e memória residente ≤ 1.500 MB. Registrar os
  valores, o metaspace e a latência média do LLM. V3 gera a semana seguinte à da linha de base. Se só
  a duração estourar, repetir a carga uma vez (gera a semana seguinte); se estourar de novo, V3 falha,
  salvo decisão do fundador registrada aqui com as latências das três execuções. Se falhar, reverter em
  `develop` antes de qualquer promoção a `main`.
- [ ] V4 (A1, A5) · `production`, backend: linhas de GC no log e os três fluxos de V2 funcionando. O início do log mostra
  `Heap Max Capacity: 1G` e o serviço não tem start command, `JAVA_TOOL_OPTIONS` nem
  `JDK_JAVA_OPTIONS` (os outros tetos vêm do mesmo `CMD`).
  **2027-01-01, parcial:** promovida pelo PR backend #312 (13:34 UTC, `7e22012`), antes de fechar V2 e V3.
  Às 22:31 UTC: `Heap Max Capacity: 1G`, `/actuator/health` 200, nenhum `ERROR`, Full GC nem erro de memória
  nas 3.000 linhas lidas. Faltam os três fluxos em produção e a conferência de start command e variáveis da JVM.
- [ ] V5 (A4) · `production`, backend: num ciclo com lote, registrar heap usado/commitado, metaspace,
  residente (Railway) e o não-heap estimado. Dentro da retenção de log. Anotar o horário das duas
  amostras e o deployment, usando as mais próximas entre si, a no máximo 5 min.
- [ ] V6 (A3) · `production`, backend, 30 dias após o deploy: pico residente ≤ 1.500 MB, sem OOMKill,
  reinício não causado por deploy nem erro de memória no log (termos de V7). Pico acima sem falha não
  dispara rollback: o fundador decide entre rever o A3 e ajustar os tetos, e mudança no heap repete o
  V3. Registrar média de 30 dias e custo de memória, antes e depois.
  Anotar a cada 7 dias o maior ponto do gráfico na janela de 7 dias, os reinícios e a busca no log, e
  exportar o log (intervalo menor que a retenção).
  Registrar também quantos deploys houve no período.
- [ ] V7 (A2) · `production`, backend, 7 dias após o deploy: nenhum crash ou reinício do deployment,
  nenhum `OutOfMemoryError`, `OutOfDirectMemoryError`, `direct buffer memory` ou `of direct memory` (busca sem diferenciar maiúsculas) no log exportado (dias 1,
  3, 5 e 7) e `/actuator/health` 200;
  registrar quantos deploys houve no período.
