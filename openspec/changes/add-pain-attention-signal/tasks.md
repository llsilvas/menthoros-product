> Repo principal: `apps/menthoros-backend`, branch `feat/add-pain-attention-signal`; cada bloco
> backend termina com `./mvnw clean test`, e o gate final é `./mvnw clean verify` (roda os `*IT`).
> Blocos **front** rodam no `apps/menthoros-front` (mesma branch) e terminam com
> `npm run lint && npm run build && npm run test:run`.
>
> **Ativação: o flag nasce `false`** e liga 7 dias depois do deploy do front (o front atual escreve
> "notei undefined" para motivo desconhecido, e o PWA só troca de versão no cold start). A fatia 2 (sugestão com edição de treino) está em
> `add-pain-adjust-suggestion`, bloqueada pelo gate da task 4.4. Identificadores novos em inglês
> (ADR-0007 do backend).

## Fase 0 — Antes do `/implement`
- [x] 0.1 Fechar P1, P2 e P3 no `proposal.md` (03/12: P2 (b) fica aqui; P1 e P3 foram para a fatia 2)
- [x] 0.2 Ordem de merge conferida em 03/12: esta entra antes de `add-injury-clearance-flow` (que
      reusa a query com `sensacoes`); `add-attention-reason-sem-sincronizacao`,
      `add-aviso-mensalidade` e `add-retention-radar-lite` fazem o rebase de quem mergear depois
- [x] 0.3 DoR 03/12 (`spec-reviewer` + Codex): gaps corrigidos no proposal, design e spec

## Fase 1 — Front (PR front)
- [x] 1f.1 **front** `DOR_RECORRENTE` na união de motivos (`types/Coach.ts`), "Dor recorrente" em
      `REASON_LABEL` e em `MOTIVO_TEXTO` o texto literal `"relatos de desconforto em mais de um treino recente"`;
      `DOR_RECORRENTE` em `MOTIVOS_DE_ENGAJAMENTO` (`coachInboxHelpers.ts:87`): com dor, a ação
      primária é conversar com o atleta (rascunho), não abrir o plano. Exceção mantida: plano
      `AGUARDANDO_REVISAO` continua com "Aprovar plano" como ação primária (`:100`), porque a revisão
      é onde o coach ajusta a carga
      (`features/coach/components/coachInboxHelpers.ts`)
- [x] 1f.2 **front** Teste: item `DOR_RECORRENTE` mostra "Dor recorrente" no Inbox, a ação
      primária é conversar e o rascunho traz o texto literal (sem "undefined"); com plano
      `AGUARDANDO_REVISAO`, a ação primária continua "Aprovar plano"
- [x] 1f.3 **front** E2E (contrato de API, regra do `CLAUDE.md` do front): estender a spec do Inbox
      com um item `DOR_RECORRENTE` mockado e checar rótulo e ação primária

## Fase 2 — Sinal no backend (PR backend, flag `false`)

### 2. Enum e evaluator
- [x] 2.1 `MotivoAtencao.DOR_RECORRENTE(55, "Dor relatada em 2 ou mais dias da última semana: conversar com o atleta antes de ajustar a carga.")`
- [x] 2.2 Record `RecentWorkout(date, type, rpe, pain, comment)` e
      `CoachAttentionSignalEvaluator.evaluateRecurringPain(workouts, daysToTargetRace)`:
      `JANELA_DIAS = 7`, `MINIMO_DIAS = 2` (comentário `shortcut:`), agrupa por dia (dia com dor =
      qualquer sessão com `DOR`), `ALTA`, `CRITICA` quando os dois últimos dias têm dor, evidências
      `("Dor dd/MM", "tipo · RPE n — \"comentário\"")` (≤ 3 dias, sessão com `DOR` de maior RPE,
      comentário em 140 + "…"), depois `("RPE", "a → b")` e `("Prova-alvo", "em N dias")` com prova
      em ≤ 14 dias
- [x] 2.3 Testes do evaluator (`@Nested`, records, sem entidade): 1 dia → empty; 2 sessões no
      mesmo dia → empty; fora da janela → empty; dia sem dor no meio → `ALTA`; dia sem dor depois
      do último com dor → `ALTA`; dois últimos dias com dor → `CRITICA`; sessões com e sem dor no
      mesmo dia → dia com dor, evidência com o RPE da sessão com dor; RPE e prova como evidência
      sem mudar severidade; `("RPE", "a → b")` só quando subiu (igual ou caiu → sem a evidência);
      `rpe` nulo → evidência sem RPE e sem a evidência de subida; comentário nulo; comentário de 1000 → 140 + "…"

### 3. Fila
- [x] 3.1 `TreinoRealizadoRepository.findWithSensacoesForPainWindow` (`@Query`, `JOIN FETCH
      sensacoes`, tenant, atleta, janela, sem `CANCELADO` com `NULL` contando, como em `:146`).
      Teste de repositório (Testcontainers): carrega `sensacoes`, isola tenant, exclui `CANCELADO`
- [x] 3.2 `CoachAttentionQueueServiceImpl.montarItem`: com `app.coach.atencao.dor.enabled`
      (`@Value`, default `false`), busca os realizados da janela, mapeia os com sensações
      informadas (`sensacoes` não vazio) para `RecentWorkout`, busca a prova-alvo
      (`findUpcomingByAtletaIdAndTenantId` + primeira `provaAlvo`) e chama o evaluator
- [x] 3.3 `SugestaoCoachGeneratorJob`: `DOR_RECORRENTE` em `MOTIVOS_IGNORADOS`
- [x] 3.4 Testes de serviço: mesma severidade → dor vence fadiga; dor `ALTA` com `FADIGA`
      `CRITICA` → principal `FADIGA` e dor como evidência; realizado sem sensações (sem feedback ou só RPE) não rebaixa;
      outro tenant não aparece; flag `false` não chama as queries; job não cria sugestão para
      `DOR_RECORRENTE`
- [x] 3.5 Teste ArchUnit (D3): nenhuma classe `*PromptDataBuilder`/`*PromptBuilder` acessa
      `TreinoRealizado#getFeedbackAtleta`, `SinalAtencao#evidencias` nem
      `CoachAttentionItemOutputDto#evidence`
- [x] 3.6 Gate: `./mvnw clean verify`

## Fase 3 — Entrega e piloto
- [x] 4.2 `episodios-dor.sql` nesta pasta (D5): um episódio por (atleta, t0), mesmos filtros da
      fila, edição do plano em ≤ 24 h (`tb_planned_workout_post_approval_edit.edited_at` entre t0 e
      t0 + 24 h, em treino planejado do atleta; t0 = `feedback_registrado_em AT TIME ZONE 'UTC'`;
      conferir o fuso da JVM no Railway); testar com dados fixos no banco local
      — 03/12: testada com tabelas temporárias de mesmo nome no banco local (6 casos: âncora,
      episódio novo após 7 dias, intervalo de 8 dias, `CANCELADO`, feedback atrasado, sensação
      sem `DOR`). Fuso: sem `TZ`/`user.timezone` no Railway (develop e production), no `Dockerfile`
      e nos `application*.yml`, então a JVM roda no padrão UTC da imagem e o `AT TIME ZONE 'UTC'` vale
      (4.1, 4.3, 4.4 e 4.5 movidas para "Validação pós-deploy" em 12-12: são operação em produção.)

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

- [ ] 4.1 PRs mergeados em `develop` (flag `false`). Ligar `APP_COACH_ATENCAO_DOR_ENABLED=true` no
      Railway 7 dias depois do deploy do front no ambiente **e** depois de cada coach do piloto
      confirmar que fechou e reabriu o app (o PWA só troca de versão no cold start). Mesma regra em `main`. Confirmar com o
      usuário antes de mudar a variável
      — 03/12: front #241 e backend #276 mergeados em `develop`; flag ligado no Railway `develop`.
      Falta `main`: promoção `develop → main` e os 7 dias + confirmação dos coaches
  - responsável: fundador · prazo: a partir de 2026-12-11 (7 dias do front em `main`) · evidência esperada: data da virada do flag em `main` e confirmação dos coaches
- [ ] 4.3 Revisão semanal: rodar a 4.2 em produção, guardar o resultado no `proposal.md` e o coach
      marca cada episódio como "útil" ou "ruído"
  - responsável: fundador (consulta só leitura no banco de produção) + coaches do piloto · prazo: semanal, até o gate da 4.4
- [ ] 4.4 **Gate da fatia 2:** com ≥ 5 episódios (até 6 semanas), registrar no `proposal.md` a meta
      de ação e a taxa de "ruído". Com ≤ 30%, desbloquear `add-pain-adjust-suggestion`. Acima,
      revisar B1. Sem 5 episódios em 6 semanas, registrar "sinal raro" e não abrir a fatia 2
  - responsável: fundador · prazo: 6 semanas após a virada do flag em `main` (ainda não registrada) · referência: `add-pain-adjust-suggestion` depende deste gate
- [ ] 4.5 Atualizar a spec com o que divergiu
  - responsável: sessão de engenharia, depois da 4.4
