# Design: add-reopened-plan-workout-freeze

Referências de linha são de `develop` do backend em `d4ae47d`. Pressupõe
`fix-athlete-visibility-predicate` mergeada.

## D1 — Marcador booleano no treino, não timestamp nem tabela

`tb_treino_planejado.revisao_pendente boolean not null default false`, mapeado em `TreinoPlanejado`.

Alternativas descartadas:

- **Reusar `edited_after_approval_at`** (sem migration) e comparar com `reaberto_em`: o primeiro é
  `Instant`, o segundo é `LocalDateTime.now()` da JVM. Comparar os dois em JPQL depende de fuso
  implícito. Além disso o campo alimenta o selo de "editado depois da aprovação" e o sinal de
  aprendizado; reusá-lo mistura dois significados.
- **Timestamp novo comparado a `reaberto_em`** (dispensaria a limpeza): mesmo problema de relógio, e
  `reaberto_em` é zerado na aprovação.
- **Registrar na tabela append-only** `tb_planned_workout_post_approval_edit` e derivar por `exists`:
  transforma uma tabela "só escrita, ninguém navega" em parte do gate de leitura do atleta, com
  subconsulta em toda leitura. Só compensa se a questão aberta 1 do proposal for respondida com
  "mostrar o conteúdo anterior".
- **Entidade de versão da semana:** opção `C`, fora do escopo por decisão.

## D2 — Onde o marcador liga

Regra: **escrita do treinador em treino de plano reaberto liga o marcador.** Plano reaberto =
`AGUARDANDO_REVISAO` com `motivoReabertura != null`.

Ponto conhecido: `TreinoPlanejadoServiceImpl`, ramo `else` de `:164-166` (hoje só
`setEditadoPeloCoach(true)`) — acrescenta `setRevisaoPendente(true)` quando o plano está reaberto.
A criação de treino e a movimentação de data seguem a mesma regra.

A lista completa de pontos de escrita **não está medida** — é a task 0.2. A condição "plano reaberto"
para ligar o marcador não é o predicado de visibilidade ao atleta (que continua único); é uma leitura
de estado do plano no caminho de escrita do treinador, em um método privado só.

O marcador **não** liga:

- em plano `APROVADO` (caminho de `PostApprovalEditCoordinator`, inalterado — `N7d`);
- em plano `AGUARDANDO_REVISAO` nunca aprovado (o plano inteiro já é invisível);
- no treino `PROVA` que a própria reabertura insere (D4 de `prova-no-plano-semanal`), salvo se a
  task 0.3 mostrar outra coisa.

## D3 — Onde o marcador desliga

Na aprovação, junto de `limparReabertura` (`PlanoReviewServiceImpl:116`; `:275` é a rejeição): uma atualização em
lote dos treinos do plano (`update TreinoPlanejado set revisaoPendente = false where planoSemanal.id =
:planoId and tenantId = :tenantId`), na mesma transação. Rejeição não precisa limpar: plano
`REJEITADO` é invisível por inteiro.

## D4 — A cláusula entra na consulta única

`TreinoPlanejadoRepository.findVisiveisParaAtletaNoPeriodo` ganha `and tp.revisaoPendente = false`.
Treino do dia, pular hoje e home herdam sem mudança de código — e o pulo sobre treino em revisão cai
no mesmo erro de "sem treino hoje" (`N7a`).

`PlanoSemanalRepository.VISIVEL_AO_ATLETA` não muda: o plano reaberto continua visível. Trocar para a
opção `A` no futuro continua sendo editar só aquela constante.

## D5 — Plano do atleta

`PlanoServiceImpl.buscarPlanoPorAtleta(atletaId, apenasAprovados = true)` passa a:

- omitir do resultado os treinos com `revisaoPendente`;
- preencher dois campos novos no DTO: `emRevisao` (plano reaberto) e `diasEmRevisao` (datas dos
  treinos omitidos).

Com `apenasAprovados = false` (treinador) nada é omitido e os campos vêm `false`/vazio — o treinador
já tem o status de revisão no DTO.

Campos aditivos; o cliente OpenAPI do front é regenerado. O front do atleta mostra o selo no plano
quando `emRevisao` e no dia quando a data está em `diasEmRevisao`. Sem lógica de visibilidade no
cliente: ele renderiza o que a API entrega.

## Pendências de desenho abertas pelo pre-mortem

Este design **não está fechado**. O pre-mortem (proposal, `PM-3` a `PM-5`) mostrou três furos que
`D2`–`D4` não resolvem:

- **`PM-3` — retry de push.** `D4` filtra leitura; o processador de push relê o treino por ID e envia.
  Precisa de gate no processador, comum a evento e retry.
- **`PM-4` — corrida.** `D3` como escrito (`update` em lote na transação da aprovação) não serializa
  contra uma edição em andamento. Precisa de lock do plano no caminho de edição e no de aprovação, ou
  equivalente, e de teste concorrente.
- **`PM-5` — edição de prova.** `D2` precisa cobrir `ProvaNoPlanoService.atualizarTreinoVinculado`, e
  definir o que acontece quando quem edita a prova é o atleta.

## Plano de teste

Local, fixture sintética.

| Nível | Cobre |
|---|---|
| Repositório (`TreinoPlanejadoVisibilidadeAtletaTest`, estendido) | `N6`, `N7`, `N7e` na consulta |
| Service (`TreinoPlanejadoServiceImplTest`) | marcador liga em editar, mover e criar com plano reaberto; não liga em `APROVADO` (`N7d`) nem em plano nunca aprovado |
| Service (`PlanoReviewServiceImplTest`) | aprovação limpa o marcador nos dois caminhos (`N7b`) |
| Integração (banco real) | ciclo completo: aprovar → reabrir → editar treino de hoje → `GET hoje`/`home`/plano e `POST pular` (`N7`, `N7a`) → aprovar → visível (`N7b`) |
| Service (`PlanoServiceImplTest`) | `diasEmRevisao` e omissão só para `ATLETA`; `TECNICO` vê tudo |
| Front | teste do componente do plano do atleta com `emRevisao` e `diasEmRevisao` |

## Rollback

Reverter os merges de backend e front. A coluna `revisao_pendente` pode ficar: tem default, não é lida
pelo código anterior e não bloqueia escrita. Nenhuma migration de reversão é necessária. Depois do
rollback, treinos marcados voltam a ser visíveis — o comportamento de antes da change.
