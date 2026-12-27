# Tasks: add-imported-activity-partial-proposal

`IMPLEMENTATION_AUTHORIZATION = GRANTED` (fundador, 2026-12-27, sessão Claude Code: "implemente agora";
dispensa a espera até 2027-01-14). Deploy em produção não está autorizado.

## 1. Backend

- [ ] 1.1 Migration aditiva e os três campos de D4 no `TreinoPlanejado`.
      verify: `./mvnw clean verify` sobe o schema; mappers compilam sem expor os campos como entrada.
- [ ] 1.2 `ReconciliationDecisionExecutor.avaliar` sem efeito, usado por `executar` (D1.5).
      verify: testes do executor existentes passam; teste novo de que `avaliar` não grava.
- [ ] 1.3 Exclusão do dia confirmado no `CandidateSelector` (D6).
      verify: unitários de vizinho compatível, mesmo dia, tipo incompatível, cópia de outra fonte (A6) e o
      caso do empate: hoje 55 min/8 km confirmado, vizinho 47 min/7,7 km, atividade 46 min/7,7 km segue
      sem vínculo.
- [ ] 1.4 Derivar `partialProposal` em `GET /me/treinos/hoje` (D1, D2), sem escrita.
      verify: unitários de A1, cada negativo de A5 e veto por distância ausente.
- [ ] 1.5 Endpoints `confirm`, `dismiss`, `shown` (D3), com isolamento de atleta e tenant.
      verify: A2, A3, A7, idempotência, 409, 422; teste de integração em Postgres do fluxo completo; A4: scheduler e
      fechamento semanal sem confirmação não gravam `PARCIAL`.
- [ ] 1.6 Validar: `./mvnw clean verify`.

## 2. Frontend

- [ ] 2.1 Tipos, cliente da API e `useTodayWorkout`.
      verify: testes do hook, inclusive recarga em 409 e 422.
- [ ] 2.2 Cartão da proposta em `AthleteWorkoutPage` (D5), também com etapa única.
      verify: testes da página para A1, A2, A3 e erro.
- [ ] 2.3 E2E do fluxo em `tests/e2e/athlete`: ver proposta, confirmar, "Feito em parte".
      verify: `npm run test:e2e`.
- [ ] 2.4 Validar: `npm run lint && npm run test:run && npm run build`.

## Validação pós-deploy

- [ ] 3.1 A1/A2 · testes · backend + front · responsável: fundador · prazo: 7 dias após o merge:
      atividade importada de cerca de 60% do prescrito gera a proposta; confirmar muda o dia na tela e a
      aderência no app do treinador.
- [ ] 3.2 Métrica · produção · backend · responsável: fundador · prazo: 30 dias após o deploy em `main`:
      propostas exibidas, confirmadas e recusadas (colunas de D4), taxa semanal de `PARCIAL` e desfecho
      dos dias com atividade parcial contra o baseline retroativo.
