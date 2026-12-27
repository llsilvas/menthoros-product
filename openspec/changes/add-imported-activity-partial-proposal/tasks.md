# Tasks: add-imported-activity-partial-proposal

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`: não iniciar sem autorização do fundador.

## 0. Antes de implementar

- [ ] 0.1 A partir de 2027-01-14: conferir parciais declarados e órfãs parciais sem registro em produção
      e decidir se a proposta segue.

## 1. Backend

- [ ] 1.1 Migration aditiva e campos `updatable = false` de D4, com updates condicionais. Teste: re-sync
      iniciado antes da confirmação não apaga o marcador.
- [ ] 1.2 Derivar a proposta em `GET /me/treinos/hoje` (D1, D2), sem escrita. Testes: A1 e cada negativo
      de A5.
- [ ] 1.3 Endpoints confirmar, recusar e exibida (D3), com lock, idempotência e isolamento de tenant e
      atleta. Testes: A2 (aderência diária, semanal e 4 semanas), A3, A7, 422, atividade de outro atleta.
- [ ] 1.4 Exclusão na conciliação (D6), com cópias. Testes: vizinho com score ≥ 0,80 (A6), conciliação
      concorrente, FIT confirmado seguido de Strava, sem confirmação (A4), coach leva a `PERDIDO`.
- [ ] 1.5 Validar: `./mvnw clean verify`.

## 2. Frontend

- [ ] 2.1 Regenerar/ajustar o cliente da API e o hook do treino do dia.
- [ ] 2.2 Cartão da proposta em `AthleteWorkoutPage` (D5), com erro, envio em andamento, confirmar e
      recusar; vale também com etapa única. Testes da página para A1, A2, A3.
- [ ] 2.3 Validar: `npm run lint && npm run test && npm run build`.

## Validação pós-deploy

- [ ] 3.1 A1/A2 · testes · backend + front: atividade importada de cerca de 60% do prescrito gera a
      proposta; confirmar muda o dia na tela e a aderência no app do treinador.
- [ ] 3.2 Métrica · produção · backend: 30 dias após o deploy em `main`, propostas exibidas, confirmadas e
      recusadas (colunas de D4), taxa semanal de `PARCIAL` e o desfecho dos dias com atividade parcial contra o
      baseline retroativo.
