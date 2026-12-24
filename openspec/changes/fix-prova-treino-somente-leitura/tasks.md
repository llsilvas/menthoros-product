# Tasks: fix-prova-treino-somente-leitura

`IMPLEMENTATION_AUTHORIZATION = GRANTED` (fundador, 2026-12-24). DoR READY em 2026-12-24 (spec `333420f1`). TDD (teste primeiro). Um worktree por
repositório.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run` · E2E `npm run test:e2e`

Branch: `fix/prova-treino-somente-leitura` nos dois repositórios. Fixtures sintéticas.

Ordem: seção 1, depois 2 (depende de 1.4), depois 3 (3.1 a 3.5 e 3.8 são independentes entre si;
3.6 por último). Dentro de 1 e 2, os testes vêm antes da implementação.

---

## 1. Backend — recusa e contrato (`D1`, `D2`)

- [x] 1.1 Testes: PATCH (distância, data, observação) e exclusão de `PROVA` vinculado recusam com 422
      sem alterar treino, volume ou Prova, em revisão, aprovado e reaberto (`P1`, `P2`).
      verify: `./mvnw test -Dtest=TreinoPlanejadoServiceTest` verde com os casos novos falhando antes de 1.2 (RED)
- [x] 1.2 Guarda em `editarTreino` antes de `validarDataDentroDoPlano`; em `excluirTreino` entre as
      checagens de `APROVADO` e reaberto.
      verify: `./mvnw test -Dtest=TreinoPlanejadoServiceTest` verde, casos de 1.1 verdes
- [x] 1.3 Reescrever os três testes de `D5` para afirmar a recusa.
      verify: `./mvnw test -Dtest=TreinoPlanejadoServiceTest` verde; os três testes afirmam a recusa
- [x] 1.4 `EditRejection.PROVA_VINCULADA` na ordem de `D2`; testes de policy, incluindo realizado.
      verify: `./mvnw test -Dtest=ApprovedWorkoutEditPolicyTest` verde
- [x] 1.5 Perfil do atleta devolve a recusa também fora de `APROVADO`; teste de que treino comum em
      revisão continua `editable=true` (`P3`, `P9`).
      verify: `./mvnw test -Dtest=CoachAthleteProfileServiceImplTest` verde
- [x] 1.6 `allowableValues` e `@Schema` atualizados.
      verify: `grep -rn PROVA_VINCULADA src/main/java/br/com/menthoros/backend/dto` acha os dois DTOs
- [x] 1.7 `TEMPO_ALTERADO` com teste: só o tempo objetivo alterado pelo atleta deixa pendência; pelo
      treinador, não; prova já pendente mantém o motivo (`P10`, `D3b`).
      verify: `./mvnw test -Dtest=ProvaServiceImplTest` verde
- [x] 1.8 Acrescentar o stub da carga do treino ao teste de exclusão em plano reaberto
      (`TreinoPlanejadoServiceTest.java:1866-1874`).
      verify: `./mvnw test -Dtest=TreinoPlanejadoServiceTest` verde

## 2. Backend — reenvio ao relógio (`D3`)

- [x] 2.1 Testes: nome e distância em plano aprovado publicam o evento e reiniciam a sincronização;
      sem canal, só marcam a edição (`P6`).
      verify: `./mvnw test -Dtest=ProvaNoPlanoServiceAtualizarVinculadoTest` verde com os casos novos falhando antes de 2.4 (RED)
- [x] 2.2 Testes: só o tempo objetivo, sem mudança, plano não aprovado, dia passado, hoje com
      relógio, `PERDIDO` e prova sem distância nem tempo não reenviam nem gravam registro (`P7`).
      verify: `./mvnw test -Dtest=ProvaNoPlanoServiceAtualizarVinculadoTest` verde (mesma observação de 2.1)
- [x] 2.3 Testes: com envio em andamento a Prova é salva, nenhum evento é publicado e o status segue
      `SINCRONIZANDO` (`P8`); salvar a Prova restaura data, etapas e observação de um treino
      divergente (`P11`), sem tocar um treino vinculado convertido em outro tipo. O reagendamento do envio
      em curso é o `marcarNaTx`: conferir que há teste do processor para versão alterada.
      verify: `./mvnw test -Dtest=ProvaNoPlanoServiceAtualizarVinculadoTest,IntervalsIcuPushProcessorTest` verde
- [x] 2.4 Implementar em `atualizarTreinoVinculado`; tornar o coordinator acessível e ajustar
      quem constrói o service (testes e `EvalDeterministicGrader`). Injetar também o que os passos de `D3` usam (conversor,
      `AtletaHojeResolver`); limpar `etapas` só se não for nula.
      verify: `./mvnw test -Dtest='ProvaNoPlanoService*Test'` verde e `./mvnw clean test` compilando o grader
- [x] 2.5 Teste de integração: `PUT` da Prova por TECNICO e por ATLETA em plano aprovado gera o
      registro e o evento.
      verify: `./mvnw clean verify` com o teste de integração novo executado

## 3. Front (`D4`)

- [x] 3.1 `PlanoDetalhePanel`: treino da prova sem editar/excluir/abrir, com "Editar prova"; treino
      comum e `PROVA` sem `provaId` inalterados (`P4`, `P9`).
      verify: `npx vitest run PlanoDetalhePanel` verde
- [x] 3.2 `CoachPlanReviewPage`: monta o `ProvasDialog`, recarrega pendentes ao fechar; exclusão
      mostra a mensagem do backend (`P5`).
      verify: `npx vitest run CoachPlanReviewPage` verde
- [x] 3.3 `CurrentWeekPlan`: `podeEditar` respeita `editable` em revisão; "Editar prova" para
      `PROVA_VINCULADA` (`P4`).
      verify: `npx vitest run CurrentWeekPlan` verde
- [x] 3.4 `CoachAthleteProfilePage`: monta o `ProvasDialog`, abre também pelo card "Provas"
      ("Gerenciar provas"), recarrega perfil e provas ao fechar; a confirmação de exclusão diz que a
      prova será cancelada para quem não é ADMIN (`P5`, `P5a`).
      verify: `npx vitest run CoachAthleteProfilePage` verde
- [x] 3.5 Rótulo `PROVA_VINCULADA` em `watchChannel.ts`; teste no `TreinoCard` de planos.
      verify: `npx vitest run TreinoCard watchChannel` verde
- [x] 3.6 E2E como TECNICO: na revisão e no perfil, "Editar prova" abre o diálogo e, salvo o tempo
      objetivo, o card mostra a duração nova (o ritmo não aparece no card). API simulada por
      `page.route`; o recálculo é coberto no backend.
      verify: `npm run test:e2e` verde, com o spec novo na lista
- [x] 3.7 Tipo e rótulo de `TEMPO_ALTERADO` na fila e no painel de provas, com teste (`P10`); o aviso de
      `AthleteRaceFormPage.tsx:75` passa a citar o tempo objetivo.
      verify: `npx vitest run coachRaceAdapters AthleteRaceFormPage` verde
- [x] 3.8 `ProvaFormDialog`: trocar "Distância" limpa `distanciaKm` fora de `CUSTOMIZADA` (`P6a`) e o
      tempo objetivo é normalizado para `HH:mm:ss` no payload; teste que afirma o payload nos dois casos.
      verify: `npx vitest run ProvaFormDialog` verde

## 4. Validação

- [x] 4.1 `./mvnw clean verify`, lint, build, `test:run` e E2E verdes.
      verify: saída dos quatro comandos sem falha
- [x] 4.2 Diff sem mudança em escrita ou recálculo de volume.
      verify: `git diff origin/develop` sem mudança em `atualizarVolume` nem em `ajustarVolumePlano`
- [x] 4.3 Nenhum teste afrouxado além dos quatro de `D5` e do stub de 1.8.
      verify: `git diff origin/develop -- src/test` revisado
- [x] 4.4 Acrescentar ao delta `prova-atencao-coach` os dois cenários de `P10`.
      verify: o delta tem os cenários "P10" e "P10 — prova já pendente"

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

Dono: fundador. Prazo: até 7 dias depois do deploy em `develop` do Railway. Nenhum gap se encerra com
o merge.

- [ ] V1 — Com atleta, plano aprovado e prova sintéticos e canal conectado: PATCH e exclusão do
      treino `PROVA` por API recusam com 422; alterar a distância da Prova atualiza o treino e o relógio
      recebe a distância nova.
- [ ] V2 — Contar treinos `PROVA` vinculados futuros com data diferente da Prova, com etapas ou
      observação, nome ou distância diferentes (somente leitura), inclusive vinculados convertidos em outro tipo; decidir o que fazer com os encontrados.
