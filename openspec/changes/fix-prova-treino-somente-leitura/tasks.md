# Tasks: fix-prova-treino-somente-leitura

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. TDD (teste primeiro). Um worktree por
repositório.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run`

Branch: `fix/prova-treino-somente-leitura` nos dois repositórios. Fixtures sintéticas.

---

## 0. Premissas

- [ ] 0.1 Conferir em `develop` as linhas citadas em `design.md`: `ApprovedWorkoutEditPolicy:43-55`,
      `TreinoPlanejadoServiceImpl:125-198,211`, `ProvaNoPlanoService:123-152,274-319`,
      `CurrentWeekPlan.tsx:295-297`, `TreinoCard.tsx:151`.
- [ ] 0.2 Confirmar que `isVinculadoAProva()` é `tipoTreino == PROVA && prova != null`.
- [ ] 0.3 Listar testes existentes que editam ou excluem treino `PROVA`; decidir caso a caso se
      viram afirmação de recusa ou usam outro dado.

## 1. Backend — recusa (RED)

- [ ] 1.1 Teste: PATCH de distância em `PROVA` vinculado em plano `AGUARDANDO_REVISAO` responde 422;
      treino, volume planejado e volume alvo inalterados (`P1`).
- [ ] 1.2 Teste: PATCH de data em `PROVA` vinculado responde 422 e a data não muda (`P1`).
- [ ] 1.3 Teste: exclusão de `PROVA` vinculado em `AGUARDANDO_REVISAO` responde 422 e Prova/treino
      permanecem (`P2`).
- [ ] 1.4 Teste: `avaliar` devolve `PROVA_VINCULADA` para `PROVA` vinculado em plano `APROVADO`,
      antes de status/data (`P3`).

## 2. Backend — guarda (GREEN)

- [ ] 2.1 `EditRejection.PROVA_VINCULADA` com mensagem curta; `ApprovedWorkoutEditPolicy.avaliar`
      retorna a recusa antes das demais (`D2`).
- [ ] 2.2 Guarda em `editarTreino` depois de carregar o treino e antes de mover/aplicar patch (`D1`).
- [ ] 2.3 Guarda em `excluirTreino` antes da checagem de plano reaberto (`D1`).
- [ ] 2.4 Teste: treino comum continua editável e excluível em plano em revisão (`P6`).
- [ ] 2.5 Testes de characterization do espelho: `atualizarProva` mudando data, distância, nome e
      ritmo deixa o treino vinculado igual à Prova e o volume recalculado (`P5`).

## 3. Front — affordance (RED/GREEN)

- [ ] 3.1 Teste: `CurrentWeekPlan` em `AGUARDANDO_REVISAO` não oferece lápis, mover data nem
      excluir para treino com `provaId` (`P4`).
- [ ] 3.2 Teste: `CurrentWeekPlan` em `APROVADO` com `editable=false`/`PROVA_VINCULADA` mostra o
      cadeado com o motivo novo (`P3`, `P4`).
- [ ] 3.3 `podeEditar` e as ações de data/exclusão consideram `provaId` (`D3`).
- [ ] 3.4 `TreinoCard` não mostra lápis para `PROVA` e exibe orientação com link para as Provas do
      atleta (`D3`).
- [ ] 3.5 Cobertura de teste para o link e para treino comum não regredir (`P4`, `P6`).

## 4. Validação

- [ ] 4.1 `./mvnw clean verify` e `npm run lint && npm run build && npm run test:run` verdes.
- [ ] 4.2 Revisar diff: nenhuma mudança em escrita ou recálculo de volume (fora de escopo, `D5`).
- [ ] 4.3 Conferir que nenhum teste foi afrouxado para passar.

## Validação pós-deploy

Depende de autorização específica do fundador. Nenhum gap se encerra com o merge.

- [ ] V1 — Manter tarefa aberta até o deploy em `develop` do Railway: com atleta, plano e prova
      sintéticos, PATCH e exclusão de treino `PROVA` por API recusam com 422; o card não oferece
      lápis; alterar a Prova (data, distância, nome, ritmo) atualiza o treino vinculado.
