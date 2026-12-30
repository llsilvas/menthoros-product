---
seq: 8
change: limit-backend-jvm-heap
gate: dor
kind: review
round: 1
reviewer: codex
verdict: NOT READY
spec_hash: e02925fd7339b7eea4153d72dd1f5f3ca8ed7bc35d766e8b2e87f1853edebfaa
spec_files: proposal.md=b719ffc31185 design.md=1eaf3831d471 specs/backend-jvm-runtime/spec.md=c2fe4500d020
commit: b9ad387a
date: 2026-12-30
---
O diff implementa as flags propostas, mas o DoR ainda permite aprovação com cobertura incompleta e evidências insuficientes.

1. **Major — carga pode passar sem executar os fluxos.** [tasks.md:24](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:24) não exige FIT inédito nem análise nova elegível. [FitTreinoPersister.java:110](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/src/main/java/br/com/menthoros/backend/services/helper/FitTreinoPersister.java:110) diferencia duplicatas; [WorkoutAnalysisListener.java:111](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/src/main/java/br/com/menthoros/backend/services/impl/WorkoutAnalysisListener.java:111) ignora análises concluídas. Exigir inserção efetiva, processamento novo e conclusão dos efeitos assíncronos.

2. **Major — V3 não testa a concorrência máxima suportada.** [tasks.md:45](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:45) exercita lotes, mas [LlmConcurrencyLimiter.java:73](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/src/main/java/br/com/menthoros/backend/services/helper/LlmConcurrencyLimiter.java:73) reserva capacidade para geração individual. Incluir uma geração interativa simultânea; quarenta atletas não equivalem ao pico de trabalho em voo.

3. **Major — tetos de não-heap sem margem verificável.** [design.md:35](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/design.md:35) justifica limitar, mas não fundamenta 256/64 MiB. [tasks.md:46](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:46) exige margem de heap, apenas registra metaspace e não mede memória direta. Definir evidência e margem mínima para ambos antes da promoção.

4. **Major — rollback fica indefinido diante de migration incompatível.** [proposal.md:34](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/proposal.md:34) manda restaurar deployment antigo; [tasks.md:39](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:39) manda conferir migrations posteriores, mas não define a alternativa quando impedirem essa restauração. Especificar recuperação compatível com o banco atual.

5. **Major — ausência de erros por trinta dias não está demonstrável.** [tasks.md:60](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:60) prevê busca semanal; exportações explícitas terminam no dia sete. Retenção menor pode apagar erros entre inspeções. Estender a preservação, ajustada à retenção, até o dia trinta.

6. **Major — configuração efetiva de produção não é gate.** [tasks.md:29](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:29) confere overrides em `develop`; [tasks.md:52](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:52) exige apenas GC e fluxos em produção. Isso não comprova os quatro valores efetivos naquele ambiente. Exigir essa conferência na promoção.

7. **Major — recuperação é declarada coberta sem cenário de interrupção.** [proposal.md:87](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/proposal.md:87) atribui cobertura ao V3, que exige sucesso integral. [BatchPlanRecoveryService.java:46](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/src/main/java/br/com/menthoros/backend/services/BatchPlanRecoveryService.java:46) recupera somente no boot, respeitando idade mínima. Acrescentar ensaio de interrupção e recuperação, incluindo planos persistidos e encerramento do job.

8. **Minor — comparação de duração muda o trabalho comparado.** [tasks.md:48](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:48) avança a semana entre execuções; contexto e conteúdo podem mudar. Latência média do LLM não controla isso. Usar dados reproduzíveis ou registrar diferenças de contexto, tokens e tentativas.

9. **Minor — estimativa de não-heap não tem tolerância temporal.** [tasks.md:54](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:54) aceita amostras “mais próximas”, sem distância máxima. Definir intervalo admissível e distinguir memória do serviço de RSS do processo antes da subtração.

10. **Minor — “rotina não piora” não tem limite para os fluxos paralelos.** [proposal.md:62](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/proposal.md:62) promete preservação; [tasks.md:26](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:26) exige apenas conclusão de ingestão e análise. Fixar tolerância de duração para esses fluxos sob carga.

VEREDITO: NOT READY
