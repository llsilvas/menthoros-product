---
seq: 6
change: add-athlete-minimum-registration
gate: dor
kind: review
round: 3
reviewer: codex
verdict: NOT READY
spec_hash: 8125a592a624521ec30490470034b1287c2b4876c11249240f4a519ce9509e0b
spec_files: proposal.md=3cfe72045bdc design.md=bbd66eb46b33 specs/athlete-minimum-registration/spec.md=d9145767c40d
commit: eb2e013f
date: 2026-12-27
---
Revisei a spec contra `origin/develop`: backend `d041b35`, frontend `98b594f`. Sem alterações, sem acessar `reviews/` e sem revisar a change excluída.

- **Major — CA4 promete um contrato diferente do fluxo real.** A geração individual também chama o lote assíncrono ([planosDialog.tsx:175](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-front/src/components/features/planos/planosDialog.tsx:175)). O backend responde **202** e persiste um job antes da validação ([BatchPlanServiceImpl.java:55](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/impl/BatchPlanServiceImpl.java:55)). Definir se haverá validação antecipada ou erro terminal por atleta; esclarecer quais gravações CA4 proíbe.

- **Major — A lista de pendências não chegará ao treinador pela alteração desenhada.** D1 modifica somente a mensagem do loader, mas [BatchPlanProcessor.java:182](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/BatchPlanProcessor.java:182) descarta essa mensagem e devolve “Erro ao gerar plano — tente novamente”. Especificar propagação segura dos campos faltantes até a interface. Se escolherem 422 antecipado, o `catch` do diálogo atualmente apenas registra no console.

- **Major — Cadastros pendentes podem interromper planos de atletas completos.** O mesmo processamento incrementa `falhasConsecutivas` para violações de domínio; o limite é **três**, e tarefas seguintes podem ser interrompidas ([BatchPlanProcessor.java:144](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/services/BatchPlanProcessor.java:144)). Falta distinguir cadastro incompleto de indisponibilidade operacional e definir/testar lote misto.

- **Major — “Duplicado retorna 409” não resolve o bloqueio entre assessorias.** O e-mail tem unicidade global ([Atleta.java:46](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/entity/Atleta.java:46)); a exclusão apenas inativa o registro. Ao tornar e-mail obrigatório, desaparece a possibilidade de cadastrar sem ele quando o atleta já pertenceu a outra assessoria. A proposta precisa definir uma saída operacional para esse caso, inclusive após exclusão, sem exigir endereço fictício.

- **Minor — O contrato mínimo é contraditório.** O cenário da spec promete criação apenas com nome e e-mail, enquanto D2 mantém `temLesao` obrigatório ([AtletaInputDto.java:54](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/dto/input/AtletaInputDto.java:54)). Diferenciar os campos preenchidos pela pessoa do JSON obrigatório e fornecer um payload canônico.

- **Minor — A aceitação do risco de FC está incompleta.** A proposta registra fallback de 180, mas o código também retorna **190**, usado pelo card de zonas ([Atleta.java:243](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/java/br/com/menthoros/backend/entity/Atleta.java:243)). Documentar a divergência entre valor exibido e referência calculada, com comportamento esperado para atleta sem nascimento.

- **Minor — O teste da migration pode passar sem testar a migration.** A task 1.1 exige somente gravar sem objetivo; a migration inicial já cria essa coluna nullable ([V1:26](/Users/leandrosilva/dev/workspace/menthoros-workspace/apps/menthoros-backend/src/main/resources/db/migration/V1__Initial_schema_and_extensions.sql:26)). Exigir também validação partindo de uma coluna efetivamente `NOT NULL`, reproduzindo a premissa de produção.

- **Minor — O E2E termina antes dos principais riscos.** A task 2.4 cobre cadastro e badge, mas não edição parcial, desaparecimento da pendência nem recusa/geração pelo job real. Incluir essa sequência e lote misto; testes isolados de service não verificam o contrato observado pelo treinador.

VEREDITO: NOT READY
