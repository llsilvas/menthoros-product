# Tasks: add-reopened-plan-push-gate

**Implementação autorizada pelo fundador (2026-12-13).** `add-reopened-plan-workout-freeze`
mergeada em `develop` (backend #290, `18a7ea65`).

TDD (teste primeiro). Só backend.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)

Branch: `feat/add-reopened-plan-push-gate`. Fixtures sintéticas. Nada roda contra produção.

---

## 0. Verificar as premissas

- [x] 0.1 Confirmar em `develop` o campo `revisaoPendente` em `TreinoPlanejado` (mãe mergeada).
      Confirmado no DoR em `18a7ea6`: `TreinoPlanejado.java:86`.
- [x] 0.2 Reconferir as linhas citadas no `design.md` contra o HEAD de `develop`. Remedidas em
      `18a7ea6` na revisão do DoR rodada 1.

## 1. Gate (backend)

- [x] 1.1 Testes (vermelho) em `IntervalsIcuPushProcessorTest`: `EM_REVISAO` sem mutação e sem
      tentativa; treino em revisão que virou `DESCANSO` sai `EM_REVISAO` sem resetar vínculo; treino em
      revisão com `SINCRONIZANDO` na janela sai `CLAIM_PERDIDO` (`D6`, `N7g`). Em `IntervalsIcuPushListenerTest`: `externalId` do treino em revisão mantido no conjunto,
      sem órfão (`D6`, `N7q`). Em `WorkoutEditedPushListenerTest`: `EM_REVISAO` não atualiza
      `ultimaSincronizacao`.
      verify: os testes novos falham pelo motivo esperado (resultado inexistente / reset de vínculo).
- [x] 1.2 Resultado `EM_REVISAO` em `claimNaTx` depois da checagem de envio em andamento e antes da
      conversão; em `findAllAguardandoRetryIntervalsIcu`, filtro `revisaoPendente = false` e
      `JOIN FETCH t.planoSemanal`, com teste de repositório.
      verify: testes da 1.1 verdes.
- **Validação:** `./mvnw clean test`

## 2. Envio em voo e conflito (backend)

- [x] 2.1 Teste (vermelho): versão divergente com sucesso → `AGUARDANDO_RETRY` com `externalId`
      gravado; com erro na quinta tentativa → `AGUARDANDO_RETRY` com tentativas zeradas; versão igual →
      comportamento atual; resultado devolvido continua o do HTTP (`D6b`, `N7k`, `N7n`).
- [x] 2.2 Versão do claim (`getVersao()` depois do `saveAndFlush`) no `ClaimResultado` (só no
      `reclamado`); comparação em `marcarNaTx` com `reiniciarSincronizacao` em qualquer desfecho
      quando diverge (`D6b`).
      verify: testes da 2.1 verdes.
- [x] 2.3 Teste (vermelho) e recuperação do conflito otimista na TX-A e na TX-B, refeito uma vez com
      releitura; segundo conflito seguido loga e retorna sem relançar (`D6c`, `N7o`).
      verify: teste do segundo conflito confirma que nenhuma exceção sai de `processar`.
- **Validação:** `./mvnw clean test`

## 3. Reconciliação (backend)

- [x] 3.1 Extrair o corpo de `IntervalsIcuPushListener.onPlanoAprovado` para o método público
      síncrono `reprocessarPlano(planoId, atletaId, tenantId)`; `onPlanoAprovado` só delega. Sem
      mudança de comportamento (refactor coberto pelos testes existentes do listener).
      verify: `IntervalsIcuPushListenerTest` verde sem alteração de asserção.
- [x] 3.2 Teste (vermelho) e suspensão de `removerOrfaos` em lote com algum `CLAIM_PERDIDO`, com log
      `info` (`D6e`, `N7r`). `ResultadoPush.externalIdRelido` preenchido pelo claim em todo desfecho
      com releitura, e usado pelo listener antes de `treinoOrigem.getExternalId()` (`D6e`, `N7s`),
      com os testes do processor e do listener do plano de teste.
- [x] 3.3 `ResultadoPush.vinculoRemovido`, verdadeiro só quando `claimNaTx` reseta o vínculo (teste em
      `IntervalsIcuPushProcessorTest`). Teste (vermelho) em `IntervalsIcuRetrySchedulerImplTest`:
      `NAO_EXPORTAVEL` com `vinculoRemovido` chama `reprocessarPlano` com o plano do treino, mesmo com
      candidato sem `externalId`; sem `vinculoRemovido`, não chama (`D6d`, `N7p`). Implementação no
      `processarRetry`; os testes existentes do scheduler ganham o mock do listener (construtor).
- **Validação:** `./mvnw clean verify`

## Follow-ups (fora desta change)

Levantados no `/qa` de 2026-12-14. Não bloqueiam o PR.

- **Órfão sem nova tentativa:** `claimNaTx` limpa o vínculo antes da limpeza no dispositivo. Se ela
  falhar ou for adiada (claim perdido ou treino com falha no lote), o retry não seleciona o treino de
  novo e o evento antigo fica até a próxima reconciliação do plano. Remoção pendente persistida exige
  schema (ver `D6d`, limite aceito).
- **Retry reenvia o plano inteiro:** o `reprocessarPlano` do `D6d` não considera o limite de
  tentativas dos demais treinos. Apontado só pelo clean-code-reviewer; não verificado no código.

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

Depende de autorização específica do fundador. Nenhum gap se encerra com o merge.

- [ ] V1 — Critérios `N7g`, `N7k` · Ambiente: testes do Railway (`develop`) · Componente:
      `menthoros-backend`. Com atleta sintético conectado ao intervals.icu de teste: treino com retry
      pendente, plano reaberto e treino editado → nada chega ao calendário do intervals.icu; aprovar →
      a versão nova chega no mesmo evento.
