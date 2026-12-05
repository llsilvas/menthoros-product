> **Bloqueada** até o gate da task 4.4 de `add-pain-attention-signal` (taxa de falso positivo do
> sinal `DOR_RECORRENTE` ≤ 30% em 2–4 semanas, com o sinal visível). Antes do `/implement`,
> revisar esta change inteira contra o código (`/change add-pain-adjust-suggestion`).
>
> Repo principal: `apps/menthoros-backend`, branch `feat/add-pain-adjust-suggestion`; cada bloco
> termina com `./mvnw clean test`. Blocos **front** terminam com
> `npm run lint && npm run build && npm run test:run`; **E2E** também com `npm run test:e2e`.

## Fase 0 — Antes do `/implement`
- [ ] 0.1 Registrar aqui o resultado do gate (episódios/semana, falso positivo)
- [ ] 0.2 Combinar com `redesign-coach-athlete-profile` o chip de `CRITICA` ("Atenção alta") e o
      comportamento de "Ajustar" em sugestão com `proposedAction` (rejeitar + `TreinoEditDialog`)
- [ ] 0.3 Conferir se `add-injury-clearance-flow` já criou a exceção `409` com `code` (reusar)
      e o próximo número livre de migration

## Fase 1 — Enums, flag, migration
- [ ] 1.1 `TipoSugestao.PAIN_ADJUST`; `StatusSugestao.EXPIRED`, `SUPERSEDED` (transições só a
      partir de `PENDING`). `SugestaoCoachServiceImpl.aprovar`/`rejeitar`: casos `EXPIRED` e
      `SUPERSEDED` no `switch` → `422` como `REJECTED` (hoje cairiam em `IllegalStateException`/500)
- [ ] 1.2 Migration (próximo número livre): recria `chk_sugestao_tipo` (+`PAIN_ADJUST`) e
      `chk_sugestao_status` (+`EXPIRED`, `SUPERSEDED`); atualiza o `COMMENT ON COLUMN
      tb_sugestao_coach.rejection_reason`; sem tocar dados
- [ ] 1.3 Flag `app.coach.sugestao.acao.enabled` (default `false`)
- [ ] 1.4 Testes: Flyway sobe; transições de `StatusSugestao`; `aprovar`/`rejeitar` em terminal → `422`

## Fase 4 — Estados terminais e rotina (PR 2)

### 4. Encerramento idempotente
- [ ] 4.1 `ProposedAction`/`TargetSnapshot`/`ReplacementPrescription` records + `parse(reasoningJson)`
      tolerante a campos desconhecidos e a JSON antigo sem `proposedAction`. O formato mantém
      `rationale`, `sourceRules` e `confidence` na raiz; `SugestaoCoachMapper` continua lendo
      `RecommendationExplanation` e ignora `episode`/`proposedAction` (teste de regressão do mapper)
- [ ] 4.2 `PainAdjustSuggestionRoutine.closeStale(atletaId)`: `PENDING` com `proposedAction`
      → `EXPIRED` (`expiresAt` vencido) ou `SUPERSEDED` (alvo não `PENDENTE`, removido ou versão
      ≠ snapshot), `reviewedAt = now`, `rejectionReason` sistêmico; `SELECT … FOR UPDATE`
- [ ] 4.3 Testes: alvo realizado; alvo removido; alvo editado; expiração; duas execuções
      concorrentes → uma transição

## Fase 5 — Sugestão com patch completo, rotina por atleta e gatilho por evento (PR 3)

### 5. Builder e rotina
- [ ] 5.1 `PainAdjustSuggestionBuilder.build(sinal, planoAprovado, hoje)`: treino-alvo (B2: só
      plano aprovado; pula realizado e `TODAY_ON_WATCH`; `AGUARDANDO_REVISAO` → sem ação),
      `targetSnapshot` com `versao`, `prescription` completa (1 etapa `CONTINUO` Z1 30 min,
      `zonaAlvo`, `percepcaoEsforcoEsperada` leve, `clearDistanciaKm = true`, `descricao` neutra),
      `summary` derivado da prescrição (template de observação, dias em `EEE dd/MM` pt-BR),
      `reasoningJson` = `RecommendationExplanation` + `episode` + `proposedAction`; sem candidato
      ou alvo bloqueado → sem `proposedAction` e `summary` de ajuste manual
- [ ] 5.2 **[P1]** `PainAdjustSuggestionRoutine.run(atletaId, hoje)`: `closeStale` → 
      `findPainInWindow` + `evaluateRecurringPain` + prova-alvo → builder; só em `modo = ATIVO`;
      `confidence` pela severidade. Não lê `getAttentionQueue` nem `primaryReason`
- [ ] 5.3 **[P1]** `SugestaoCoachGeneratorJob`: depois do laço atual, iterar
      `TreinoRealizadoRepository.findAthletesWithPainInWindow(tenantId, inicio, fim)` e chamar a
      rotina por atleta (não usar o corte `MAX_ITENS = 20` de `getAttentionQueue`); `MOTIVO_TIPO`
      e `MOTIVOS_IGNORADOS` não mudam por causa da dor
- [ ] 5.4 `PainFeedbackRecordedEvent` publicado em `AtletaTreinoFeedbackServiceImpl` (único
      escritor de `sensacoes`, `:53`) quando o feedback salvo contém `DOR`; listener
      `@TransactionalEventListener(AFTER_COMMIT)` roda a rotina para o atleta (idempotente:
      `uk_sugestao_pending` + encerramento)
- [ ] 5.5 Testes: alvo = próximo intensivo pendente; alvo bloqueado → sem ação e texto de ajuste
      manual; plano `AGUARDANDO_REVISAO` → sem ação; `uk_sugestao_pending` não conflita com
      `RECOVERY`; dor `ALTA` com `FADIGA` `CRITICA` ainda gera `PAIN_ADJUST`; atleta fora do top 20
      da fila ainda gera; template com/sem segundo intensivo; nenhum texto gerado contém região do
      corpo/termo clínico (lista negra no teste); evento às 20h gera a sugestão no mesmo dia; cron
      não duplica
- [ ] 5.6 Atualizar OpenAPI (`SugestaoCoachOutputDto.tipo`/`status`, `proposedAction` resumida com
      diff legível para o front: alvo, de → para)

## Fase 6 — Aprovar aplica o patch (PR 4)

### 6. `aprovar`, `editar`, "Ajustar"
- [ ] 6.1 `CodedConflictException(code, message)` + handler no `GlobalExceptionHandler` que
      responde `409` com `code` no corpo (`DomainConflictException` não tem `code`); teste do handler
- [ ] 6.2 `TreinoPlanejadoPatchDto` ganha limpeza explícita de `distanciaKm` (`clearDistanciaKm`,
      mesma ideia de `zonaAlvo` vazio = limpar) e `aplicarPatch` a respeita; o `PATCH` manual de
      treino continua igual quando o campo não vem
- [ ] 6.3 `aprovar`: `expiresAt` vencido → `409 SUGESTAO_EXPIRADA` (hoje só `listar` filtra); sem
      `proposedAction` → fluxo atual; `acao.enabled=false` → `409 ACAO_DESABILITADA`; alvo ausente →
      `409 ALVO_INEXISTENTE`; versão ≠ snapshot → `409 ALVO_ALTERADO`;
      `ApprovedWorkoutEditPolicy.avaliar(treino, hoje, hasWatch)` (com `hasWatch` de
      `ApprovedWorkoutEditContext.resolve(...)`) → `409` com o código da recusa; então
      `TreinoPlanejadoServiceImpl.editarTreino(planoId, treinoId, patchCompleto)` com
      `editReason = PAIN_INJURY` na mesma transação; `APPROVED` + audit (treino, versão
      antes/depois, reason)
- [ ] 6.4 `editar(summary)` (`PUT /api/v1/coach/sugestoes/{id}`) com `proposedAction` →
      `409 SUGESTAO_COM_ACAO_NAO_EDITAVEL`
- [ ] 6.5 Métrica `coach_sugestao_pain_adjust_aplicada_total`; audit de
      `coach-suggestion-decision-audit` registra aceita/ajuste manual/rejeitada + `rejectionReason`
- [ ] 6.6 Testes de integração: aprovação substitui o treino (tipo, duração, etapas, `zonaAlvo`,
      `distanciaKm` limpa, TSS recalculado com a percepção nova, `editedAfterApprovalAt`,
      `PlannedWorkoutPostApprovalEdit.reason = PAIN_INJURY`) e publica
      `WorkoutEditedAfterApprovalEvent` (reenvio depois do commit); **payload exportado ao relógio
      a partir de intervalado com repetições não tem etapa acima de Z2**; alvo realizado →
      `409 NOT_PENDING`; alvo alterado → `409`; falha no `editarTreino` → rollback; segunda
      aprovação no-op; expirada → `409`; `RECOVERY` antiga aprova só status; flag de ação
      desligada → `409`
- [ ] 6.7 **front** card de decisão/painel (o de `redesign-coach-athlete-profile` se já mergeado,
      senão `RecentSuggestionsPanel`): "Aceitar" mostra o diff (`Qui 12/11: Intervalado 60 min →
      Regenerativo 30 min`) e confirma; "Ajustar" = `rejeitar(AJUSTE_MANUAL)` + abre
      `TreinoEditDialog` no alvo; `409` mantém o card com a mensagem; chip "Atenção alta" em
      `CRITICA`; **[P3]** chips "RPE 4 → 6"/"Prova em N dias" das evidências
- [ ] 6.8 **[P3]** Backend: `SinalRecenteDto` ganha `evidence` (repassado do item da fila) e
      `sugestaoId` preenchido pela `PENDING` do mesmo atleta e do tipo mapeado
      (`DOR_RECORRENTE → PAIN_ADJUST`); hoje vem `null` em `CoachAthleteProfileServiceImpl`. Se
      `redesign-coach-athlete-profile` já tiver adicionado o campo, só reusar
- [ ] 6.9 **front** Testes de componente para 6.7
- [ ] 6.10 **E2E** `tests/e2e/coach/sugestao-dor.spec.ts`: sugestão `PAIN_ADJUST` pendente → Aceitar
      → diff → confirma → `POST .../aprovar` → linha de Qui vira "Regenerativo · 30 min" com selo
      de edição pós-aprovação; `409 ALVO_ALTERADO` mantém o card com erro; Ajustar rejeita e abre
      o diálogo — fluxo que escreve no plano do atleta, E2E obrigatório


## Fase 7 — Entrega
- [ ] 7.2 Revisão do template, da `descricao` e do `MOTIVO_TEXTO` por alguém com formação em
      educação física/fisiologia antes da fatia 2; registrar quem revisou no `proposal.md`
- [ ] 7.3 Fatia 2: `./mvnw clean test && npm run lint && npm run build && npm run test:run && npm run test:e2e`
      verdes; `acao.enabled=true` só em testes (Railway `develop`) até validar com um atleta real
- [ ] 7.4 Atualizar `specs/coach-pain-attention/spec.md` e o delta de
      `coach-suggestion-decision-audit` com o que divergiu; follow-ups: lista fechada de motivos de
      rejeição; editar a prescrição pela UI; integração com `rag-injury-aware-prescription`;
      limiares por assessoria
