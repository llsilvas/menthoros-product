---
seq: 9
change: limit-backend-jvm-heap
gate: dor
kind: review
round: 2
reviewer: codex
verdict: READY
spec_hash: b81aac79e45df95d104c64e1d51db25dec9ddc804726379f09a024c0957e83ef
spec_files: proposal.md=1260651cccd1 design.md=ae7d38cfd5e9 specs/backend-jvm-runtime/spec.md=c2fe4500d020
commit: a0648087
date: 2026-12-30
---
Não encontrei gaps **Critical** ou **Major**. O DoR define uma mudança executável e critérios para impedir a promoção caso os tetos não suportem a carga.

- **Minor — Premissa incorreta sobre concorrência.** [proposal.md:103](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/proposal.md:103) descreve “3 gerações em voo”, uma delas reservada à geração interativa. Os defaults são **4 no total**, com capacidade de **3 para lotes** e reserva de **1 interativa**: [application.yml:338](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/src/main/resources/application.yml:338) e [LlmConcurrencyLimiter.java:73](/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/backend-limit-backend-jvm-heap/src/main/java/br/com/menthoros/backend/services/helper/LlmConcurrencyLimiter.java:73). Corrigir a descrição e registrar os valores efetivos na validação. É Minor porque a carga prescrita já inclui dois lotes simultâneos e uma geração individual, e exige conferir a configuração dos ambientes.

Os tradeoffs mais contestáveis estão explicitados e não constituem gaps:

- **Os tetos não demonstram capacidade nem garantem 1.500 MB.** A estimativa de não-heap não foi medida, e a soma dos tetos exclui outras parcelas. [design.md:31](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/design.md:31) reconhece isso; [tasks.md:57](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/tasks.md:57) condiciona a promoção a carga com limites objetivos de memória, GC, duração e sucesso funcional.
- **Encerrar em OOM troca degradação por risco de indisponibilidade.** A combinação com três tentativas de reinício é assumida em [proposal.md:88](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/proposal.md:88), incluindo atraso possível de detecção e rollback. Não cabe reapresentá-la como omissão.
- **Reduzir pico não comprova economia.** [proposal.md:66](/Users/leandrosilva/dev/workspace/menthoros-workspace/menthoros-product/openspec/changes/limit-backend-jvm-heap/proposal.md:66) separa corretamente a hipótese financeira da meta operacional e exige registrar média e custo.

O diff altera somente o Dockerfile e corresponde ao design. A evidência de build e testes está registrada em `tasks.md`; não reexecutei comandos de validação. A tarefa 1.4 e as validações posteriores continuam pendentes, conforme os gates previstos.

VEREDITO: READY
