# Tasks: add-reopened-plan-attention-highlight

**`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** Só depois de `add-reopened-plan-workout-freeze`
mergeada e de autorização do fundador. Antes do `/implement init`: design, revisão de produto e
pre-mortem (trilha Full).

## 0. Premissas

- [ ] 0.1 Confirmar que `revisao_pendente` existe em `develop`.
- [ ] 0.2 Responder as questões abertas 1 a 3 do proposal.

## 1. Sinal (backend)

- [ ] 1.1 Testes (vermelho) em `CoachAttentionSignalEvaluatorTest`: `H1`–`H4`.
- [ ] 1.2 Motivo novo em `MotivoAtencao` e avaliação no `CoachAttentionSignalEvaluator`.
- [ ] 1.3 Motivo em `MOTIVOS_IGNORADOS` do `SugestaoCoachGeneratorJob` (`H5`), com teste.
- **Validação:** `./mvnw clean verify`

## 2. Card (frontend)

- [ ] 2.1 Regenerar o cliente OpenAPI.
- [ ] 2.2 Teste e card do motivo na fila de atenção.
- **Validação:** `npm run lint && npm run build && npm run test:run`

## Validação pós-deploy

- [ ] V1 — `H1`/`H4` · Ambiente: testes do Railway (`develop`). Com dados sintéticos: reabrir, editar
      treino de hoje, conferir o atleta na fila; aprovar, conferir que saiu.
