# Design: add-reopened-plan-workout-freeze

Referências de linha são de `develop` do backend em `d4ae47d`. Pressupõe
`fix-athlete-visibility-predicate` mergeada.

## D1 — Marcador booleano no treino, não timestamp nem tabela

`tb_treino_planejado.revisao_pendente boolean not null default false`, mapeado em `TreinoPlanejado`.

Migration única, `V123__add_revisao_pendente_to_treino_planejado.sql` (última em `develop` é a
`V122`, conferido 2026-12-13), aditiva, com as três colunas desta change: `revisao_pendente`,
`tb_treino_planejado.data_origem_revisao date null` (`D5`) e `tb_plano_semanal.volume_aprovado_km`
(`D5b`, com backfill). Sem `DROP`.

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

Métrica (`V2`): contador Micrometer `plano_treino_revisao_marcado_total`, incrementado quando o
marcador passa de `false` a `true` — mesmo padrão de `atleta_treino_pulo_total`. O banco não serve:
a aprovação zera o marcador e `motivo_reabertura`, então não sobra histórico para contar depois.

Escritas de execução e sincronização (realizado, perdido, pulo, reconciliação, push) não mudam a
prescrição e não ligam o marcador. Não há endpoint em lote, drag-and-drop próprio nem regeneração
sobre plano existente.

A condição "plano reaberto" para ligar o marcador não é o predicado de visibilidade ao atleta (que
continua único); é uma leitura de estado do plano no caminho de escrita do treinador, em um método
privado só de `TreinoPlanejadoServiceImpl`, lida **depois** do lock do plano (`D7`).

O marcador **não** liga:

- em plano `APROVADO` (caminho de `PostApprovalEditCoordinator`, inalterado — `N7d`);
- em plano `AGUARDANDO_REVISAO` nunca aprovado (o plano inteiro já é invisível);
- no treino `PROVA`, por nenhum caminho, inclusive `editarTreino` do treinador (`D8`, decidido
  2026-12-13);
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

No mesmo laço, a aprovação zera `data_origem_revisao` (`D5`) e grava
`plano.volumeAprovadoKm = plano.volumePlanejadoKm` (`D5b`). Vale para toda aprovação, inclusive a
primeira.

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
  treinos omitidos, **mais a data de origem** dos treinos movidos).

**Treino movido (achado do DoR, decidido pelo fundador 2026-12-13).** Sem a origem, o treino movido
some do dia em que o atleta o esperava sem selo nenhum: o selo iria só para o destino. Então
`moverTreinoParaData`, em plano reaberto, grava `data_origem_revisao = dataTreino` **só se ainda for
nula** (a origem é a data aprovada; um segundo movimento não a sobrescreve). `diasEmRevisao` é a
união de `dataTreino` e `data_origem_revisao` dos treinos omitidos. Treino movido de volta à origem
continua em revisão (o marcador não desliga por edição) e a união dá um dia só. A aprovação zera a
coluna (`D3`).

## D5b — Volume aprovado (achado do DoR, decidido pelo fundador 2026-12-13)

`editarTreino` ajusta `volumePlanejadoKm` do plano na hora (`TreinoPlanejadoServiceImpl:174-179`), e
o atleta vê o total em `AthletePlanPage.tsx:86`: a distância editada vaza pelo agregado.

- Coluna `tb_plano_semanal.volume_aprovado_km`, mesmo tipo de `volume_planejado_km`, gravada a cada
  aprovação (`D3`).
- `buscarPlanoPorAtleta` para `ATLETA`, com `emRevisao`, devolve `volumePlanejadoKm =
  volumeAprovadoKm`; fora da revisão, o valor de sempre. O campo do DTO não muda: o front não sabe da
  troca. `volumeRealizadoKm` não muda (é execução, não prescrição).
- Backfill na `V123`: `volume_aprovado_km = volume_planejado_km` para plano `APROVADO`. Plano que
  estiver reaberto no deploy fica `null` e cai no `volumePlanejadoKm` atual — limitação aceita, a
  janela é a de planos reabertos no dia do deploy.
- Adição de treino em plano reaberto também altera `volumePlanejadoKm`; o mesmo campo cobre.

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

## D6b — Envio em voo: versão conferida na marcação (achado do DoR, decidido 2026-12-13)

O gate do `D6` só barra envio **novo**. O push roda em três tempos (`processar`): claim na TX-A,
HTTP fora de transação, marcação na TX-B (`marcarNaTx`, `:244`). Se o treinador edita e aprova
enquanto o HTTP está no ar, o push da aprovação encontra o treino em `SINCRONIZANDO` dentro da
janela e sai com `CLAIM_PERDIDO` (`:174-179`); o push antigo termina e a TX-B grava `SINCRONIZADO`
com o conteúdo anterior. O relógio fica sem a revisão aprovada, e nada a reenvia.

O conteúdo que já estava no ar é a versão aprovada anterior (o claim converteu antes da edição), e
mantê-la no relógio até a re-aprovação é a semântica desta change. O defeito é só a marcação.

Decisão:

- A TX-A guarda a `@Version` do treino depois do `saveAndFlush` do claim, no `ClaimResultado`.
- A TX-B compara com a versão relida. Diferente, houve escrita durante o envio:
  - sucesso: grava o `externalId` devolvido (o próximo envio atualiza o evento, sem duplicar) e
    chama `reiniciarSincronizacao(agora)`, que leva a `AGUARDANDO_RETRY`, em vez de
    `marcarComoSincronizado`;
  - erro: segue a marcação de erro atual (o retry já reenvia o conteúdo vigente).
- O scheduler varre `AGUARDANDO_RETRY` (`findAllAguardandoRetryIntervalsIcu`) e o claim só recusa
  `SINCRONIZANDO`, então o reenvio passa. Treino ainda em revisão é barrado pelo `D6` (filtro do
  scheduler e `EM_REVISAO` sem mutação, sem consumir tentativa) até a aprovação; aprovado, sai no
  ciclo seguinte do scheduler, em até 15 min.
- Lock pessimista durante o envio está descartado: prenderia conexão de banco durante a rede, que é o
  que a separação em TX-A/TX-B evitou.

Custo aceito: qualquer escrita no treino durante os segundos do HTTP (ex.: status de execução) muda a
versão sem mudar o conteúdo, e gera um reenvio a mais — um upsert idempotente no mesmo evento. Um
contador só de conteúdo eliminaria esse falso positivo a mais código, sem ganho que o justifique.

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

**Ordem dos locks (achado do DoR, 2026-12-13).** Mudar a data da prova chama
`removerProvaDeSemanaExistente` (semana antiga) e depois `aplicarProvaEmSemanaExistente` (semana
nova) na mesma transação (`ProvaServiceImpl:259-262`). Travando cada semana na hora, duas provas do
mesmo atleta movidas em sentidos opostos ao mesmo tempo travam em ciclo. Regra: quando um fluxo
precisa de mais de um plano, trava **todos no início, em ordem crescente de `semanaInicio`**, antes
de qualquer escrita. Hoje só a troca de data da prova cai nesse caso.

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
- **O treino `PROVA` nunca recebe o marcador** (decidido pelo fundador, 2026-12-13, achado do DoR).
  A versão anterior desta decisão fazia `editarTreino` do treinador ligar o marcador no `PROVA`, e
  isso deixava a precedência indefinida: com o marcador ligado, a edição da prova atualizava um
  treino que seguia oculto, contra o `N7i`; limpá-lo publicaria a edição do treinador ainda em
  revisão. Sem marcador no `PROVA`, os dois caminhos convergem e o `N7i` vale sem exceção.
  - `editarTreino` em treino `tipo == PROVA` de plano reaberto não liga o marcador; a edição do
    treinador aparece ao atleta na hora, no app. O relógio recebe na re-aprovação, como hoje no
    ramo `else` de plano reaberto.
  - Custo aceito: o ajuste do treinador no dia da prova não passa pelo congelamento. O treino é
    derivado da prova, e o atleta já vê a prova que ele mesmo cadastrou.
- A premissa 3 do proposal é corrigida: o atleta escreve no treino `PROVA` por via indireta, e essa
  escrita é deliberadamente visível.

Achado fora do escopo, a caminho do Hermes: em plano `APROVADO`, `atualizarTreinoVinculado` muda o
treino `PROVA` sem reabrir o plano e sem push; o relógio fica com a versão antiga. Já era assim antes
desta change.

## D8b — Análise do treino executado em revisão (`PM-6`, decidido 2026-12-13)

`AtletaWorkoutAnalysisServiceImpl.planejado(TreinoRealizado)` (`:155-162`) lê duração, distância e
RPE direto de `treino.getTreinoPlanejado()`, sem passar pela visibilidade. Com o treino vinculado em
revisão, a análise compararia o executado com a prescrição nova, ainda não aprovada.

Decisão do fundador: **omitir a comparação enquanto o treino vinculado estiver em revisão.**

- `planejado(...)` devolve vazio quando `treinoPlanejado.isRevisaoPendente()`; a análise mostra só o
  executado, com o campo `prescricaoEmRevisao = true` no DTO para o front exibir o aviso.
- Depois da re-aprovação o marcador cai (`D3`) e a comparação volta, contra a prescrição nova.
- A versão anterior não é guardada: o marcador continua booleano (`D1`). Comparar com a prescrição
  aprovada anterior exigiria snapshot por treino e foi descartado.
- O serviço só é servido em `GET /api/v1/atletas/me/realizados/{id}/analise` (`ATLETA`/`ADMIN`,
  `AtletaTreinoController:143`): a omissão é incondicional ali. O treinador não usa esse endpoint.

## D9 — Exclusão recusada em plano reaberto (questão aberta 2)

`excluirTreino` recusa plano reaberto com `DomainRuleViolationException("Treino de plano reaberto não
pode ser excluído. Edite o treino; o atleta recebe a mudança na aprovação.")`, ao lado da recusa já
existente para `APROVADO` (`:201`). Plano `AGUARDANDO_REVISAO` nunca aprovado continua aceitando
exclusão. Texto final passa pelo skill de copy com o selo (questão 4).

Fora do escopo, registrado no DoR (2026-12-13): `PlanoServiceImpl.deletePlanoSemanal` (`:326`) apaga
o plano inteiro com só `status == PLANEJADO`, sem olhar revisão — já hoje vale para plano `APROVADO`.
É ação explícita do treinador de descartar a semana, não uma edição que o congelamento deva segurar.

## D10 — Destaque na fila de atenção (questão aberta 3)

**Decidido (fundador, 2026-12-12): change própria, `add-reopened-plan-attention-highlight`**, depois
desta. Ela entrega valor sozinha, toca outro subsistema (sinais da fila de atenção) e não muda nada
do gate de visibilidade. Correção da medição feita antes da decisão: a fila calcula os sinais na hora
(`CoachAttentionSignalEvaluator`, mesmo padrão de `PROVA_ATLETA`), sem job nem expiração. A change
separada é pequena (S).

## Plano de teste

Local, fixture sintética.

| Nível | Cobre |
|---|---|
| Repositório (`TreinoPlanejadoVisibilidadeAtletaTest`, estendido) | `N6`, `N7`, `N7e` na consulta |
| Service (`TreinoPlanejadoServiceImplTest`) | marcador liga em editar, mover e criar com plano reaberto; não liga em `APROVADO` (`N7d`) nem em plano nunca aprovado |
| Service (`PlanoReviewServiceImplTest`) | aprovação limpa o marcador nos dois caminhos (`N7b`) |
| Service (`TreinoPlanejadoServiceImplTest`) | exclusão recusada em plano reaberto, aceita em plano nunca aprovado (`D9`) |
| Service (`IntervalsIcuPushProcessorTest`, `IntervalsIcuPushListenerTest`) | `EM_REVISAO` sem mutação; `externalId` mantido no conjunto (sem órfão); retry não seleciona treino marcado (`D6`) |
| Service (`IntervalsIcuPushProcessorTest`) | escrita entre o claim e a marcação: sucesso termina em `AGUARDANDO_RETRY` com `externalId` gravado; sem escrita, `SINCRONIZADO` (`D6b`, `N7k`) |
| Integração concorrente (banco real) | edição × aprovação nas duas ordens (`D7`) |
| Service (`ProvaNoPlanoServiceTest`) | `atualizarTreinoVinculado` não liga o marcador (`D8`) |
| Service (`TreinoPlanejadoServiceImplTest`) | `editarTreino` em treino `PROVA` de plano reaberto não liga o marcador (`D8`, `N7i`) |
| Service (`AtletaWorkoutAnalysisServiceImplTest`) | treino vinculado em revisão: sem comparação e `prescricaoEmRevisao = true`; sem marcador, comparação normal (`D8b`, `N7l`) |
| Integração (banco real) | ciclo completo: aprovar → reabrir → editar treino de hoje → `GET hoje`/`home`/plano e `POST pular` (`N7`, `N7a`) → aprovar → visível (`N7b`) |
| Service (`PlanoServiceImplTest`) | `diasEmRevisao` e omissão só para `ATLETA`; `TECNICO` vê tudo |
| Service (`PlanoServiceImplTest`, `TreinoPlanejadoServiceImplTest`) | treino movido: origem e destino em `diasEmRevisao`; segundo movimento preserva a origem (`D5`, `N7c'`) |
| Service (`PlanoServiceImplTest`, `PlanoReviewServiceImplTest`) | atleta vê `volumeAprovadoKm` em revisão; aprovação grava o valor (`D5b`, `N7m`) |
| Service (`ProvaServiceImplTest`) | troca de data trava as duas semanas em ordem crescente (`D7`) |
| Front | teste do componente do plano do atleta com `emRevisao` e `diasEmRevisao` |

## Rollback

Reverter os merges de backend e front. As colunas da `V123` (`revisao_pendente`,
`data_origem_revisao`, `volume_aprovado_km`) podem ficar: são nulas ou têm default, não são lidas
pelo código anterior e não bloqueiam escrita. Nenhuma migration de reversão é necessária. Depois do
rollback, treinos marcados voltam a ser visíveis — o comportamento de antes da change.
