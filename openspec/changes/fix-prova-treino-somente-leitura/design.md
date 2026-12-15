# Design: fix-prova-treino-somente-leitura

Linhas medidas em `develop` do backend em `e98328ea` e do front em `8a5d89f` (2026-12-15).

## D1 — O treino PROVA é somente leitura na API de treinos

`TreinoPlanejadoServiceImpl.editarTreino`, depois de carregar o treino e antes de qualquer
escrita, recusa `treino.isVinculadoAProva()` com `DomainRuleViolationException` (422):

> "O treino da prova é gerado pelo cadastro da prova. Edite a prova para alterar data, distância
> ou ritmo."

Vale em `AGUARDANDO_REVISAO`, `APROVADO` e plano reaberto. A recusa não passa pela policy de plano
aprovado porque o problema não é status nem data: é a origem do conteúdo. `excluirTreino` recebe a
mesma guarda, antes da checagem de plano reaberto, para que a remoção só aconteça pelos fluxos da
Prova (`removerProva`, `cancelarProva`, `deletarProva`, troca de data em `atualizarProva`).

`isVinculadoAProva()` (`TreinoPlanejado.java:109-111`) já exige `tipoTreino == PROVA` e `prova !=
null`; treino `PROVA` órfão (sem registro) segue a regra comum.

## D2 — Contrato de editabilidade

`ApprovedWorkoutEditPolicy.EditRejection` ganha `PROVA_VINCULADA`, com a mensagem curta do
cadeado. `avaliar` retorna essa recusa antes de status e data. `ApprovedWorkoutEditContext.enrich`
passa a expor `editable=false`/`editRejection=PROVA_VINCULADA` no plano aprovado. `AGUARDANDO_REVISAO`
não usa `editable`, então o front precisa da regra própria do D3.

## D3 — Card e ações no front

`CurrentWeekPlan`:
- `podeEditar` passa a excluir treino com `provaId` também em `AGUARDANDO_REVISAO` (hoje `() =>
  true`, `:295-297`);
- a ação de mover data e a de excluir seguem a mesma condição (a exclusão já é ação do card de
  treino; bloquear no front além do 422).

`TreinoCard`: o lápis (`:151`) exige `!treino.provaId`; para `PROVA` mostra um texto curto de
orientação com link para a tela de Provas do atleta, sem prometer edição ali.

## D4 — A Prova é a única fonte

Sem campo novo e sem sincronização nova em regra: o caminho já existe.

- `atualizarProva` com data diferente → `removerProvaDeSemanaExistente` na data antiga +
  `aplicarProvaEmSemanaExistente` na nova (`ProvaServiceImpl:258-262`);
- `atualizarProva` sem mudar data → `atualizarTreinoVinculado` (`:264`), que reescreve descrição
  (nome), zona, ritmo, duração e distância (`ProvaNoPlanoService:301-310`);
- `removerProva`/`cancelarProva`/`deletarProva` → `removerProvaDeSemanaExistente`.

Os testes do D4 são de caracterização do espelho depois de cada alteração, não de regra nova; se
algum campo ficar defasado, a correção entra aqui.

## D5 — O que não muda

- Volume planejado e volume alvo no fluxo da prova: a task 0.5 de
  `add-reopened-plan-derived-views` é o lugar da regra (alvo acompanha o planejado pelo mesmo
  delta). Esta change não toca `aplicarDeltaVolume` nem os recalculos de volume.
- Treino `PROVA` sem vínculo a prova e treinos comuns seguem a policy atual.
- Tela de Provas: nenhuma alteração de UX obrigatória; o link do card usa a rota existente.
