---
seq: 10
change: limit-backend-jvm-heap
gate: dor
kind: review
round: 2
reviewer: spec-reviewer
verdict: READY
spec_hash: b81aac79e45df95d104c64e1d51db25dec9ddc804726379f09a024c0957e83ef
spec_files: proposal.md=1260651cccd1 design.md=ae7d38cfd5e9 specs/backend-jvm-runtime/spec.md=c2fe4500d020
commit: a0648087
date: 2026-12-30
---
## Gate DoR: `limit-backend-jvm-heap`

**Veredito: READY.** Não encontrei Critical nem Major. Há 4 Minor para ajustar antes ou durante a implementação.

Não li `menthoros-product/reviews/`. A própria spec cita uma rodada anterior (`tasks.md:38`, "Minor do DoR (rodada 1)"; `proposal.md:98-99`), mas conferi as premissas direto no código.

Caminhos base:
- Spec: `/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/`
- Código: `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/`

### Checklist
| Item | Situação |
|---|---|
| Critérios de aceite | A1 a A5 em Given/When/Then ou "Given..., Then". São verificáveis por comando local ou pelos itens V1 a V7 |
| Métrica de sucesso | Pico em 30 dias ≤ 1,5 GB, sem OOMKill; declara que não há métrica direta da rotina do treinador |
| Escopo e non-goals | Explícitos |
| Dependências | Nenhuma pendente |
| Dados e contrato | Sem schema nem API |
| Rollback e risco | Presentes (ver Minor 2) |
| Tasks | Ordenadas e com verify |

### Minor
1. **A 1.4 não diz o que fazer se a conferência der positivo** (`tasks.md:30-32`). Se o Railway tiver start command, `JAVA_TOOL_OPTIONS` ou `JDK_JAVA_OPTIONS`, o `CMD` pode ser anulado ou alterado. Se `BATCH_PLAN_LLM_*` ou as flags de planner divergirem de `production`, a carga de `develop` deixa de representar produção. A V4 (`tasks.md:64-66`) só pega o primeiro caso depois do deploy. Correção: declarar "parar e reportar" nos dois casos.
2. **Rollback rápido não encerra lote interrompido** (`proposal.md:34-38` e `proposal.md:89`). O redeploy é pedido em até 30 min da detecção, mas a recuperação só fecha jobs com mais de 30 min e só no boot (`src/main/java/br/com/menthoros/backend/services/BatchPlanRecoveryService.java:46-63`). Um rollback antes disso deixa o job `EM_PROGRESSO` até outro boot. Correção: escrever que, depois de 30 min da criação do job, é preciso um segundo redeploy ou restart.
3. **Geração individual da carga padrão sem atleta definido** (`tasks.md:26`). Se for um dos 40 do lote, ela disputa a mesma semana e pode produzir `erros` > 0 ou gerar uma semana a mais para esse atleta. Correção: exigir um atleta fora dos dois lotes.
4. **O verify da 1.4 não cobre tudo que o texto pede** (`tasks.md:30-36`). Ele cita "duração, contadores, latência e as quatro conferências". Ficam de fora o commit medido, a disponibilidade de Rollback e o tempo de redeploy, e o rollback depende destes dois últimos.

### Lentes
- **L1 · Transação:** não se aplica. O diff é o `CMD` do Dockerfile, sem escrita em banco.
- **L2 · Concorrência:** não se aplica, porque não há writer novo nem alterado. O efeito de um reinício sobre o job de lote está no Minor 2.
- **L3 · Leitores de estado:** não se aplica. Não há campo nem status novo.
- **L4 · Deleção e dado de saúde:** não se aplica. O heap dump está fora de escopo (`proposal.md:45`), e o log de GC não carrega dado pessoal.
- **L5 · API:** não se aplica. Não há endpoint novo ou alterado.
- **L6 · Tempo e ordem:** aplica-se (janelas de validação e recuperação em 30 min).
  - L6.1: a recuperação compara `criadoEm` com `Instant.now() - limite` (`BatchPlanRecoveryService.java:61-63`). O log de GC usa o decorator `time` (`docker/Dockerfile.cloud:73`).
  - L6.2: as janelas de 7 e 30 dias contam da data do deploy (`tasks.md:48-49`), e as amostras da V5 ficam a no máximo 5 min. Inclusividade e fuso não são ditos, sem efeito no que se constrói.
  - L6.3: não há timer. O prazo de 30 min só é avaliado em `ApplicationReadyEvent` (`BatchPlanRecoveryService.java:46`), e a spec descreve isso corretamente em `proposal.md:89`.
- **L7 · Terceiros e runtime:** aplica-se.
  - L7.1: o boot sem banco foi exercitado na task 1.2 (`tasks.md:16-20`). Primeira visita, aba, rota pública e offline não se aplicam (sem front).
  - L7.2: não se aplica (sem componente de UI).
  - L7.3: não se aplica (sem módulos lazy de front).
  - L7.4: os quatro valores de flag e as linhas de coleta foram medidos em probe, com o trecho salvo em `tasks.md:17-20`. Não conferi no código da biblioteca ou em probe: as mensagens de erro do Netty, a linha `Heap Max Capacity: 1G` da V4 e o comportamento do Railway (reinício, retenção, Rollback). Os dois últimos itens do Railway ficam para a 1.4.
- **L8 · Critérios e testes:** aplica-se.
  - L8.1: "carga padrão" está definida (`tasks.md:24-28`), e os termos de erro de memória em `proposal.md:90`.
  - L8.2: as tasks 1.2 e 1.3 têm comando. V1 a V7 são manuais, com ambiente e medida definidos. A fixture de 40 atletas tem condição de parada (`tasks.md:35`), e não conferi se ela existe em `develop`.
  - L8.3: a 1.2 prova o valor efetivo das flags. O encerramento em OOM é conferido só pela flag, limite já declarado em `tasks.md:40`.
  - L8.4: não há contraprova na imagem antiga, o que está declarado. No baseline não há `-Xmx` nem `-Xlog`, mas não executei.
  - L8.5: cobre repetição da V3 por duração (`tasks.md:60-62`) e deploys durante a janela (`tasks.md:49`).
  - L8.6: não se aplica (sem E2E).
  - L8.7: proposal, design, tasks e spec delta concordam. A spec delta distingue o OOM da JVM, que encerra, da memória direta, que pode não encerrar.
  - L8.8: há responsável ("quem faz o deploy") e prazo relativo ao deploy. O pico depende de tráfego real, e a série do Railway é amostrada (`proposal.md:62-63`).
- **L9 · Tamanho e fronteira:** aplica-se.
  - L9.1: além de L8 e L9, só L6 e L7. A trilha Full se justifica pela incerteza dos tetos, e não há motivo para dividir.
  - L9.2: não há dependência de entrada. `reduce-backend-runtime-surface` tem as tasks 1.x marcadas e a 2.1 sequenciada depois desta. Não conferi o merge no git, e a change não está em `archive/`.
  - L9.3: não há migration.
  - L9.4: as limitações estão descritas no tamanho real (tetos não medidos, folga não provada, amostragem do Railway, A4 como piso).

### Decisões conferidas contra o código
| Decisão ou premissa | Resultado |
|---|---|
| `CMD` igual ao do design, sem `-Xms`, flags inline (`docker/Dockerfile.cloud:62-77`) | sustenta |
| Este é o Dockerfile do Railway; healthcheck comentado; `ON_FAILURE` com 3 tentativas (`railway.toml:4-14`) | sustenta |
| `/actuator/health` público (`src/main/resources/application.yml:370`, `config/core/CoreSecurityProperties.java:26`) | sustenta |
| O `CMD` não lê `JAVA_OPTS_PROD` (`.env.example:83`) | sustenta |
| O CI roda `clean verify` e não constrói a imagem (`.github/workflows/ci.yml:68`) | sustenta |
| Há reactor-netty via webflux (`pom.xml:228`; WebClient de Strava, intervals.icu e Garmin) | sustenta |
| Lote aceita no máximo 20 (`dto/input/BatchGeracaoPlanoInputDto.java:17`) | sustenta |
| Concorrência 4, 2 por assessoria, 1 reservada (`application.yml:338-347`) | sustenta |
| Job órfão só fecha num boot posterior a 30 min, e os planos persistem | sustenta |
| V3 gera a semana seguinte à da linha de base (`services/helper/PlanGenerationContextLoader.java:181-198`) | sustenta |
| Latência do LLM está no ledger (`entity/LlmCall.java:72-73`) | sustenta |
| Informar RPE em treino sem análise dispara a análise (`services/impl/AtletaTreinoFeedbackServiceImpl.java:76-78`, `WorkoutAnalysisListener.java:99-132`) | sustenta |
| Code cache padrão de 240 MB | sustenta, pelo probe registrado (251658240) |

### Não conferidas
- Números do Railway e do container (984 MB, pico de 2.602 MB, custo), o handoff e a auditoria no `menthoros-brain`.
- Configuração real do serviço no Railway (limite, variáveis, start command, retenção, Rollback).
- Se os tetos de 1.024, 256 e 64 MiB bastam sob carga. A própria spec declara que isso não está medido e o condiciona à V3 e à V6.
- O resultado da task 1.3 e o `git diff --stat` da 1.1, que não reexecutei.

VEREDITO: READY
