# Tasks: fix-prova-treino-somente-leitura

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. TDD (teste primeiro). Um worktree por
repositório.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run` · E2E `npm run test:e2e`

Branch: `fix/prova-treino-somente-leitura` nos dois repositórios. Fixtures sintéticas.

---

## 1. Backend — recusa e contrato (`D1`, `D2`)

- [ ] 1.1 Testes: PATCH (distância, data, observação) e exclusão de `PROVA` vinculado recusam com 422
      sem alterar treino, volume ou Prova, em revisão, aprovado e reaberto (`P1`, `P2`).
- [ ] 1.2 Guarda em `editarTreino` antes de `validarDataDentroDoPlano`; em `excluirTreino` entre as
      checagens de `APROVADO` e reaberto.
- [ ] 1.3 Reescrever os três testes de `D5` para afirmar a recusa.
- [ ] 1.4 `EditRejection.PROVA_VINCULADA` na ordem de `D2`; testes de policy, incluindo realizado.
- [ ] 1.5 Perfil do atleta devolve a recusa também fora de `APROVADO`; teste de que treino comum em
      revisão continua `editable=true` (`P3`, `P9`).
- [ ] 1.6 `allowableValues` e `@Schema` atualizados.
- [ ] 1.7 `TEMPO_ALTERADO` com teste: só o tempo objetivo alterado pelo atleta deixa pendência; pelo
      treinador, não; prova já pendente mantém o motivo (`P10`, `D3b`).
- [ ] 1.8 Acrescentar o stub da carga do treino ao teste de exclusão em plano reaberto
      (`TreinoPlanejadoServiceTest.java:1866-1874`).

## 2. Backend — reenvio ao relógio (`D3`)

- [ ] 2.1 Testes: nome e distância em plano aprovado publicam o evento e reiniciam a sincronização;
      sem canal, só marcam a edição (`P6`).
- [ ] 2.2 Testes: só o tempo objetivo, sem mudança, plano não aprovado, dia passado, hoje com
      relógio, `PERDIDO` e prova sem distância nem tempo não reenviam nem gravam registro (`P7`).
- [ ] 2.3 Testes: com envio em andamento a Prova é salva, nenhum evento é publicado e o status segue
      `SINCRONIZANDO` (`P8`); salvar a Prova restaura data, etapas e observação de um treino
      divergente (`P11`), sem tocar um treino vinculado convertido em outro tipo. O reagendamento do envio
      em curso é o `marcarNaTx`: conferir que há teste do processor para versão alterada.
- [ ] 2.4 Implementar em `atualizarTreinoVinculado`; tornar o coordinator acessível e ajustar
      quem constrói o service (testes e `EvalDeterministicGrader`).
- [ ] 2.5 Teste de integração: `PUT` da Prova por TECNICO e por ATLETA em plano aprovado gera o
      registro e o evento.

## 3. Front (`D4`)

- [ ] 3.1 `PlanoDetalhePanel`: treino da prova sem editar/excluir/abrir, com "Editar prova"; treino
      comum e `PROVA` sem `provaId` inalterados (`P4`, `P9`).
- [ ] 3.2 `CoachPlanReviewPage`: monta o `ProvasDialog`, recarrega pendentes ao fechar; exclusão
      mostra a mensagem do backend (`P5`).
- [ ] 3.3 `CurrentWeekPlan`: `podeEditar` respeita `editable` em revisão; "Editar prova" para
      `PROVA_VINCULADA` (`P4`).
- [ ] 3.4 `CoachAthleteProfilePage`: monta o `ProvasDialog`, abre também pelo card "Provas"
      ("Gerenciar provas"), recarrega perfil e provas ao fechar; a confirmação de exclusão diz que a
      prova será cancelada para quem não é ADMIN (`P5`, `P5a`).
- [ ] 3.4b `ProvaFormDialog`: trocar "Distância" limpa `distanciaKm` fora de `CUSTOMIZADA`; teste que
      afirma o payload (`P6a`). Conferir no navegador que salvar o tempo objetivo com segundos zero não
      dá 400 (o campo é `type="time"`).
- [ ] 3.5 Rótulo `PROVA_VINCULADA` em `watchChannel.ts`; teste no `TreinoCard` de planos.
- [ ] 3.6 E2E como TECNICO: na revisão e no perfil, "Editar prova" abre o diálogo e, salvo o tempo
      objetivo, o card mostra a duração nova (o ritmo não aparece no card). API simulada por
      `page.route`; o recálculo é coberto no backend.
- [ ] 3.7 Tipo e rótulo de `TEMPO_ALTERADO` na fila e no painel de provas, com teste (`P10`); o aviso de
      `AthleteRaceFormPage.tsx:75` passa a citar o tempo objetivo.

## 4. Validação

- [ ] 4.1 `./mvnw clean verify`, lint, build, `test:run` e E2E verdes.
- [ ] 4.2 Diff sem mudança em escrita ou recálculo de volume.
- [ ] 4.3 Nenhum teste afrouxado além dos quatro de `D5` e do stub de 1.8.

## Validação pós-deploy

Dono: fundador. Prazo: até 7 dias depois do deploy em `develop` do Railway. Nenhum gap se encerra com
o merge.

- [ ] V1 — Com atleta, plano aprovado e prova sintéticos e canal conectado: PATCH e exclusão do
      treino `PROVA` por API recusam com 422; alterar a distância da Prova atualiza o treino e o relógio
      recebe a distância nova.
- [ ] V2 — Contar treinos `PROVA` vinculados futuros com data diferente da Prova, com etapas ou
      observação, nome ou distância diferentes (somente leitura), inclusive vinculados convertidos em outro tipo; decidir o que fazer com os encontrados.
