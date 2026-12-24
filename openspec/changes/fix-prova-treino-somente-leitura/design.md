# Design: fix-prova-treino-somente-leitura

Linhas em `develop`: backend `a58f08a`, front `21a39dc` (2026-12-24). Q1, Q2 e Q4 decididas em 2026-12-24.

## D1 — Recusa na API de treinos

`editarTreino` recusa `treino.isVinculadoAProva()` com `DomainRuleViolationException` (422) logo depois de
carregar o treino e **antes** da validação de data, da captura do aprovado
(`TreinoPlanejadoServiceImpl.java:154-157`) e do `checkBeforePatch`:

> "O treino da prova é gerado pelo cadastro da prova. Edite a prova para alterar data, distância ou
> tempo objetivo."

Vale para qualquer campo, inclusive só etapas ou só observação (`P9`, Q4): não há edição parcial.

A guarda fica no service, e não só na policy, porque a policy não roda em `AGUARDANDO_REVISAO`.

`excluirTreino`: a busca do treino sobe para antes das checagens de plano aprovado e reaberto, e a guarda
vem em seguida. Motivo: a mensagem atual de plano reaberto manda "editar o treino" ou "trocar por descanso"
(`:46-48`), o que para a prova também será recusado. A exclusão tem mensagem própria:

> "O treino da prova é gerado pelo cadastro da prova. Para retirá-lo do plano, cancele a prova."

Efeito colateral aceito: treino inexistente em plano
aprovado ou reaberto passa a responder 404 em vez de 422.

A remoção do treino continua só pelos fluxos da Prova (cancelar, excluir, trocar data). `PROVA` sem vínculo
segue a regra comum.

A cláusula `isVinculadoAProva()` de `marcarRevisaoSePlanoReaberto` (`:247`) fica inalcançável por
`editarTreino`. Mantida como defesa; não remover nesta change.

## D2 — Contrato de editabilidade

- `EditRejection.PROVA_VINCULADA`; `avaliar` a devolve antes de status e data. Com isso,
  `ApprovedWorkoutEditContext.enrich` (listagem) e o perfil em plano aprovado já respondem certo.
- **Perfil em revisão:** `CoachAthleteProfileServiceImpl.recusaDeEdicao` devolve hoje "tudo editável" fora
  de `APROVADO`. Passa a devolver `PROVA_VINCULADA` para o treino vinculado. Uma autoridade só para a
  semana vigente.
- **`provaId` no perfil:** campo novo em `TreinoPlanejadoResumoDto`, preenchido só quando
  `isVinculadoAProva()`. Ler o id do proxy não gera consulta.
- Atualizar os `@Schema` de `editable` e `editRejection`, que dizem "em revisão, sempre" e listam três motivos.
- A listagem da revisão (`/coach/planos/pendentes`) não traz `editable`; o front usa a regra do D3.

## D3 — Front

Regra única num helper: `isTreinoDaProva(t)` = tipo `PROVA` **e** `provaId`. Espelha `isVinculadoAProva()`.

| Tela | Hoje | Passa a |
|---|---|---|
| `PlanoDetalhePanel` (revisão) | `onEditar`/`onExcluir` em todo treino em revisão (`:614-627`); corpo clicável | Sem os dois callbacks para o treino da prova, o que também tira o clique do corpo; cadeado com rótulo |
| `CurrentWeekPlan` (perfil) | Em revisão, `podeEditar = () => true` (`:295-297`) e cadeado só fora da revisão (`travado`, `:178`) | `editable !== false` em revisão; cadeado quando `editRejection = PROVA_VINCULADA`, também em revisão |
| `TreinoCard` (`PlanosDialog`) | Lápis só com `editable === true`; cadeado pelo `editRejection` | Só ganha o rótulo novo |

Rótulo em `ROTULO_RECUSA` (`watchChannel.ts`): `PROVA_VINCULADA: 'Treino da prova — edite pela prova'`.
Mover data não tem ação própria: é campo do `TreinoEditDialog`, que deixa de abrir.

## D4 — A Prova é a única fonte

O caminho já existe: data diferente remove e reinsere, reabrindo a revisão; sem troca de data,
`atualizarTreinoVinculado` reescreve descrição, zona, ritmo, duração e distância.

Ele não toca `etapas` nem `observacao`. Decisão (Q4, E6): não limpar. Um treino da prova recém-criado não tem
nenhum dos dois, a guarda impede que ganhe, e a produção não tem caso.

## D5 — Reenvio ao relógio (Q2)

Onde: `atualizarTreinoVinculado` (`ProvaNoPlanoService.java:274-312`), só com plano `APROVADO`. Em revisão não
envia: a aprovação já envia o plano.

**Caminho:** o mesmo do PATCH.
1. Snapshot do treino antes de reescrever os campos.
2. Reescrever os campos, como hoje.
3. Se `inalterado`, parar: sem registro e sem envio (`N1`).
4. `applyAfterPatch` com motivo nulo (E2): marca `editedAfterApprovalAt`, grava o registro, confere o canal, reinicia
   a sincronização e publica `WorkoutEditedAfterApprovalEvent`, consumido após o commit.

A comparação de snapshot não está dentro de `applyAfterPatch`: hoje quem chama `checkBeforePatch` e `inalterado` é o
`TreinoPlanejadoServiceImpl` (`:158-175`). O fluxo da prova precisa das três peças.

**Entrada pública:** `PostApprovalEditCoordinator` é de pacote em `services.impl`, e o fluxo da prova está em
`services.plano`. Expor uma operação própria para a prova, sem tornar públicos os métodos do PATCH. As dependências
do coordinator não chegam a `ProvaNoPlanoService`; não há ciclo.

**Diferenças em relação ao PATCH.** Salvar a Prova nunca falha por causa do relógio, então `checkBeforePatch` (422 e
409) não é chamado:

| Situação | PATCH | Alteração da Prova |
|---|---|---|
| Hoje com relógio, dia passado ou treino `PERDIDO` | 422 | Atualiza o treino; não registra nem envia (E5) |
| Envio em andamento (`SINCRONIZANDO` na janela) | 409 | Atualiza, marca e registra; não reinicia nem publica. A marcação do envio em curso vê a versão nova e agenda o retry (`IntervalsIcuPushProcessor.java:277-289`) |
| Resultado não exportável | 422 | Atualiza, marca e registra; log e sem envio |

O JavaDoc do evento, que cita só a edição do treinador, precisa ser ajustado.

## D6 — Caminho para a Prova (Q1)

Ação "Editar prova" junto do cadeado, em `PlanoDetalhePanel` e `CurrentWeekPlan`, só com treino `PENDENTE` ou
`PERDIDO` (os que a Prova atualiza) e com `atletaId` disponível. Cada um guarda o estado de abertura e renderiza o
`ProvasDialog`.

- **Abrir já na prova certa:** `ProvasDialog` abre hoje na lista. Prop opcional nova com o `provaId`: carregada a
  lista, abre o formulário daquela prova. Sem a prop, nada muda em `/inicio` e `/atletas`. Prova não encontrada:
  fica na lista.
- **Recarregar ao fechar:** o diálogo não avisa mudança, então o fechamento sempre recarrega. `CurrentWeekPlan` já
  tem `onTreinoEditado`; `PlanoDetalhePanel` ganha um callback que a `CoachPlanReviewPage` liga a
  `reviewFetchPendentes`.
- **`PlanosDialog` fica só com o cadeado:** ele é aberto nas telas que já têm o `ProvasDialog`.

## D7 — Relação com as changes do plano reaberto

`add-reopened-plan-workout-freeze` e `add-reopened-plan-derived-views` já estão em `develop`. Para o treino
vinculado, a API deixa de produzir captura, marcador e conversão de tipo; o fluxo da Prova é o único
escritor. Nenhum código delas é removido. O delta de spec substitui `N7i'` e a parte de `N7i''` sobre a
conversão do treino vinculado.
