# Tasks — update-privacy-policy-injury-report

> Front: branch `docs/update-privacy-policy-injury-report` em `apps/menthoros-front`, gate
> `npm run lint && npm run build && npm run test:run`. Backend: mesma branch em
> `apps/menthoros-backend`, gate `./mvnw clean verify`. Ordem de publicação: design D3.

## 1. Conferência (antes do texto)
- [x] 1.1 Conferir no código o que entra no prompt da geração de planos sobre lesão
      (`AlertasPromptFormatter`) e o que não entra (comentário pós-treino, observação do treinador,
      evidências da fila). Registrar no `proposal.md` qualquer divergência das premissas
      — 04/12: texto de lesão só no prompt de geração (`AlertasPromptFormatter`,
      `DisponibilidadePromptFormatter`); `feedbackAtleta` e evidências da fila fora (ArchUnit
      `AthleteCommentNeverInPromptArchTest`); observação do treinador ainda não existe (é da flow).
      Divergência: o início da observação do treino manual intervalado vai
      (`VariabilidadePromptFormatter:108`) — entrou no texto da 3.1 e no CA2
- [x] 1.2 Conferir com a spec de `add-injury-clearance-flow` os nomes dos sinais, a anonimização
      (task 2.2c) e o que o atleta vê — 04/12: "sem dor" e "liberado pelo médico"; a 2.2c apaga
      o texto; o atleta vê a decisão e a observação do treinador (que não vai à IA)
- [x] 1.3 Ler o valor de `LGPD_CONSENT_ENFORCEMENT` em produção e registrar no `proposal.md` se,
      entre o bump e o aceite, as APIs do treinador respondem 403 (o diálogo aparece em qualquer
      modo) — 04/12: nenhuma variável `LGPD_*` no Railway (develop e production); vale o default
      `report-only`, então não há 403, e a versão vem do default do `application.yml`

## 2. Front — texto da Política
- [x] 2.1 Seções 2.1, 3.1 e 10 em `politicaPrivacidadeConteudo.ts` (proposal, "What Changes");
      `POLITICA_VERSAO`/`POLITICA_ATUALIZADA_EM` com a data de publicação; comentário de histórico
      no topo do arquivo
- [x] 2.2 `PrivacidadePage.test.tsx`: data de vigência nova e os trechos do CA5. E2E de trajeto
      (`consentimento-trajeto.spec.ts`, `share-workout-mapa.spec.ts`,
      `share-workout-esteira.spec.ts`) afirmam a data literal no POST: trocar por `POLITICA_VERSAO`
      importada, para o próximo bump não quebrar de novo. verify: gate do front + `npm run test:e2e`
      — 04/12: versão `2026-12-04` (ajustar se o merge for em outra data). O E2E da página também
      afirmava a data por extenso; trocado por `POLITICA_ATUALIZADA_EM`. Gate verde (3198 testes);
      E2E 199/202 na suíte cheia, as 3 falhas passaram isoladas (2 sem relação: `smoke-tema`, `inbox`)

## 3. Backend — versão
- [x] 3.1 Default de `LGPD_POLICY_VERSION` no `application.yml` com a mesma data, e as asserções
      da data antiga em `LgpdPolicyVersionDefaultTest` e `WaitlistControllerIT`. verify:
      `./mvnw clean verify` — 04/12: `2026-12-04`, verify verde
- [x] 3.2 Sem variável no Railway (task 1.3): o bump é o deploy do backend. Mergear o PR do
      backend em `develop` só depois do front de `develop` no ar, e na promoção a `main` o front
      antes do backend (D3) — 04/12: `develop` com front#243 (`0e57401`) e backend#278 (`d20504f`),
      mergeados 17:41 UTC. Pendente a promoção a `main`, na mesma ordem

## 4. Validação
- [x] 4.1 Em `develop` (Railway): `/privacidade` mostra a data nova; aceite do treinador grava a
      versão nova; cliente com a versão antiga toma `409 CONSENT_VERSION_STALE` e se recupera
      (CA4); trajeto aparece desligado e o reaceite grava a versão nova (CA6) — 04/12:
      `/privacidade` com "4 de dezembro de 2026" (só após recarregar sem cache: PWA servia o bundle
      antigo, risco aceito no Impact); treinador reabriu o diálogo e gravou `2026-12-04` (antes
      `2026-11-15`); atleta com a chave de trajeto desligada no perfil, aceite gravou
      `2026-12-04`/`CONCEDIDO` sem 409. Não exercitado: recuperação do 409 com `me` defasado (coberto
      por teste do `CoachLayout`) e o "desligado após o bump" com consentimento prévio (develop não
      tinha nenhum)
- [x] 4.2 Marcar a task 0.2 de `add-injury-clearance-flow` quando a Política estiver em `production`
      — 05/12: em `production` com backend#279 (`3654329`, 03:15 UTC) e front#244 (`fcd0dcf`,
      10:03 UTC); bundle de prod com `2026-12-04`. Ordem saiu invertida (backend 7 h antes do
      front): na janela, aceite de trajeto tomaria 409; logs de prod sem `CONSENT_VERSION_STALE`
