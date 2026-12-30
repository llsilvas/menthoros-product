---
seq: 7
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
# Gate DoR: `limit-backend-jvm-heap`

**Resultado: READY.** Não há lacuna Critical nem Major, só Minor. Não li `menthoros-product/reviews/` e não editei nada. A task 1.4 continua aberta e, como a própria spec diz, precisa acontecer antes do merge.

Caminhos abreviados abaixo: `spec/` = `/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/`; `wt/` = `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/`; `java/` = `wt/src/main/java/br/com/menthoros/backend/`.

## Checklist DoR
Critérios de aceite (A1-A5 e cenários do delta), métrica de sucesso, escopo e non-goals, dependências (nenhuma), dados e contrato (sem API e sem schema), rollback e riscos, e tasks com verificação estão todos presentes.

## Lacunas Minor (corrigir antes ou durante a implementação)

1. **Análise pós-treino sem gatilho definido** (`spec/tasks.md:26-27`, `:44`, `:52`).
   - O evento de análise só é publicado quando há `percepcaoEsforco` (`java/services/impl/TreinoServiceImpl.java:347-348`, `StravaActivityServiceImpl.java:289-290` e `:430-431`) ou via feedback do atleta (`AtletaTreinoFeedbackServiceImpl.java:76-77`).
   - Subir um `.fit` e esperar pode não disparar nada. Não verifiquei se o import de `.fit` publica o evento.
   - Dizer como disparar (por exemplo, enviando o RPE) e como saber que a análise concluiu.

2. **Cenários do delta sem task que os exercite** (`spec/specs/backend-jvm-runtime/spec.md:16-22`).
   - "Falta de memória" é conferido só pela presença da flag (task 1.2), e "memória direta esgotada" não tem verificação.
   - Uma prova curta resolveria: imagem com `-Xmx` baixo via override para o primeiro, `MaxDirectMemorySize` mínimo para o segundo, com o log salvo.
   - A spec já escreve o segundo com "pode não encerrar".

3. **Sem contraprova no baseline** (`spec/tasks.md:10-15`). A task 1.2 registra os valores novos, mas não o `MaxHeapSize` da imagem anterior com `--memory=8g`. Seria a prova do cenário "limite maior que o teto".

4. **Citação incompleta** (`spec/proposal.md:101`). As "3 gerações em voo" vêm do global 4 menos a reserva 1 (`wt/src/main/resources/application.yml:344-347`, `java/services/helper/LlmConcurrencyLimiter.java:74`). O trecho citado, `:338-343`, não inclui a reserva. A conclusão está correta.

## Lentes

- **L1 Transação:** não se aplica, a change não escreve no banco.
- **L2 Concorrência:** não se aplica, não há escrita nova nem job novo. O lote é só a carga de teste.
- **L3 Leitores de estado:** não se aplica, não há campo nem estado novo.
- **L4 Deleção e dados de saúde:** não se aplica. O log de GC não leva dado pessoal e o heap dump está excluído (`spec/proposal.md:43`).
- **L5 Contrato de API:** não se aplica, não há endpoint.
- **L6 Tempo e ordem:** aplica-se só às janelas de validação e ao recovery de 30 min.
  - L6.1: os timestamps do log vêm da JVM (`wt/docker/Dockerfile.cloud:73`). O recovery usa `Instant.now()` contra `criadoEm` (`java/services/BatchPlanRecoveryService.java:61-63`).
  - L6.2: as janelas de 7 e 30 dias contam da data do deploy (`spec/tasks.md:37-38`). Inclusividade e fuso não são declarados e não mudam o que se constrói. O corte do recovery é "antes de agora menos 30 min", exclusivo.
  - L6.3: o recovery só roda no `ApplicationReadyEvent` (`BatchPlanRecoveryService.java:46-49`), como a spec descreve.
- **L7 Terceiros e runtime:** aplica-se (JVM, Netty, Railway).
  - L7.1: não se aplica, não há front.
  - L7.2: não se aplica.
  - L7.3: não se aplica.
  - L7.4: as flags efetivas e o formato do log foram medidos na imagem, com o trecho colado (`spec/tasks.md:16-20`). Não li nos jars nem provei o comportamento de `ExitOnOutOfMemoryError` e as mensagens de memória direta do Netty e do JDK (ver Minor 2). Retenção de log e rollback do Railway: não verificados, a task 1.4 os cobre.
- **L8 Critérios e testes:** aplica-se.
  - L8.1: "carga padrão" tem definição única (`spec/tasks.md:25-27`), e "erro de memória" está listado nos termos de busca.
  - L8.2: 1.2, 1.3 e V1-V7 têm ambiente e procedimento. O gatilho da análise falta (Minor 1).
  - L8.3: os valores efetivos via `PrintFlagsFinal` provam o efeito. Os cenários de OOM ficam só na flag (Minor 2).
  - L8.4: a contraprova no baseline não está registrada (Minor 3).
  - L8.5: a repetição do V3 e a repetição da carga após mudança de heap estão definidas (`spec/tasks.md:48-51`, `:58-59`).
  - L8.6: o mecanismo é o ambiente `develop` com 40 atletas em duas assessorias. O isolamento de outro uso de `develop` durante o V3 não é declarado.
  - L8.7: proposal, design e delta são coerentes, e o `CMD` do design bate com `wt/docker/Dockerfile.cloud:64-77`.
  - L8.8: o dono é "quem faz o deploy", com prazos relativos ao deploy. V1-V3 são reproduzíveis em `develop`.
- **L9 Tamanho e fronteira:** aplica-se.
  - L9.1: só L6 (parcial) e L7 além de L8 e L9, então não há motivo para dividir. A auditoria já foi dividida em três ondas e a trilha é Full.
  - L9.2: nenhuma dependência declarada de outra change.
  - L9.3: não há migration.
  - L9.4: as limitações estão descritas com tamanho real: trava manual de promoção, detecção que pode levar o intervalo de conferência, série do Railway amostrada e subtração do não-heap como piso.

## Decisões conferidas no código

| Decisão ou premissa | Resultado |
|---|---|
| `-Xmx1024m` sem `-Xms`, tetos de 256m e 64m, log de GC, flags inline | sustains (`wt/docker/Dockerfile.cloud:62-77`) |
| É o Dockerfile do Railway; healthcheck comentado; `ON_FAILURE` com 3 tentativas | sustains (`wt/railway.toml:4-14`) |
| `/actuator/health` é público | sustains (`application.yml:370`, `java/config/core/CoreSecurityProperties.java:26`) |
| O `CMD` não lê `JAVA_OPTS_PROD` | sustains (`Dockerfile.cloud`, `wt/.env.example:83`) |
| O CI não constrói a imagem | sustains (`wt/.github/workflows/ci.yml`, sem passo de build Docker) |
| Há reactor-netty no classpath por webflux | sustains (`wt/pom.xml:228`; usado em Strava, intervals.icu e Garmin) |
| Lote aceita no máximo 20; 2 × 20 em duas assessorias dá 3 gerações em voo | sustains (`java/dto/input/BatchGeracaoPlanoInputDto.java:17`, `LlmConcurrencyLimiter.java:73-108`) |
| Job órfão só fecha em boot posterior a 30 min da criação; planos gerados persistem | sustains (`BatchPlanRecoveryService.java:46-69`) |
| Repetir a carga com `PROXIMA_SEMANA` gera a semana seguinte | sustains (`java/services/helper/PlanGenerationContextLoader.java:181-197`) |
| A latência do LLM está disponível no ledger de custo | sustains (`java/ai/cost/CostTrackingAdvisor.java:109-116`, coluna `latency_ms` na `V94`) |

**Não conferidas:**
- números de Railway (memória, custo, retenção, rollback);
- valores e log da task 1.2 e resultado do `verify` da 1.3 (aceitos como registrados, não reexecutei);
- `git diff --stat` da task 1.1;
- comportamento interno da JVM, do G1 e do Netty (devolução de memória e mensagens de memória direta);
- tetos de metaspace e memória direta, e folga para 1,5 GB, que a própria spec declara não medidos e deixa para V3 e V6.

VEREDITO: READY
