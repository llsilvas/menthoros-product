# Tasks: fix-coach-pending-plans-500

`IMPLEMENTATION_AUTHORIZATION = GRANTED` (fundador, 2026-12-12).

TDD. Em `apps/menthoros-backend`, no worktree da change
(`.worktrees/backend-fix-coach-pending-plans-500`, branch `fix/fix-coach-pending-plans-500`).

- **Inner loop:** `./mvnw clean verify -Dit.test=CoachPlanosPendentesIT -Dtest=NENHUM -Dsurefire.failIfNoSpecifiedTests=false`
- **Gate de entrega:** `./mvnw clean verify`

---

## 1. Teste e correção

- [x] 1.1 IT `CoachPlanosPendentesIT` (padrão de `AtletaTreinoNaoAprovadoIT`, **sem** `@Transactional`
      no teste): tenant A com `Usuario` TECNICO (subject UUID existente, JWT
      `.authorities(ROLE_TECNICO)`) e atleta sintético; no tenant A, plano `AGUARDANDO_REVISAO` na
      semana corrente com 1 treino e 1 etapa, e plano `APROVADO` do mesmo atleta numa **semana futura
      distinta** (o índice `uk_plano_semanal_atleta_semana_ativo` proíbe a mesma semana); no tenant B,
      plano `AGUARDANDO_REVISAO` dentro da janela. `GET /api/v1/coach/planos/pendentes` → 200; a lista
      de IDs é exatamente `[pendente A]`; `treinosPlanejados[0].id` e a etapa conferem.
      verify: no código atual o IT fica **vermelho com 500** e `getResolvedException()` é
      `LazyInitializationException` — registrar aqui. Se não, parar (R1).
      **Registro (2026-12-12):** vermelho no código de `develop` (`c7dce3d`), confirmado de novo na
      versão final do IT só sem a anotação: `getResolvedException()` =
      `org.hibernate.LazyInitializationException: failed to lazily initialize a collection of role:
      ...PlanoSemanal.treinosPlanejados: could not initialize proxy - no Session`. Causa confirmada.
      Fixture: `PlanoMetaDados` é 1:1 com o atleta (`atleta_id` único) — um por atleta, reaproveitado
      entre o pendente e o aprovado (com dois, o mapper falha com "More than one row").
- [x] 1.2 `@Transactional(readOnly = true)` em `PlanoReviewServiceImpl.listarPlanosPendentes`, e nada
      mais. verify: o mesmo IT fica verde (A1, A2); `./mvnw clean verify` verde.
      **Registro (2026-12-12):** commit `c134e7c` em `fix/fix-coach-pending-plans-500`. IT verde;
      `./mvnw clean verify` exit 0 — 15502 unit (0 falhas) e 405 IT (0 falhas). `/qa`: code-reviewer,
      security-reviewer e clean-code-reviewer aprovaram sem Critical/Important. Codex bateu no limite de
      uso antes do veredito; fallback DeepSeek apontou 4 "Important" sobre filtro Hibernate de tenant e
      lazy load nas fixtures — descartados após conferência: não há `@Filter`/`@TenantId` no backend
      (isolamento é na query, `ps.assessoria.id = :tenantId`) e as listas lidas no teste são as
      instâncias em memória passadas ao `save()`.

## Validação pós-deploy

**Estado:** VALIDATION_PENDING — PR #287 mergeado em `develop` (2026-12-12, `8135f3d`); V1 aguarda o coach logado e um plano pendente na semana.

- [ ] V1 Em `develop`, com o coach logado e ≥ 1 plano `AGUARDANDO_REVISAO` no tenant com `semanaFim >= hoje`:
      `GET /api/v1/coach/planos/pendentes` responde 200 com o plano. Registrar data, SHA e ambiente.
