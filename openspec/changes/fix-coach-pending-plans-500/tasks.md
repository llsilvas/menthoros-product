# Tasks: fix-coach-pending-plans-500

`IMPLEMENTATION_AUTHORIZATION = GRANTED` (fundador, 2026-12-12).

TDD. Em `apps/menthoros-backend`, no worktree da change
(`.worktrees/backend-fix-coach-pending-plans-500`, branch `fix/fix-coach-pending-plans-500`).

- **Inner loop:** `./mvnw clean verify -Dit.test=CoachPlanosPendentesIT -Dtest=NENHUM -Dsurefire.failIfNoSpecifiedTests=false`
- **Gate de entrega:** `./mvnw clean verify`

---

## 1. Teste e correção

- [ ] 1.1 IT `CoachPlanosPendentesIT` (padrão de `AtletaTreinoNaoAprovadoIT`, **sem** `@Transactional`
      no teste): tenant A com `Usuario` TECNICO (subject UUID existente, JWT
      `.authorities(ROLE_TECNICO)`) e atleta sintético; no tenant A, plano `AGUARDANDO_REVISAO` na
      semana corrente com 1 treino e 1 etapa, e plano `APROVADO` do mesmo atleta numa **semana futura
      distinta** (o índice `uk_plano_semanal_atleta_semana_ativo` proíbe a mesma semana); no tenant B,
      plano `AGUARDANDO_REVISAO` dentro da janela. `GET /api/v1/coach/planos/pendentes` → 200; a lista
      de IDs é exatamente `[pendente A]`; `treinosPlanejados[0].id` e a etapa conferem.
      verify: no código atual o IT fica **vermelho com 500** e `getResolvedException()` é
      `LazyInitializationException` — registrar aqui. Se não, parar (R1).
- [ ] 1.2 `@Transactional(readOnly = true)` em `PlanoReviewServiceImpl.listarPlanosPendentes`, e nada
      mais. verify: o mesmo IT fica verde (A1, A2); `./mvnw clean verify` verde.

## Validação pós-deploy

- [ ] V1 Em `develop`, com o coach logado e ≥ 1 plano `AGUARDANDO_REVISAO` no tenant com `semanaFim >= hoje`:
      `GET /api/v1/coach/planos/pendentes` responde 200 com o plano. Registrar data, SHA e ambiente.
