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

Pontos de escrita medidos em 2026-12-12 (task 0.2, leitura de `develop` em `d4ae47d`):

| Caminho | Papel | Em plano reaberto hoje | Nesta change |
|---|---|---|---|
| `TreinoPlanejadoServiceImpl.editarTreino` (`PATCH /coach/planos/{p}/treinos/{t}`), inclusive mover data (`moverTreinoParaData`) | TECNICO/ADMIN | permitido; ramo `else` `:164-166` só liga `editadoPeloCoach` | liga o marcador |
| `TreinoPlanejadoServiceImpl.adicionarTreino` (`POST /coach/planos/{p}/treinos`) | TECNICO/ADMIN | permitido (`:278` exige `AGUARDANDO_REVISAO`) | liga o marcador |
| `TreinoPlanejadoServiceImpl.excluirTreino` (`DELETE ...`) | TECNICO/ADMIN | permitido (`:201` só barra `APROVADO`) | **recusado** (`D9`) |
| `ProvaNoPlanoService.aplicarProvaEmSemanaExistente` / `removerProvaDeSemanaExistente` | sistema, a partir da prova | é o que reabre | não liga (`D8`) |
| `ProvaNoPlanoService.atualizarTreinoVinculado` (`PUT` de prova sem mudança de data) | ATLETA/TECNICO/ADMIN | sobrescreve o treino `PROVA` | não liga (`D8`) |
| `PlanGenerationPersister.persist` | sistema (IA) | não alcança: recusa semana com plano ativo (`:140`) | — |
| `PlanoServiceImpl.deletePlanoSemanal` | treinador | exige `status == PLANEJADO`, apaga o plano inteiro | fora do escopo |

Escritas de execução e sincronização (realizado, perdido, pulo, reconciliação, push) não mudam a
prescrição e não ligam o marcador. Não há endpoint em lote, drag-and-drop próprio nem regeneração
sobre plano existente.

A condição "plano reaberto" para ligar o marcador não é o predicado de visibilidade ao atleta (que
continua único); é uma leitura de estado do plano no caminho de escrita do treinador, em um método
privado só de `TreinoPlanejadoServiceImpl`, lida **depois** do lock do plano (`D7`).

O marcador **não** liga:

- em plano `APROVADO` (caminho de `PostApprovalEditCoordinator`, inalterado — `N7d`);
- em plano `AGUARDANDO_REVISAO` nunca aprovado (o plano inteiro já é invisível);
- no treino `PROVA` que a própria reabertura insere (D4 de `prova-no-plano-semanal`). Medido na task
  0.3: a reabertura remove os treinos `PENDENTE` da data da prova e insere o `PROVA`; não ajusta
  vizinhos nem aplica taper. A remoção da prova apaga só o `PROVA` vinculado e não restaura o que foi
  removido. Nenhum vizinho é alterado, então a premissa 4 do proposal vale.

## D3 — Onde o marcador desliga

Na aprovação, junto de `limparReabertura` (`PlanoReviewServiceImpl.aprovarTransicao`, `:116`; `:275` é a
rejeição), na mesma transação: percorrer `plano.getTreinosPlanejados()` e desligar o marcador em cada
treino gerenciado. **Não** usar `update` em lote: ele não incrementa o `@Version` do treino
(`TreinoPlanejado:32`) e deixa o contexto de persistência com valor velho — metade do `PM-4`. Uma
semana tem poucas linhas; o custo é irrelevante. Rejeição não precisa limpar: plano `REJEITADO` é
invisível por inteiro.

## D4 — A cláusula entra na consulta única

Uma segunda constante, `TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA` (`tp.revisaoPendente =
false`), entra nas **três** consultas de treino da superfície do atleta criadas ou alteradas por
`fix-athlete-visibility-predicate`:

- `findVisiveisParaAtletaNoPeriodo`: treino do dia, pular hoje e home herdam sem mudança de código, e
  o pulo sobre treino em revisão cai no erro de "sem treino hoje" (`N7a`);
- `existsVisivelParaAtleta`: escrita por ID do atleta (`marcar-perdido`, vínculo em `addTreino`)
  responde o mesmo 404 de ID inexistente (`PM-6`);
- `findFirstForManualMatch`: o registro manual não vincula treino em revisão (`PM-6`).

`VisibilidadeAtletaPredicadoUnicoTest` passa a exigir as duas constantes nessas consultas.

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

## D6 — Gate no processador de push (`PM-3`)

Os três gatilhos de push (`IntervalsIcuPushListener.onPlanoAprovado`, `WorkoutEditedPushListener` e
`IntervalsIcuRetrySchedulerImpl`, a cada 15 min) terminam em `IntervalsIcuPushProcessor.claimNaTx`,
que relê o treino por ID (`:165`) antes de converter. O Garmin usa o mesmo caminho. É o ponto único.

- Logo depois do reload e antes do claim: treino com `revisaoPendente` sai com um resultado novo,
  `ProcessamentoResultado.EM_REVISAO`, **sem mutar** o estado de sincronização.
- `EM_REVISAO` **não** entra na lista de saída antecipada de `IntervalsIcuPushListener.processarTreino`
  (`:158`, hoje `NAO_EXPORTAVEL` e `NAO_ENCONTRADO`). Se entrasse, o `externalId` atual sairia do
  conjunto e `removerOrfaos` apagaria do relógio a versão aprovada que o atleta tem.
- `findAllAguardandoRetryIntervalsIcu` ganha `and tp.revisaoPendente = false`. Sem isso o scheduler
  pega o mesmo treino a cada ciclo até a aprovação.
- Na re-aprovação o marcador é limpo (`D3`) antes do commit, e o `PlanoAprovadoEvent` (AFTER_COMMIT)
  reenvia a semana com o conteúdo novo. O retry pendente volta à fila sozinho.

O atleta continua com a versão aprovada anterior no relógio até a re-aprovação. É a semântica da
opção `B`, agora também no retry.

## D7 — Serialização entre edição, aprovação e reabertura (`PM-4`)

Os dois lados têm `@Version` (`TreinoPlanejado:32`, `PlanoSemanal:134`), mas a edição de treino só
salva o plano quando muda distância ou data, então aprovação e edição podem cruzar sem falha de
versão. Sem lock pessimista hoje em `PlanoSemanal`.

Decisão: `PlanoSemanalRepository.findByIdAndTenantIdForUpdate` (`@Lock(PESSIMISTIC_WRITE)`, mesmo
padrão de `ProvaRepository.findByIdAndTenantIdForUpdate`), usado por:

- `editarTreino`, `adicionarTreino` e `excluirTreino`: trocam o `findByIdAndTenantId` do plano pelo
  lock **antes** de ler o estado de revisão;
- a aprovação: o carregamento do plano em `PlanoReviewServiceImpl` (`:376`) passa ao lock;
- a reabertura por prova: `findSemanaAbertaParaProva` ganha variante com lock no fluxo de
  `ProvaNoPlanoService`.

Com o lock, a edição que chega depois da aprovação lê `APROVADO` e segue o caminho de
`PostApprovalEditCoordinator` (publica na hora). A que chega antes liga o marcador e a aprovação, que
espera o lock, o limpa. Não sobra o estado "plano `APROVADO` com treino oculto". O lock dura uma
transação curta, de um plano de um atleta; contenção esperada é nula.

Teste: concorrente com duas threads e banco real (edição × aprovação nas duas ordens), afirmando que
nenhum treino termina com `revisaoPendente` em plano `APROVADO`.

## D8 — Edição de prova (`PM-5`)

O treino `PROVA` é derivado da prova (descrição, zona, ritmo, duração e distância vêm do cadastro da
prova), não da prescrição do treinador. Pela `D4` de `prova-no-plano-semanal` ele continua visível
durante a reabertura. Então:

- `atualizarTreinoVinculado` **não** liga o marcador, venha de `ATLETA`, `TECNICO` ou `ADMIN`. O
  atleta vê a própria prova atualizada.
- Edição do treino `PROVA` pelo treinador via `editarTreino` segue a regra geral (`D2`): liga.
- A premissa 3 do proposal é corrigida: o atleta escreve no treino `PROVA` por via indireta, e essa
  escrita é deliberadamente visível.

Achado fora do escopo, a caminho do Hermes: em plano `APROVADO`, `atualizarTreinoVinculado` muda o
treino `PROVA` sem reabrir o plano e sem push; o relógio fica com a versão antiga. Já era assim antes
desta change.

## D9 — Exclusão recusada em plano reaberto (questão aberta 2)

`excluirTreino` recusa plano reaberto com `DomainRuleViolationException("Treino de plano reaberto não
pode ser excluído. Edite o treino; o atleta recebe a mudança na aprovação.")`, ao lado da recusa já
existente para `APROVADO` (`:201`). Plano `AGUARDANDO_REVISAO` nunca aprovado continua aceitando
exclusão. Texto final passa pelo skill de copy com o selo (questão 4).

## D10 — Destaque na fila de atenção (questão aberta 3)

A fila de atenção do treinador é alimentada por `SugestaoCoach`, gerada por job
(`SugestaoCoachGeneratorJob`) e lida por `CoachAttentionQueueServiceImpl`. Um tipo novo, "plano
reaberto com treino em revisão para hoje ou amanhã", exige tipo de sugestão, regra no job, critério
de expiração na re-aprovação e card no front. **Recomendação: change própria**
(`add-reopened-plan-attention-highlight`), depois desta. Ela entrega valor sozinha, toca outro
subsistema e não muda nada do gate de visibilidade. Decisão do fundador pendente.

## Plano de teste

Local, fixture sintética.

| Nível | Cobre |
|---|---|
| Repositório (`TreinoPlanejadoVisibilidadeAtletaTest`, estendido) | `N6`, `N7`, `N7e` na consulta |
| Service (`TreinoPlanejadoServiceImplTest`) | marcador liga em editar, mover e criar com plano reaberto; não liga em `APROVADO` (`N7d`) nem em plano nunca aprovado |
| Service (`PlanoReviewServiceImplTest`) | aprovação limpa o marcador nos dois caminhos (`N7b`) |
| Service (`TreinoPlanejadoServiceImplTest`) | exclusão recusada em plano reaberto, aceita em plano nunca aprovado (`D9`) |
| Service (`IntervalsIcuPushProcessorTest`, `IntervalsIcuPushListenerTest`) | `EM_REVISAO` sem mutação; `externalId` mantido no conjunto (sem órfão); retry não seleciona treino marcado (`D6`) |
| Integração concorrente (banco real) | edição × aprovação nas duas ordens (`D7`) |
| Service (`ProvaNoPlanoServiceTest`) | `atualizarTreinoVinculado` não liga o marcador (`D8`) |
| Integração (banco real) | ciclo completo: aprovar → reabrir → editar treino de hoje → `GET hoje`/`home`/plano e `POST pular` (`N7`, `N7a`) → aprovar → visível (`N7b`) |
| Service (`PlanoServiceImplTest`) | `diasEmRevisao` e omissão só para `ATLETA`; `TECNICO` vê tudo |
| Front | teste do componente do plano do atleta com `emRevisao` e `diasEmRevisao` |

## Rollback

Reverter os merges de backend e front. A coluna `revisao_pendente` pode ficar: tem default, não é lida
pelo código anterior e não bloqueia escrita. Nenhuma migration de reversão é necessária. Depois do
rollback, treinos marcados voltam a ser visíveis — o comportamento de antes da change.
