# Design: fix-prova-treino-somente-leitura

Linhas medidas em `develop`: backend `a58f08a`, front `21a39dc` (2026-12-24).

## D1 — Recusa na API de treinos

Critério: `treino.isVinculadoAProva()` (`tipoTreino == PROVA && prova != null`).

- `editarTreino`: logo depois de carregar o treino, **antes** de `validarDataDentroDoPlano`
  (`TreinoPlanejadoServiceImpl.java:149-153`), `DomainRuleViolationException` (422).
- `excluirTreino`: carregar o treino antes da checagem de plano reaberto e recusar o vinculado entre
  as duas checagens (`:209-217`). Plano `APROVADO` mantém a mensagem atual.

Mensagem: "O treino da prova é gerado pelo cadastro da prova. Para mudar ou remover, edite ou cancele
a prova." Observação e etapas também ficam bloqueadas, de propósito: o relógio recebe o que está no
treino, e o treino é espelho.

## D2 — Contrato de editabilidade

`EditRejection.PROVA_VINCULADA`, mensagem curta "Treino da prova: edite a prova.".

`ApprovedWorkoutEditPolicy.avaliar` (`:40-49`): ordem `NOT_PENDING` → `PROVA_VINCULADA` → data.
Treino já realizado não manda editar a prova.

`CoachAthleteProfileServiceImpl.recusaDeEdicao` (`:365-374`): hoje devolve vazio fora de `APROVADO`.
Passa a devolver `PROVA_VINCULADA` para treino vinculado também fora de `APROVADO` (os demais
continuam editáveis). É o único sinal do perfil: `TreinoPlanejadoResumoDto` não tem `provaId` e não
ganha campo.

`ApprovedWorkoutEditContext.enrich` (lista de planos) não muda: em `APROVADO` passa pela policy; fora
dele "não se aplica".

Atualizar `allowableValues` em `TreinoPlanejadoOutputDto.java:138` e o `@Schema` de
`AtletaPerfilCoachOutputDto` (`editRejection`).

## D3 — Reenvio ao relógio

`atualizarTreinoVinculado` (`ProvaNoPlanoService.java:274-312`) é o único caminho sem envio: troca de
data remove, insere e reabre a revisão, e a reaprovação empurra todos os treinos
(`IntervalsIcuPushListener.java:97-121`).

Nesse método, para plano `APROVADO`:

1. tirar o snapshot antes de mutar (`PostApprovalEditRecorder.snapshot`);
2. aplicar os campos como hoje;
3. se o snapshot não mudou, nada a fazer;
4. reenviar só se o treino está `PENDENTE` e `ApprovedWorkoutEditPolicy.avaliarData` aceita a data
   (não é passado, nem hoje com relógio). **Não usar `avaliar` nem `checkBeforePatch`:** eles
   recusariam o próprio treino por `PROVA_VINCULADA`;
5. se há envio em andamento, `DomainConflictException` (409), como no PATCH
   (`PostApprovalEditCoordinator.java:81-86`); a transação da Prova inteira volta;
6. chamar `PostApprovalEditCoordinator.applyAfterPatch(plano, treino, snapshot, null)`: marca
   `editedAfterApprovalAt`, grava o registro, e com canal ativo reinicia a sincronização e publica o
   `WorkoutEditedAfterApprovalEvent`.

O coordinator é package-private em `services.impl` e o `ProvaNoPlanoService` está em
`services.plano`: tornar públicos a classe e os métodos usados, e injetá-lo. Quatro testes constroem
o `ProvaNoPlanoService` à mão (`ProvaNoPlanoService{,Garantir,Remover,AtualizarVinculado}Test`) e
precisam do argumento novo.

Treino `PERDIDO` continua sendo atualizado como hoje, sem reenvio. Vale para alteração feita por
treinador ou atleta.

## D4 — Front

**Revisão do plano (`PlanoDetalhePanel.tsx:614-627`, tela principal).** O DTO de revisão já tem
`provaId` (`types/PlanoReview.ts:65`). Para `tipoTreino === 'PROVA' && provaId`: não passar
`onEditar` nem `onExcluir` (o corpo do card também deixa de abrir o editor) e mostrar a ação "Editar
prova".

**Semana vigente do perfil (`CurrentWeekPlan.tsx`).** Sinal: `editRejection === 'PROVA_VINCULADA'`.
`podeEditar` em revisão deixa de ser `() => true` e passa a respeitar `editable !== false`
(`:295-297`). No card com essa recusa, "Editar prova" no lugar do lápis ou do cadeado. O card não tem
exclusão nem ação separada de data (a data fica no `TreinoEditDialog`), então não há o que esconder
além do lápis.

**Destino.** `ProvasDialog` (`components/features/provas/ProvasDialog.tsx`, props `open`, `onClose`,
`atletaId`, `atletaNome`), montado em `CoachAthleteProfilePage` e em `CoachPlanReviewPage`. Ao fechar:
o perfil recarrega perfil e provas (`fetchProfile`, `fetchRaces`); a revisão recarrega os planos
pendentes. Sem `onGerarProjecao`. `ProvaController` já aceita TECNICO em POST, PUT e DELETE
(`:42,112,153`).

**Diálogo de planos (`components/features/planos/TreinoCard.tsx:101-110`).** Só rótulo: entrada
`PROVA_VINCULADA` em `ROTULO_RECUSA` (`watchChannel.ts:30-33`), "Treino da prova — edite a prova no
perfil do atleta".

**Erro.** `CoachPlanReviewPage.tsx:185` troca a mensagem fixa de exclusão pela do backend. Não é mais
alcançável pelo treino da prova na tela atualizada, mas é por aba antiga.

## D5 — `add-reopened-plan-derived-views`

Já está em `develop` (`VALIDATION_PENDING`); a captura fica em
`TreinoPlanejadoServiceImpl.java:154-157`, depois da guarda do D1. Três testes de
`TreinoPlanejadoServiceTest` editam treino vinculado e passam a afirmar a recusa: `treinoDeProvaRecaptura`
(`:1815`), `vinculadoAProvaNaoLiga` (`:1878`) e `vinculadoConvertidoEmOutroTipoLiga` (`:1900`). O
caminho de captura para treino comum segue coberto pelos demais testes. Nada de volume aqui.
