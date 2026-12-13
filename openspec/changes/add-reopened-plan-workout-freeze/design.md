# Design: add-reopened-plan-workout-freeze

Referências de linha medidas em `develop` do backend em `d4ae47d`; reconferir contra o HEAD no init
(task 0.7). `fix-athlete-visibility-predicate` mergeada (#286).

**Divisão (fundador, 2026-12-13).** O desenho original foi dividido em três changes. Esta fica com o
marcador e o gate de leitura. Saíram, com as decisões já tomadas:

- `add-reopened-plan-push-gate`: `D6` (gate no push) e `D6b` (envio em voo);
- `add-reopened-plan-derived-views`: origem do treino movido (antigo `D5`), volume aprovado (`D5b`) e
  análise do realizado (`D8b`).

As duas dependem desta. **Promoção a `main` só com as três mergeadas em `develop`**: sozinha, esta
change ainda deixa a edição em revisão vazar pelo retry de push, pelo volume semanal, pela análise e
pelo dia de origem de treino movido.

## D1 — Marcador booleano no treino, não timestamp nem tabela

`tb_treino_planejado.revisao_pendente boolean not null default false`, mapeado em `TreinoPlanejado`.

Migration `V123__add_revisao_pendente_to_treino_planejado.sql` (última em `develop` é a `V122`,
conferido 2026-12-13), aditiva, só com `revisao_pendente`. Sem `DROP`. As colunas de
`add-reopened-plan-derived-views` vão na migration dela.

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
marcador passa de `false` a `true` — mesmo padrão de `atleta_treino_pulo_total`. Mede **transições
para revisão** (um treino reaberto e editado duas vezes conta duas), não treinos distintos. O banco
não serve: a aprovação zera o marcador e `motivo_reabertura`. O contador zera a cada restart; o número
vale o que o coletor de métricas do ambiente acumular.

Escritas de execução e sincronização (realizado, perdido, pulo, reconciliação, push) não mudam a
prescrição e não ligam o marcador. Não há endpoint em lote, drag-and-drop próprio nem regeneração
sobre plano existente.

A condição "plano reaberto" para ligar o marcador não é o predicado de visibilidade ao atleta (que
continua único); é uma leitura de estado do plano no caminho de escrita do treinador, em um método
privado só de `TreinoPlanejadoServiceImpl`, lida **depois** do lock do plano (`D7`).

O marcador **não** liga:

- em plano `APROVADO` (caminho de `PostApprovalEditCoordinator`, inalterado — `N7d`);
- em plano `AGUARDANDO_REVISAO` nunca aprovado (o plano inteiro já é invisível);
- no treino vinculado a uma prova (`prova != null` e `tipoTreino == PROVA` depois da escrita), por
  nenhum caminho, inclusive `editarTreino` do treinador (`D8`);
- no treino `PROVA` que a própria reabertura insere (D4 de `prova-no-plano-semanal`). Medido na task
  0.3: a reabertura remove os treinos `PENDENTE` da data da prova e insere o `PROVA`; não ajusta
  vizinhos nem aplica taper. A remoção da prova apaga só o `PROVA` vinculado e não restaura o que foi
  removido. Nenhum vizinho é alterado, então a premissa 4 do proposal vale.

## D3 — Onde o marcador desliga

Na aprovação, junto de `limparReabertura` (`PlanoReviewServiceImpl.aprovarTransicao`, `:117`; `:275` é a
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
- preencher dois campos novos no DTO: `emRevisao` (plano reaberto) e `diasEmRevisao` (datas atuais
  dos treinos omitidos). A data de origem de treino movido entra em
  `add-reopened-plan-derived-views`.

Com `apenasAprovados = false` (treinador) nada é omitido e os campos vêm `false`/vazio — o treinador
já tem o status de revisão no DTO.

Campos aditivos; o cliente OpenAPI do front é regenerado. O front do atleta mostra o selo no plano
quando `emRevisao` e no dia quando a data está em `diasEmRevisao`. Sem lógica de visibilidade no
cliente: ele renderiza o que a API entrega.

## D6 / D6b — Push

Movidos para `add-reopened-plan-push-gate`. Até ela entrar, um treino com retry de push pendente
pode levar a edição em revisão ao relógio (`PM-3`) — um dos motivos da restrição de promoção.

## D7 — Serialização entre edição, aprovação e reabertura (`PM-4`)

Os dois lados têm `@Version` (`TreinoPlanejado:32`, `PlanoSemanal:134`), mas a edição de treino só
salva o plano quando muda distância ou data, então aprovação e edição podem cruzar sem falha de
versão. Sem lock pessimista hoje em `PlanoSemanal`.

Decisão: `PlanoSemanalRepository.findByIdAndTenantIdForUpdate` (`@Lock(PESSIMISTIC_WRITE)`, mesmo
padrão de `ProvaRepository.findByIdAndTenantIdForUpdate`), usado por:

- `editarTreino`, `adicionarTreino` e `excluirTreino`: trocam o `findByIdAndTenantId` do plano pelo
  lock **antes** de ler o estado de revisão;
- a aprovação: `PlanoReviewServiceImpl.aprovarPlano` (`:96`) troca `buscarPlanoDoTenant` por uma
  busca com lock — no próprio método, não no helper `buscarPlanoDoTenant` (`:376`), que outros fluxos
  usam. `aprovarTransicao` roda na mesma transação e sobre a mesma instância, então a limpeza do `D3`
  fica coberta. A aprovação automática de `PlanGenerationPersister` (`:318`) não precisa: só aprova
  plano recém-gerado, que nunca foi reaberto;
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
  - **A exceção é pelo vínculo, não pelo tipo** (achado do Codex, DoR 2026-12-13): `aplicarPatch`
    deixa o treinador trocar o `tipoTreino` (`TreinoPlanejadoServiceImpl:414`), e `adicionarTreino`
    aceita `PROVA` sem vínculo. Regra, avaliada depois do patch: treino com `prova != null` **e**
    `tipoTreino == PROVA` não liga o marcador. Treino comum convertido em `PROVA` (sem vínculo) liga;
    treino vinculado convertido em outro tipo liga. O marcador já ligado nunca é limpo por edição — só
    pela aprovação (`D3`) —, então nenhuma transição publica rascunho.
  - `editarTreino` em treino vinculado de plano reaberto não liga o marcador; a edição do treinador
    aparece ao atleta na hora, no app. O relógio recebe na re-aprovação, como hoje no
    ramo `else` de plano reaberto.
  - Custo aceito: o ajuste do treinador no dia da prova não passa pelo congelamento. O treino é
    derivado da prova, e o atleta já vê a prova que ele mesmo cadastrou.
- A premissa 3 do proposal é corrigida: o atleta escreve no treino `PROVA` por via indireta, e essa
  escrita é deliberadamente visível.

Achado fora do escopo, a caminho do Hermes: em plano `APROVADO`, `atualizarTreinoVinculado` muda o
treino `PROVA` sem reabrir o plano e sem push; o relógio fica com a versão antiga. Já era assim antes
desta change.

## D8b — Análise do realizado

Movida para `add-reopened-plan-derived-views` (`PM-6`).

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
| Integração concorrente (banco real) | edição × aprovação nas duas ordens (`D7`) |
| Integração (banco real) | escrita por ID e registro manual sobre treino em revisão: 404 e nenhum vínculo (`N7j`) |
| Service (`ProvaNoPlanoServiceTest`) | `atualizarTreinoVinculado` não liga o marcador (`D8`) |
| Service (`TreinoPlanejadoServiceImplTest`) | treino vinculado não liga o marcador; `PROVA` sem vínculo e vinculado convertido em outro tipo ligam (`D8`, `N7i'`, `N7i''`) |
| Integração (banco real) | ciclo completo: aprovar → reabrir → editar treino de hoje → `GET hoje`/`home`/plano e `POST pular` (`N7`, `N7a`) → aprovar → visível (`N7b`) |
| Service (`PlanoServiceImplTest`) | `diasEmRevisao` e omissão só para `ATLETA`; `TECNICO` vê tudo |
| Service (`ProvaServiceImplTest`) | troca de data trava as duas semanas em ordem crescente (`D7`) |
| Front | teste do componente do plano do atleta com `emRevisao` e `diasEmRevisao` |

## Rollback

Reverter os merges de backend e front. A coluna `revisao_pendente` da `V123` pode ficar: tem default, não são lidas
pelo código anterior e não bloqueiam escrita. Nenhuma migration de reversão é necessária. Depois do
rollback, treinos marcados voltam a ser visíveis — o comportamento de antes da change. Reverter esta
change exige reverter antes as duas dependentes.
