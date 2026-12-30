---
seq: 6
change: limit-backend-jvm-heap
gate: dor
kind: review
round: 1
reviewer: spec-reviewer
verdict: READY
spec_hash: e02925fd7339b7eea4153d72dd1f5f3ca8ed7bc35d766e8b2e87f1853edebfaa
spec_files: proposal.md=b719ffc31185 design.md=1eaf3831d471 specs/backend-jvm-runtime/spec.md=c2fe4500d020
commit: b9ad387a
date: 2026-12-30
---
## Parecer DoR — `limit-backend-jvm-heap`

**Resultado: READY.** Não há gap Critical nem Major. Seguem só Minor, para tratar antes ou durante a implementação. Não li nada em `menthoros-product/reviews/`.

Caminhos abreviados:
- `P/` = `/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/`
- `B/` = `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/`
- `J/` = `B/src/main/java/br/com/menthoros/backend/`

A lista do DoR (critérios, métrica, escopo e non-goals, dependências, contrato e dados, rollback e risco, tasks) está atendida. Não há migration nem mudança de API.

### Gaps Minor

1. **O encerramento em OOM só é provado pela flag.** A task 1.2 (`P/tasks.md:10-15`) confere `ExitOnOutOfMemoryError=true`, não que o processo encerra (`P/specs/backend-jvm-runtime/spec.md:16-18`). Um `docker run` da imagem com heap mínimo provaria o efeito. Também falta registrar o contraponto na imagem antiga (`MaxHeapSize` como fração dos 8 GB, sem linha de GC).
2. **A carga do V3 não chega ao máximo de gerações em voo.** Os lotes ocupam 3 permits, mas o global é 4, com 1 reservado à geração interativa (`J/services/helper/LlmConcurrencyLimiter.java:73-74,121-130`). Acrescentar uma geração individual durante os lotes, já na linha de base da 1.4.
3. **A paridade entre `develop` e `production` conferida na 1.4 é parcial** (`P/tasks.md:28-29`). Ela confere só `BATCH_PLAN_LLM_*`, start command e `JAVA_TOOL_OPTIONS`. `PLANNER_ENGINE_ENABLED` e `SEASON_PLAN_*` (`B/src/main/resources/application.yml:442,447,456`) mudam o caminho de geração e a memória. O volume de histórico dos 40 atletas de `develop` também afeta a representatividade.
4. **A onda 2 pode confundir as medições.** `reduce-backend-runtime-surface` altera o mesmo `CMD`, com flags de GC e de Reactor. Se entrar em `develop` entre a 1.4 e o V3, ou em produção dentro dos 30 dias, A3 e V3 deixam de isolar esta change. `P/tasks.md:37-38` diz que outro deploy não zera a janela, mas não trata desse caso. Sugestão: sequenciar a parte de imagem da onda 2 depois do V3 e registrar a data dela no V6.
5. **"A imagem não tem `jcmd`" não foi conferido** (`P/design.md:57`). É a justificativa lateral para adiar o NMT e não muda o que se constrói. Um `docker run --entrypoint which ... jcmd` resolve.

### Lentes

- **L1 (transação):** não se aplica. Nenhuma escrita em banco é criada ou alterada.
- **L2 (concorrência):** não se aplica. Nenhuma entidade é escrita pela change.
- **L3 (leitores de estado):** não se aplica. Não há campo nem status novo.
- **L4 (exclusão e dado de saúde):** não se aplica. Não há delete nem dado novo. O heap dump foi excluído por conter dado pessoal (`P/proposal.md:43`).
- **L5 (contrato de API):** aplica-se só pelo spec delta. Não há endpoint.
  - L5.1: não se aplica, não há falha de API nova.
  - L5.2: não se aplica, não há resposta nova.
  - L5.3: não se aplica, não há identificador recebido.
  - L5.4: não se aplica, não há chamada nova.
  - L5.5: não se aplica, nenhuma rota muda. `/actuator/health` já é público (`B/src/main/resources/application.yml:370`, `J/config/core/CoreSecurityProperties.java:26`).
  - L5.6: `backend-jvm-runtime` não existe em `openspec/specs/`. O delta usa `ADDED`, o que é coerente com capability nova.
  - L5.7: não se aplica, não há caminho de cliente.
- **L6 (tempo):** aplica-se de forma marginal (janelas de observação e recuperação de lote).
  - L6.1: o recovery compara `criadoEm` com `Instant.now()` (`J/services/BatchPlanRecoveryService.java:61-63`), sem mudança.
  - L6.2: o corte de 30 min é `CriadoEmBefore`, exclusivo, em `Instant`. As janelas de 7 e 30 dias contam da data do deploy (`P/tasks.md:37`); fuso e bordas não são definidos e não afetam o resultado.
  - L6.3: não há timer novo. O recovery só roda no boot (`BatchPlanRecoveryService.java:46-49`), como o spec descreve.
- **L7 (runtime e terceiros):** aplica-se.
  - L7.1: não se aplica, não há front-end.
  - L7.2: não se aplica, não há componente de tela.
  - L7.3: não se aplica, não há módulo lazy.
  - L7.4: as flags, o log de coleta e o metaspace foram medidos em probe, com trecho salvo (`P/tasks.md:16-20`). Não conferidos: as mensagens de erro do Netty e do JDK, o não encerramento em OOM de memória direta (o spec escreve "pode") e a coleta de stdout pelo Railway.
- **L8 (critérios e testes):** aplica-se.
  - L8.1: os termos estão definidos ("carga padrão" em `P/tasks.md:24-27`; "erro de memória" em `P/proposal.md:88`).
  - L8.2: nível e comando existem em 1.2, 1.3 e V1 a V7. A fixture de 40 atletas pelo fluxo real não foi conferida no ambiente; a task manda parar se faltar.
  - L8.3: há prova de efeito para o teto de heap e o log de GC. Para o encerramento em OOM há só a flag (Minor 1).
  - L8.4: o contraponto na imagem antiga não foi registrado (Minor 1).
  - L8.5: a repetição do V3 é coberta. Cada execução gera a semana seguinte, porque `calcularSemanaInicio` usa o último plano mais 1 semana (`J/services/helper/PlanGenerationContextLoader.java:189-197`).
  - L8.6: não há E2E automatizado. A validação é manual em `develop`.
  - L8.7: proposal, design, tasks e delta são consistentes.
  - L8.8: há responsável ("quem faz o deploy") e prazos relativos. A reprodução em `develop` depende da 1.4.
- **L9 (tamanho e fronteira):** aplica-se.
  - L9.1: fora L8 e L9, aplicam-se L5 (só o delta), L6 (marginal) e L7. A trilha já é Full e a divisão em 3 ondas foi feita.
  - L9.2: esta change não depende de outra. A dependência inversa da onda 2 está declarada no texto dela.
  - L9.3: não há migration.
  - L9.4: as limitações estão descritas no tamanho real (piso do não-heap, tetos somados sem provar folga, amostragem do Railway, OOM de memória direta sem encerramento).

### Decisões conferidas no código

| Decisão ou premissa | Resultado |
|---|---|
| `CMD` com as flags do design, sem `-Xms` (`B/docker/Dockerfile.cloud:64-77`) | sustains |
| O Railway usa este Dockerfile (`B/railway.toml:4-6`) | sustains |
| `healthcheckPath` comentado; `ON_FAILURE`, 3 tentativas (`B/railway.toml:11,13-14`) | sustains |
| `/actuator/health` público | sustains |
| O `CMD` não lê `JAVA_OPTS_PROD` (`B/.env.example:83`). O `JAVA_OPTS` do compose cloud também é ignorado, e ele não define limite de memória (`B/docker-compose.cloud.yml:56-128`) | sustains |
| O CI não constrói a imagem (`B/.github/workflows/ci.yml:67-68`) | sustains |
| Reactor Netty no classpath via webflux (`B/pom.xml:228`) | sustains |
| Job órfão só é fechado num boot após 30 min; planos gerados persistem (`BatchPlanRecoveryService.java:46-79`) | sustains |
| Lote de até 20 (`J/dto/input/BatchGeracaoPlanoInputDto.java:17`); 2 assessorias dão 3 gerações em voo (`LlmConcurrencyLimiter.java:73-107`, `J/services/BatchPlanProcessor.java:163`) | sustains |
| O V3 gera a semana seguinte (`PlanGenerationContextLoader.java:181-198`) | sustains |
| Há latência por chamada no ledger (`B/src/main/resources/db/migration/V94__Create_tb_llm_call.sql:21`, `J/ai/cost/CostTrackingAdvisor.java:109`) | sustains |
| `gc*` mostra antes, depois, commitado e metaspace (probe em `P/tasks.md:19-20`) | sustains, pelo registro; não reexecutei |

**Não conferido:**
- Os valores de `PrintFlagsFinal` e o `verify` das tasks 1.2 e 1.3 (li o registro, não rodei).
- O `git diff --stat` da 1.1.
- Os números do Railway e a retenção de log.
- As mensagens de erro do Netty e do JDK.
- A presença de `jcmd` na imagem.
- A existência dos 40 atletas elegíveis em `develop`.

VEREDITO: READY
