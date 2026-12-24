# Tasks: fix-prova-treino-somente-leitura

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. TDD (teste primeiro). Um worktree por
repositório; backend entra em `develop` antes do front.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run`

Branch: `fix/fix-prova-treino-somente-leitura` nos dois repositórios. Fixtures sintéticas.
O **bloco 4 depende da Q1** e o **bloco 5 da Q2**: se a resposta for a opção (b), o bloco sai.

---

## 0. DoR

- [x] 0.1 Reconferir em `develop` os fatos de código do handoff e desta change (2026-12-24; backend
      `a58f08a`, front `21a39dc`; linhas no `proposal.md` e no `design.md`).
- [x] 0.2 Listar os testes que editam ou excluem treino vinculado: só
      `TreinoPlanejadoServiceTest:1815`, `:1878` e `:1900`; viram recusa (E1).
- [ ] 0.3 Pre-mortem cross-model (Codex) sobre o `design.md`; achados em "Riscos e mitigações".
- [ ] 0.4 Fundador responde a Q1 (destino do caminho para a Prova).
- [ ] 0.5 Fundador responde a Q2 (reenvio nesta change, inclusive atleta como autor e prova de hoje).
- [ ] 0.6 Fundador responde a Q4 (perda da personalização do treino da prova).
- [ ] 0.7 Ajustar tamanho, critérios e blocos 4 e 5 às respostas; autorização de implementação.

## 1. Backend — recusa e contrato

- [ ] 1.1 RED: PATCH de distância, de data e de tipo em `PROVA` vinculado, com plano em revisão, reaberto e
      aprovado, responde 422; treino, volumes e captura inalterados, sem `save` (`P1`).
- [ ] 1.2 RED: exclusão de `PROVA` vinculado nos três status responde 422 com a mensagem que orienta a cancelar a prova (`P2`).
- [ ] 1.3 Converter em recusa os testes `treinoDeProvaRecaptura`, `vinculadoAProvaNaoLiga` e
      `vinculadoConvertidoEmOutroTipoLiga` (`P1`, E1).
- [ ] 1.4 GREEN: guarda em `editarTreino` antes da captura; em `excluirTreino`, busca do treino e guarda antes
      das checagens de plano (`D1`).
- [ ] 1.5 RED/GREEN: `EditRejection.PROVA_VINCULADA` antes de status e data em `avaliar`; listagem e perfil
      aprovados devolvem `editable=false` (`P3`, `D2`).
- [ ] 1.6 RED/GREEN: perfil devolve `provaId` só para treino vinculado e, em revisão, `editable=false` com
      `PROVA_VINCULADA`; `@Schema` atualizados (`P4`, `D2`).
- [ ] 1.7 Teste: treino comum, `PROVA` sem vínculo e treino vinculado já convertido em outro tipo seguem
      editáveis e excluíveis (`P6`, `N5`).
- [ ] 1.8 Validação: `./mvnw clean test` verde.

## 2. Backend — espelho

- [ ] 2.1 Teste: `atualizarProva` mudando nome, distância e tempo objetivo deixa o treino igual à Prova e o
      volume recalculado; troca de data move o treino (`P5`).
- [ ] 2.2 RED/GREEN: treino vinculado com etapas antigas fica sem etapas depois de alterar a Prova (`P5`, `D4`).
- [ ] 2.3 Teste: treino realizado não muda (`N3`).
- [ ] 2.4 Validação: `./mvnw clean test` verde.

## 3. Front — bloqueio

- [ ] 3.1 `provaId` em `TreinoPlanejadoResumoDto` (`types/AtletaPerfilCoach.ts`) e helper `isTreinoDaProva`,
      com teste para tipo `PROVA` sem `provaId` e outro tipo com `provaId` (`P4`, `P6`).
- [ ] 3.2 RED/GREEN: `PlanoDetalhePanel` em revisão não oferece editar, excluir nem corpo clicável no treino da
      prova, e mostra o cadeado; treino comum mantém tudo (`P4`, `P6`).
- [ ] 3.3 RED/GREEN: `CurrentWeekPlan` em revisão e em aprovado mostra o cadeado no treino da prova; perfil sem
      os campos novos mantém o comportamento atual (`P4`, R5).
- [ ] 3.4 RED/GREEN: rótulo `PROVA_VINCULADA` em `watchChannel.ts`, visível também no `TreinoCard` do
      `PlanosDialog` (`P3`).
- [ ] 3.5 Validação: `npm run lint && npm run build && npm run test:run` verdes.

## 4. Front — caminho para a Prova (depende da Q1)

- [ ] 4.1 RED/GREEN: componente que busca a Prova pelo id, abre o `ProvaFormDialog` e salva; erro de busca e de
      gravação visível (`P7`, `D6`).
- [ ] 4.2 RED/GREEN: ação "Editar prova" na revisão e na semana vigente, com recarregamento ao salvar; ausente
      em treino realizado (`P7`, `N3`).
- [ ] 4.3 RED/GREEN: trocar a data pelo card avisa, antes de salvar, que o plano pode reabrir e perder treinos do
      novo dia (R9).
- [ ] 4.4 RED/GREEN: a mesma ação no `TreinoCard` do `PlanosDialog` (`P7`).
- [ ] 4.5 E2E: na revisão, abrir a Prova pelo card, mudar a distância e ver o treino atualizado (`P7`).
- [ ] 4.6 Validação: `npm run lint && npm run build && npm run test:run` verdes.

## 5. Backend — reenvio ao relógio (depende da Q2)

- [ ] 5.1 RED: plano aprovado com canal, mudar nome, distância ou tempo objetivo reinicia a sincronização e
      publica um evento só do treino vinculado (`P8`).
- [ ] 5.2 RED: não publica com campo que não afeta o treino, sem canal, plano em revisão, treino realizado ou
      perdido, data passada e hoje com relógio (`N1`, `N2`, `N3`, `D5`).
- [ ] 5.3 RED: com envio em andamento, a Prova salva, nada é publicado e o estado segue `SINCRONIZANDO`; a
      marcação seguinte leva a `AGUARDANDO_RETRY` (`N4`).
- [ ] 5.4 GREEN: extrair o reenvio do `PostApprovalEditCoordinator` para componente reutilizável e chamá-lo em
      `atualizarTreinoVinculado`; sem `editedAfterApprovalAt` nem registro de edição (`D5`, E2).
- [ ] 5.5 Teste: PATCH comum em plano aprovado mantém selo, registro e reenvio (`P6`).
- [ ] 5.6 Validação: `./mvnw clean test` verde.

## 6. Verificação

- [ ] 6.1 `./mvnw clean verify` e `npm run lint && npm run build && npm run test:run` verdes.
- [ ] 6.2 Revisar o diff: nenhuma regra de volume alterada; nenhum teste afrouxado além dos três da 1.3.
- [ ] 6.3 Confirmar que `add-reopened-plan-workout-freeze` foi arquivada antes desta (delta de `N7i'`/`N7i''`).

## Validação pós-deploy

Depende de autorização específica do fundador.

- [ ] V1 (`P1`, `P2`, `P4`) — ambiente `develop`, backend e front, dados sintéticos: PATCH e exclusão do treino
      da prova respondem 422; revisão e perfil não oferecem as ações.
- [ ] V2 (`P7`, se Q1 = a) — ambiente `develop`, front: abrir e salvar a Prova pelo card atualiza o treino.
- [ ] V3 (`P8`, se Q2 = a) — ambiente `develop`, backend, com canal conectado: mudar a distância da Prova
      atualiza o mesmo item no canal, sem duplicar.
- [ ] V4 (métrica) — produção, 30 dias: 0 divergência entre Prova e treino vinculado pendente.
