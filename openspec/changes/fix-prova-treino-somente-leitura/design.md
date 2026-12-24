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
Passa a tratar o treino vinculado também fora de `APROVADO`: `PENDENTE` (ou sem status) devolve
`PROVA_VINCULADA`, os demais status `NOT_PENDING`. Os treinos sem vínculo continuam editáveis. É o único sinal do perfil: `TreinoPlanejadoResumoDto` não tem `provaId` e não
ganha campo.

`ApprovedWorkoutEditContext.enrich` (lista de planos) não muda: em `APROVADO` passa pela policy; fora
dele "não se aplica".

Atualizar `allowableValues` em `TreinoPlanejadoOutputDto.java:138` e o `@Schema` de
`AtletaPerfilCoachOutputDto` (`editRejection`).

## D3 — Reenvio ao relógio

`atualizarTreinoVinculado` (`ProvaNoPlanoService.java:274-312`) é o único caminho sem envio: troca de
data remove, insere e reabre a revisão, e a reaprovação empurra todos os treinos
(`IntervalsIcuPushListener.java:97-121`).

Nesse método, além dos campos de hoje, restaurar o espelho: `dataTreino` e `diaSemana` da Prova,
etapas e observação vazias (`etapas` tem `orphanRemoval`: usar `clear()` na coleção). Um treino editado à mão antes desta change
se corrige ao salvar a Prova; as etapas antigas não podem seguir para o relógio, porque o conversor as
prefere à distância e à duração (`IntervalsIcuWorkoutConverter.java:96-98`).

Restaurar data, etapas e observação, e reenviar, só quando o treino `isVinculadoAProva()`. Um treino
vinculado que o coach converteu em outro tipo mantém o comportamento de hoje, sem perder etapas.

Para plano `APROVADO`:

1. antes de mutar, converter o treino (`IntervalsIcuWorkoutConverter.converter`) e tirar o snapshot
   (`PostApprovalEditRecorder.snapshot`);
2. aplicar os campos;
3. converter de novo; se o resultado é igual (`StructuredWorkout` é record) ou vazio (prova legada
   sem distância nem duração), nada mais a fazer. O tempo objetivo muda duração e ritmo, que não vão
   no payload de um treino com distância;
4. reenviar só se o treino está `PENDENTE` e `ApprovedWorkoutEditPolicy.avaliarData` aceita a data
   (não é passado, nem hoje com relógio). **Não usar `avaliar` nem `checkBeforePatch`:** eles
   recusariam o próprio treino por `PROVA_VINCULADA`;
5. chamar `PostApprovalEditCoordinator.applyAfterPatch(plano, treino, snapshot, null)`: marca
   `editedAfterApprovalAt`, grava o registro, e com canal ativo reinicia a sincronização e publica o
   `WorkoutEditedAfterApprovalEvent`.

**Envio em andamento não recusa a Prova nem dispara outro envio.** Em `applyAfterPatch`, depois de
marcar e registrar, se o treino está `SINCRONIZANDO` e `envioEmAndamento`, não reiniciar a
sincronização nem publicar o evento: tirar o status de `SINCRONIZANDO` liberaria um segundo claim
(`IntervalsIcuPushProcessor.java:214-221`), que no Garmin sem `externalId` duplica o workout. O envio
em curso vê a versão nova e reagenda (`:277-288`). O PATCH não chega a esse ramo, porque já recusa
com 409 antes. A janela do passo 4 governa só o reenvio novo: um envio já pendente sai pelo retry com
o conteúdo atual, que é o da Prova.

O coordinator é package-private em `services.impl` e o `ProvaNoPlanoService` está em
`services.plano`: tornar públicos a classe e os métodos usados, e injetá-lo; o snapshot do recorder, também
package-private, é exposto pelo coordinator. O argumento novo atinge
quem constrói o service à mão, em teste e em produção (`EvalDeterministicGrader.java:60`).

Treino `PERDIDO` continua sendo atualizado como hoje, sem reenvio. Vale para alteração feita por
treinador ou atleta.

## D3b — Ciência do treinador

`MotivoRevisaoProva.TEMPO_ALTERADO("tempo objetivo alterado")`. `EstadoRelevante`
(`ProvaServiceImpl.java:505-524`) ganha `tempoObjetivo`; em `registrarMudancaDoAtleta` a ordem é
prova-alvo, data ou distância, tempo objetivo. Mudança só de tempo não troca o motivo nem o
`alvoAnteriorNome` de prova já pendente: `TEMPO_ALTERADO` só entra se `revisadaPeloCoach` era `true`. Coluna `motivo_revisao VARCHAR(20)` sem restrição de
valores (`V87`): sem migration. A regra canônica de `prova-atencao-coach` muda (delta `MODIFIED`), e o
comentário de `ProvaServiceImpl.java:487-490` é atualizado. No front, o tipo (`types/Prova.ts:7`) e o rótulo
(`coachRaceAdapters.ts:31`).

## D4 — Front

**Revisão do plano (`PlanoDetalhePanel.tsx:614-627`, tela principal).** O DTO de revisão já tem
`provaId` (`types/PlanoReview.ts:65`). Para `tipoTreino === 'PROVA' && provaId`: não passar
`onEditar` nem `onExcluir` (o corpo do card também deixa de abrir o editor) e, com o plano em
`AGUARDANDO_REVISAO`, mostrar a ação "Editar prova".

**Semana vigente do perfil (`CurrentWeekPlan.tsx`).** Sinal: `editRejection === 'PROVA_VINCULADA'`.
`podeEditar` em revisão deixa de ser `() => true` e passa a respeitar `editable !== false`
(`:295-297`). No card com essa recusa, só em plano em revisão ou aprovado, "Editar prova" no lugar do lápis ou do cadeado. O card não tem
exclusão nem ação separada de data (a data fica no `TreinoEditDialog`), então não há o que esconder
além do lápis.

**Destino.** `ProvasDialog` (`components/features/provas/ProvasDialog.tsx`, props `open`, `onClose`,
`atletaId`, `atletaNome`), montado em `CoachAthleteProfilePage` e em `CoachPlanReviewPage`. No perfil,
abre também por um botão "Gerenciar provas" no card "Provas": o perfil mostra só o plano mais recente
(`PlanoSemanalRepository.java:306-314`), e com a semana seguinte já gerada o card da prova desta
semana não aparece. Ao fechar:
o perfil recarrega perfil e provas (`fetchProfile`, `fetchRaces`); a revisão recarrega os planos
pendentes. Sem `onGerarProjecao`. `ProvaController` já aceita TECNICO em POST, PUT e DELETE
(`:42,112,153`).

**Troca de distância no formulário.** `ProvaFormDialog` reenvia o `distanciaKm` gravado ao trocar a
"Distância" (`:59,91-96`), e o backend só preenche a nominal quando o campo vem vazio
(`ProvaEnricher.java:31-33`): a prova ficaria `KM_21` com 42,195 km, e o treino, que não se edita
mais, também. Trocar "Distância" para opção diferente de `CUSTOMIZADA` passa a limpar `distanciaKm`.
É correção no diálogo existente, sem campo novo.

**Diálogo de planos (`components/features/planos/TreinoCard.tsx:101-110`).** Só rótulo: entrada
`PROVA_VINCULADA` em `ROTULO_RECUSA` (`watchChannel.ts:30-33`), "Treino da prova — edite a prova no
perfil do atleta". O `ProvasDialog` confirma "excluir", mas para TECNICO o `DELETE` cancela
(`ProvaServiceImpl.java:338-343`); ajustar o texto da confirmação.

**Erro.** `CoachPlanReviewPage.tsx:185` troca a mensagem fixa de exclusão pela do backend. Não é mais
alcançável pelo treino da prova na tela atualizada, mas é por aba antiga.

## D5 — `add-reopened-plan-derived-views`

Já está em `develop` (`VALIDATION_PENDING`); a captura fica em
`TreinoPlanejadoServiceImpl.java:154-157`, depois da guarda do D1. Três testes de
`TreinoPlanejadoServiceTest` editam treino vinculado e passam a afirmar a recusa: `treinoDeProvaRecaptura`
(`:1815`), `vinculadoAProvaNaoLiga` (`:1878`) e `vinculadoConvertidoEmOutroTipoLiga` (`:1900`). O
caminho de captura para treino comum segue coberto pelos demais testes. Nada de volume aqui.

Um quarto teste muda por `D3b`: `ProvaServiceImplTest.java:949-958` afirma que alterar só nome e tempo
objetivo mantém a prova revisada. Passa a afirmar pendência para o tempo objetivo; só o nome segue
revisada.
