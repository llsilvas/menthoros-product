# Tasks: add-reopened-plan-push-gate

**`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** Só entra em execução com autorização separada do
fundador **e** depois de `add-reopened-plan-workout-freeze` mergeada em `develop`.

TDD (teste primeiro). Só backend.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)

Branch: `feat/add-reopened-plan-push-gate`. Fixtures sintéticas. Nada roda contra produção.

---

## 0. Verificar as premissas

- [ ] 0.1 Confirmar em `develop` o campo `revisaoPendente` em `TreinoPlanejado` (mãe mergeada). Se não,
      parar.
- [ ] 0.2 Reconferir as linhas citadas no `design.md` contra o HEAD de `develop`.

## 1. Gate (backend)

- [ ] 1.1 Testes (vermelho) em `IntervalsIcuPushProcessorTest` e `IntervalsIcuPushListenerTest`:
      `EM_REVISAO` sem mutação e sem tentativa; `externalId` mantido no conjunto, sem órfão (`D6`, `N7g`).
- [ ] 1.2 Resultado `EM_REVISAO` em `claimNaTx`, antes de `registrarTentativaSincronizacao`; filtro
      `revisaoPendente = false` em `findAllAguardandoRetryIntervalsIcu`.
- **Validação:** `./mvnw clean test`

## 2. Envio em voo (backend)

- [ ] 2.1 Teste (vermelho): versão divergente com sucesso → `AGUARDANDO_RETRY` com `externalId`
      gravado; com erro na quinta tentativa → `AGUARDANDO_RETRY` com tentativas zeradas; versão igual →
      comportamento atual (`D6b`, `N7k`, `N7n`).
- [ ] 2.2 Versão do claim no `ClaimResultado`; comparação em `marcarNaTx` com
      `reiniciarSincronizacao` em qualquer desfecho quando diverge (`D6b`).
- [ ] 2.3 Teste (vermelho) e recuperação do conflito otimista da TX-B com uma nova marcação (`D6c`, `N7o`).
- [ ] 2.4 Teste (vermelho) em `IntervalsIcuRetrySchedulerImplTest` e chamada de `removerOrfaos` da data
      quando o retry recebe `NAO_EXPORTAVEL` de treino com vínculo anterior (`D6d`, `N7p`).
- **Validação:** `./mvnw clean verify`

## Validação pós-deploy

Depende de autorização específica do fundador. Nenhum gap se encerra com o merge.

- [ ] V1 — Critérios `N7g`, `N7k` · Ambiente: testes do Railway (`develop`) · Componente:
      `menthoros-backend`. Com atleta sintético conectado ao intervals.icu de teste: treino com retry
      pendente, plano reaberto e treino editado → nada chega ao calendário do intervals.icu; aprovar →
      a versão nova chega no mesmo evento.
