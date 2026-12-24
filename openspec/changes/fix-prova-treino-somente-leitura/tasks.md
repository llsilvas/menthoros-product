# Tasks: fix-prova-treino-somente-leitura

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. TDD (teste primeiro). Um worktree por
repositório; backend entra em `develop` antes do front.

- **Backend:** `./mvnw clean test` (inner loop) · `./mvnw clean verify` (gate)
- **Frontend:** `npm run lint && npm run build && npm run test:run`

Branch: `fix/fix-prova-treino-somente-leitura` nos dois repositórios. Fixtures sintéticas.
Q1, Q2 e Q4 decididas em 2026-12-24 (ver `proposal.md`).

---

## 0. DoR

- [x] 0.1 Reconferir em `develop` os fatos de código do handoff e desta change (2026-12-24; backend
      `a58f08a`, front `21a39dc`; linhas no `proposal.md` e no `design.md`).
- [x] 0.2 Listar os testes que editam ou excluem treino vinculado: só
      `TreinoPlanejadoServiceTest:1815`, `:1878` e `:1900`; viram recusa (E1).
- [ ] 0.3 Pre-mortem cross-model (Codex) sobre o `design.md`; achados em "Riscos e mitigações".
- [x] 0.4 Q1 decidida: abrir a edição da Prova pelo card, com o `ProvasDialog` (fundador, 2026-12-24).
- [x] 0.5 Q2 decidida: reenvio nesta change, tamanho M (fundador, 2026-12-24).
- [x] 0.6 Q4 decidida: aceitar a perda de etapas e observação no treino da prova; critério `P9` (fundador, 2026-12-24).
- [ ] 0.7 DoR no `/menthoros-workflow:implement init` e autorização de implementação do fundador.

## 1. Backend — recusa e contrato

- [ ] 1.1 RED: PATCH de distância, de data e de tipo em `PROVA` vinculado, com plano em revisão, reaberto e
      aprovado, responde 422; treino, volumes e captura inalterados, sem `save` (`P1`). Idem para PATCH só com etapas e só com observação (`P9`).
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
- [ ] 2.2 Teste: treino realizado não muda (`N3`).
- [ ] 2.3 Validação: `./mvnw clean test` verde.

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

## 4. Front — caminho para a Prova

- [ ] 4.1 RED/GREEN: `ProvasDialog` aceita o `provaId` opcional e abre o formulário daquela prova; sem a prop, segue
      na lista; prova não encontrada, fica na lista (`P7`, `D6`).
- [ ] 4.2 RED/GREEN: `PlanoDetalhePanel` com "Editar prova" e recarregamento da fila ao fechar; ação ausente em
      treino realizado e em treino comum (`P7`, `N3`).
- [ ] 4.3 RED/GREEN: `CurrentWeekPlan` com a mesma ação e `onTreinoEditado` ao fechar (`P7`, `N3`).
- [ ] 4.4 E2E: na revisão, abrir a Prova pelo card, mudar a distância e ver o treino atualizado (`P7`).
- [ ] 4.5 Validação: `npm run lint && npm run build && npm run test:run` verdes.

## 5. Backend — reenvio ao relógio

- [ ] 5.1 RED: plano aprovado com canal, mudar nome, distância ou tempo objetivo marca `editedAfterApprovalAt`, grava
      o registro sem motivo, reinicia a sincronização e publica um evento só do treino vinculado (`P8`, E2).
- [ ] 5.2 RED: campo que não afeta o treino não registra nem publica (`N1`); sem canal, registra e não publica (`N2`);
      plano em revisão, treino não pendente, dia passado e hoje com relógio não registram nem publicam (`N3`, E5).
- [ ] 5.3 RED: com envio em andamento, a Prova salva, nada é publicado e o estado segue `SINCRONIZANDO`; a marcação
      seguinte leva a `AGUARDANDO_RETRY` (`N4`).
- [ ] 5.4 RED: alteração feita pelo atleta segue o mesmo caminho e o registro guarda o autor (E4).
- [ ] 5.5 GREEN: operação pública para a prova sobre o `PostApprovalEditCoordinator`, chamada por
      `atualizarTreinoVinculado`; JavaDoc do evento ajustado (`D5`).
- [ ] 5.6 Teste: PATCH comum em plano aprovado mantém selo, registro, recusas e reenvio (`P6`).
- [ ] 5.7 Validação: `./mvnw clean test` verde.

## 6. Verificação

- [ ] 6.1 `./mvnw clean verify` e `npm run lint && npm run build && npm run test:run` verdes.
- [ ] 6.2 Revisar o diff: nenhuma regra de volume alterada; nenhum teste afrouxado além dos três da 1.3.
- [ ] 6.3 Confirmar que `add-reopened-plan-workout-freeze` foi arquivada antes desta (delta de `N7i'`/`N7i''`).

## Validação pós-deploy

Depende de autorização específica do fundador.

- [ ] V0 (R4) — produção, banco, antes de promover a `main`: contar treinos `PROVA` vinculados com etapas ou
      observação. Esperado 0; se houver etapas, voltar à E6.
- [ ] V1 (`P1`, `P2`, `P4`) — ambiente `develop`, backend e front, dados sintéticos: PATCH e exclusão do treino
      da prova respondem 422; revisão e perfil não oferecem as ações.
- [ ] V2 (`P7`) — ambiente `develop`, front: abrir e salvar a Prova pelo card atualiza o treino.
- [ ] V3 (`P8`) — ambiente `develop`, backend, com canal conectado: mudar a distância da Prova
      atualiza o mesmo item no canal, sem duplicar.
- [ ] V4 (métrica) — produção, 30 dias: 0 divergência entre Prova e treino vinculado pendente.
