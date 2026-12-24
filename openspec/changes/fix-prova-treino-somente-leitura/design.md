# Design: fix-prova-treino-somente-leitura

Linhas em `develop`: backend `a58f08a`, front `21a39dc` (2026-12-24). D1 a D4 independem das perguntas
abertas; D5 depende da Q2 e D6 da Q1.

## D1 — Recusa na API de treinos

`editarTreino` recusa `treino.isVinculadoAProva()` com `DomainRuleViolationException` (422) logo depois de
carregar o treino e **antes** da validação de data, da captura do aprovado
(`TreinoPlanejadoServiceImpl.java:154-157`) e do `checkBeforePatch`:

> "O treino da prova é gerado pelo cadastro da prova. Edite a prova para alterar data, distância ou
> tempo objetivo."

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

Lacuna: ele não toca `etapas`. Um treino da prova editado antes desta change pode ter etapas próprias, e o
conversor as prefere à distância do treino (`IntervalsIcuWorkoutConverter.java:92-98`): o relógio receberia
a versão velha. `atualizarTreinoVinculado` passa a esvaziar a coleção (a relação tem `orphanRemoval`), igual
ao treino recém-criado.

Limite aceito: TSS, percepção de esforço e observação de uma edição antiga não vêm da Prova e ficam.

## D5 — Reenvio ao relógio (só se Q2 = nesta change)

Onde: `atualizarTreinoVinculado`, depois de reescrever os campos.

**Condições, todas necessárias:** plano `APROVADO`; treino `PENDENTE`; data futura no fuso do atleta, ou
hoje sem relógio; conexão de canal ativa; e mudança real em algum campo copiado da Prova ou nas etapas
removidas. Plano em revisão não envia: a aprovação já envia o plano.

**Como:** extrair de `PostApprovalEditCoordinator.applyAfterPatch` (`:123-146`) o trecho final (resolver
canal, `reiniciarSincronizacao`, publicar o evento) para um método reutilizado pelos dois caminhos. A classe
é de pacote (`services.impl`) e `ProvaNoPlanoService` está em `services.plano`: expor o reenvio num
componente público próprio, sem abrir o coordinator.

**Não reaproveitar do PATCH:**
- `editedAfterApprovalAt` e o registro de edição: diriam que o treinador editou o treino, e quem muda a
  Prova pode ser o atleta.
- A recusa por resultado não exportável: a Prova não pode deixar de salvar por causa do canal. Nesse caso,
  registrar em log e não enviar.

**Envio em andamento (`SINCRONIZANDO` na janela):** o PATCH responde 409; a Prova não deve falhar por isso.
Grava só o conteúdo, sem reiniciar nem publicar. A marcação do envio em curso vê a versão nova do treino e
o devolve a `AGUARDANDO_RETRY` (`IntervalsIcuPushProcessor.java:277-289`), que o scheduler reenvia.

**Evento:** reutilizar `WorkoutEditedAfterApprovalEvent`; ajustar o JavaDoc, que cita só a edição do
treinador. O listener reenvia apenas aquele treino.

**Limite declarado:** alterar só o tempo objetivo reenvia um conteúdo igual ao que já está no relógio, porque
o treino sem etapas não leva ritmo (`IntervalsIcuWorkoutConverter.java:181-196`).

## D6 — Caminho para a Prova (só se Q1 = abrir a edição)

Componente fino do shell do treinador, com `atletaId`, `provaId` e `onSaved`: busca a Prova por
`ProvaService.buscarProvaPorId`, abre o `ProvaFormDialog` existente e salva com `atualizarProva`. Usa o
formulário, e não o `ProvasDialog`, porque este é a lista e exigiria achar a prova de novo.

- Ação "Editar prova" ao lado do cadeado na revisão, na semana vigente e no `PlanosDialog`, só com treino
  `PENDENTE` ou `PERDIDO` (os que `atualizarTreinoVinculado` atualiza).
- Ao salvar, cada tela recarrega: `reviewFetchPendentes`, `onTreinoEditado` (o `fetchProfile`) e `recarregar`.
- Trocar a data pode reabrir o plano e remover os treinos pendentes do novo dia: avisar antes de salvar (R9). O
  recarregamento mostra o resultado.
- Falha ao buscar ou salvar: mensagem na própria tela, sem fechar o formulário com dados digitados.

## D7 — Relação com as changes do plano reaberto

`add-reopened-plan-workout-freeze` e `add-reopened-plan-derived-views` já estão em `develop`. Para o treino
vinculado, a API deixa de produzir captura, marcador e conversão de tipo; o fluxo da Prova é o único
escritor. Nenhum código delas é removido. O delta de spec substitui `N7i'` e a parte de `N7i''` sobre a
conversão do treino vinculado.
