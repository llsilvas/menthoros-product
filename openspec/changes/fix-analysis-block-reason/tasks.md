# Tasks: fix-analysis-block-reason

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. O gap não fecha no merge.

Backend: `src/main/java/br/com/menthoros/backend`. Front: `src/features/athlete`.

---

## 0. DoR / premissas

- [ ] 0.1 Conferir em `develop` `AtletaWorkoutAnalysisServiceImpl.java:92` e
      `AnaliseWorkoutController.java:39,50`.
- [ ] 0.2 Decidir no DoR o vocabulário público dos estados (bloqueado, vazio, falha, em processamento).
- [ ] 0.3 Pre-mortem (trilha Full).

## 1. RED — backend

- [ ] 1.1 Teste: bloco bloqueado grava motivo e leitura devolve (A1).
- [ ] 1.2 Teste: bloco vazio grava desfecho distinguível (A2).
- [ ] 1.3 Teste: falha distinguível de vazio (A3, N3).
- [ ] 1.4 Teste: `204` de em processamento preservado (A5, N1).
- [ ] 1.5 Teste: análise sem o campo novo não quebra (N2).

## 2. GREEN — backend

- [ ] 2.1 Persistência do desfecho do bloco (campo próprio; verificar necessidade de migration).
- [ ] 2.2 Exposição do estado na leitura do atleta.

## 3. GREEN — front

- [ ] 3.1 Renderizar bloco vazio/falho distinguível no app do atleta (A4).
- [ ] 3.2 Texto público sem detalhe interno do validador (N4).

## 4. Verificação

- [ ] 4.1 `clean verify` e `npm run test:run` verdes.
- [ ] 4.2 Nenhum backfill; análises existentes seguem lendo como hoje.
