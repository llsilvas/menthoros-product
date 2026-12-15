# Design: add-reopened-plan-derived-views

Referências de linha medidas em `develop` do backend em `e98328e` e do front em `8a5d89f` (2026-12-15). Pressupõe o marcador
`revisao_pendente`, a limpeza na aprovação (`D3`) e o DTO com `emRevisao`/`diasEmRevisao` (`D5`) de
`add-reopened-plan-workout-freeze`.

## D1 — Origem do treino movido e captura do aprovado (decidido pelo fundador, 2026-12-13; revisto no DoR, 2026-12-15)

Sem a origem, o treino movido some do dia em que o atleta o esperava sem selo nenhum: o selo iria só
para o destino. O DoR (Claude + Codex, duas rodadas) mostrou que "gravar a origem no movimento" não
basta: não separa treino criado na reabertura de treino aprovado, a prova apaga o treino com a origem
dentro (`ProvaNoPlanoService:179`, `:249`; `orphanRemoval`), e a origem não pode morar numa linha que o
fluxo da prova remove. A mesma captura serve ao volume (`D2`).

**Captura por treino.** Colunas em `tb_treino_planejado`: `data_origem_revisao date null` e
`distancia_aprovada_km numeric(10,3) null`.

- `editarTreino` chama `capturarAprovado(plano, treino)` **antes de qualquer mutação** (antes de
  `moverTreinoParaData`, `:161`, e do patch, `:163`), sempre que o plano está reaberto e o marcador do
  treino está **desligado**, inclusive treino vinculado à prova. Grava `data_origem_revisao =
  dataTreino` e `distancia_aprovada_km = distância efetiva` (nulo vale zero), **sobrescrevendo** a
  captura anterior. Enquanto o marcador está desligado a captura acompanha as edições publicadas
  (treino de prova editado no meio); depois que `marcarRevisaoSePlanoReaberto` (`:173`) liga o marcador,
  a captura fica congelada.
- Uma edição que tira o treino de prova do vínculo (`PROVA` publicado que vira outro tipo) liga o
  marcador depois do patch; como a captura rodou antes, os valores são os publicados.
- Treino criado na reabertura (`adicionarTreino`, `:95`) nasce com o marcador ligado e **sem captura**:
  `data_origem_revisao` nula com marcador ligado significa "não existia na versão aprovada".
- **Distância efetiva** é uma função só, a de `ProvaNoPlanoService.distanciaTreinoPlanejado` (`distanciaKm`
  ou, se nula, a soma das etapas), extraída para um ponto compartilhado. Ela é a base de **toda** escrita
  de volume: `ajustarVolumePlano` passa a receber a distância efetiva em todos os chamadores
  (`adicionarTreino`, `:98`; `editarTreino`, `:177-184`, que também decide por ela se a distância mudou e
  quanto; `excluirTreino`, `:228`), e a captura e o desvio do `D2` usam a mesma. Sem isso, treino com
  distância só nas etapas não entraria no total e entraria no desvio, e o atleta veria a edição oculta
  (ou um volume menor que o aprovado).

**Origem no plano.** Coluna `tb_plano_semanal.dias_origem_revisao varchar(100) null` (datas ISO
separadas por vírgula, no máximo 7 datas). Quando `marcarRevisaoSePlanoReaberto` liga o marcador de um
treino com `data_origem_revisao`, a data entra nessa lista (conjunto, sem repetição). A lista vive no plano,
então remoção, cancelamento ou troca de data da prova não a perdem, e dois treinos movidos de dias
diferentes para o dia da prova mantêm as duas origens.

**`diasEmRevisao`** passa a ser a união de `dataTreino` dos treinos omitidos e `dias_origem_revisao`
(`PlanoServiceImpl.semTreinosEmRevisao`, `:384`). Treino movido de volta à origem continua em revisão (o
marcador não desliga por edição) e a união dá um dia só.

**Aprovação** zera, no mesmo laço de `publicarTreinosEmRevisao` (`PlanoReviewServiceImpl:380`, que passa
a percorrer todos os treinos, não só os marcados, porque um treino capturado e depois não marcado também
carrega valores): `data_origem_revisao` e `distancia_aprovada_km` de todo treino, `dias_origem_revisao` e a
captura do alvo (`D2`) do plano.

**Exclusão.** `excluirTreino` é recusado em plano `APROVADO` (`:208-214`) e em plano reaberto (`D9` da
mãe), então nenhuma exclusão acontece enquanto o atleta vê o plano em revisão: sem cenário de volume.

**Rejeição.** `REJEITADO` é terminal (só `AGUARDANDO_REVISAO` transita, `validarTransicao`, `:408-416`) e
o atleta não o visualiza (`PlanoReviewStatus`: "atleta não visualiza"). Nada a limpar.

## D2 — Volume aprovado (decidido pelo fundador, 2026-12-13; revisto no DoR, 2026-12-15)

O plano expõe dois agregados ao atleta: `volumePlanejadoKm` e `volumeAlvoKm`
(`PlanoSemanalOutputDto:30,36`). Os dois mudam na hora com a edição de distância
(`TreinoPlanejadoServiceImpl.ajustarVolumePlano`, `:253-264`, setters em `:262-263`, que grava o alvo
igual ao planejado), e o fluxo da prova recalcula só `volumePlanejadoKm` a partir de todos os treinos
(`ProvaNoPlanoService:190,250,308`), inclusive os ocultos. O fluxo da prova não toca `volumeAlvoKm`.

A primeira versão aplicava o mesmo delta aos aprovados. O DoR derrubou: a prova remove treinos
pendentes marcados (`:179`) e recalcula o total de tudo, então o delta contra o atual carrega a edição
oculta (aprovado 10 km, edição oculta 20 km, prova de 5 km no lugar: delta -15 daria -5, não 5).

**Decisão: o volume planejado do atleta é derivado, não acumulado por delta.** O plano guarda o total
atual como hoje. O atleta, com o plano reaberto, vê o atual **menos o desvio dos treinos em revisão**:

`volumePlanejadoKm(atleta) = max(0, volumePlanejadoKm − Σ_{t em revisão} (efetiva(t) − aprovada(t)))`

- `efetiva(t)` é a distância efetiva do `D1`.
- `aprovada(t)` é `distancia_aprovada_km` quando o treino tem `data_origem_revisao`, e zero quando não
  tem (criado na reabertura).
- Treino removido pela prova sai do total atual e não entra na soma: aprovado 10 km, edição oculta de
  20 km, prova de 5 km no lugar: o atual recalculado é 5 e o desvio remanescente é zero, então 5.
- Escrita publicada (edição em plano `APROVADO`, fluxo da prova, edição de treino vinculado à prova)
  não precisa de ajuste: já altera o atual, e o desvio só soma treinos marcados.

**Alvo.** `ajustarVolumePlano` sobrescreve o alvo com o planejado, então o alvo aprovado precisa ser
capturado antes. Colunas em `tb_plano_semanal`: `volume_alvo_aprovado_km numeric(10,3) null` e
`volume_alvo_aprovado_definido boolean not null default false` (separa "capturado como nulo" de "não
capturado").

- Ordem em `ajustarVolumePlano`, plano reaberto: (1) se `definido` é falso, grava o alvo atual (mesmo
  nulo) em `volume_alvo_aprovado_km` e liga `definido`; (2) se a escrita é **publicada**, soma ao capturado
  a variação de distância da escrita (capturado nulo fica nulo); (3) sobrescreve o alvo atual como hoje. A
  edição chama o método duas vezes (`:183-184`, subtrai e soma); a captura acontece na primeira e a
  variação líquida é a soma das duas. O capturado nunca fica negativo: `max(0, capturado + variação)` (prova
  de 42 km inserida sem mexer no alvo e distância vinculada reduzida depois para 10 km não leva o alvo
  abaixo de zero).
- **Escrita publicada** é a que deixa o treino **com o marcador desligado depois do patch**
  (`marcarRevisaoSePlanoReaberto` já rodou): é o caso do treino vinculado à prova que continua
  vinculado. Treino com marcador ligado, mesmo que ainda vinculado (`PROVA` convertido em outro tipo e
  de volta), é oculto e não desloca o capturado. A decisão é tomada pelo estado final, não pelo vínculo
  de antes do patch.
- **Treino vinculado à prova que muda de dia** é escrita publicada (`D8` da mãe: o conteúdo vem da
  prova, que o atleta já vê): o marcador não liga, a origem não entra na lista e nenhum dia fica em
  revisão por ele. A captura dele só serve a uma conversão posterior em outro tipo.
- Leitura para `ATLETA` com `emRevisao`: `volumeAlvoKm = definido ? volume_alvo_aprovado_km :
  volumeAlvoKm`. Sem captura, o alvo atual é o aprovado.
- **O alvo não acompanha o treino `PROVA`.** O fluxo da prova nunca alterou `volumeAlvoKm` e esta change
  não o altera: o alvo exibido ao atleta é o alvo aprovado, sem a inserção da prova. O `N7m'` vale para o
  planejado; a spec delta registra isso (decisão a confirmar com o fundador).
- A aprovação zera as duas colunas.

**Leitura:** `buscarPlanoPorAtleta` para `ATLETA` com `emRevisao` devolve os dois valores acima; fora da
revisão, os atuais. Os campos do DTO não mudam; o front não sabe da troca. `volumeRealizadoKm` não
muda (é execução).

**Total, treinos, etapas, marcadores e capturas vêm do mesmo snapshot.** Hoje o plano é carregado por
`findVisiveisParaAtletaOrderBySemanaInicioDesc` (`PlanoServiceImpl:360`) e os treinos por
`Hibernate.initialize` depois (`:421`), duas leituras em `READ_COMMITTED`: uma edição oculta confirmada no
meio combinaria um total anterior a ela com um desvio posterior e revelaria a variação. Um `JOIN FETCH`
de treinos e etapas não serve: as duas coleções são `List` (`PlanoSemanal:130`, `TreinoPlanejado:88`) e o
Hibernate recusa com `MultipleBagFetchException`; dividir em consultas recria a divergência. Decisão: o limite
do snapshot é o próprio `buscarPlanoPorAtleta` (`PlanoServiceImpl:350-352`), ponto de entrada de
`PlanoTreinoController:101`, hoje `@Transactional` com `READ_COMMITTED`. Ele passa a
`@Transactional(readOnly = true, isolation = REPEATABLE_READ)` (o PostgreSQL entrega um snapshot por
transação) e cobre a leitura inteira, nos dois ramos (`ATLETA` e `TECNICO`), porque só se sabe que o plano
está reaberto depois de carregá-lo. O método só lê. O isolamento só vale se a transação for aberta por
esse método: o Spring ignora o `isolation` de quem entra numa transação existente, então nenhum chamador
(controller, outro serviço) pode envolvê-lo em transação própria; a task 3.3 confere. Teste de integração
com duas transações: uma edição confirmada por outra transação depois do início da leitura não aparece
no resultado.

**Sem backfill.** As colunas novas nascem nulas/falsas e não há dado a copiar. Em produção a restrição
de promoção faz `V123` (marcador) e `V124` entrarem no mesmo deploy, então nenhum treino está marcado
quando a migration roda. Em `develop` pode haver plano reaberto com treino já marcado antes da `V124`:
sem captura, ele conta como "criado na revisão" (aprovada = 0) e o volume do atleta sai menor que o
aprovado; limitação aceita no ambiente de testes. O V1 pós-deploy usa plano criado depois da `V124`.

## D3 — Análise do realizado sem prescrição em revisão (`PM-6` da mãe; bloqueante do Codex incorporado)

Duas leituras da prescrição vigente no fluxo de análise:

- `AtletaWorkoutAnalysisServiceImpl.planejado(TreinoRealizado)` (`:155-162`), usado na comparação e no
  veredito de `dtoPendente`/`dtoCompleto` (`:126-145`);
- `WorkoutAnalysisPromptDataBuilder.build` (`:49-58`), que monta o bloco `planned` do prompt da
  narrativa (tipo, distância, RPE, duração, etapas). A narrativa gerada é persistida e devolvida em
  `dtoCompleto` — revelaria os números em revisão em texto, mesmo com a comparação omitida.

Decisão do fundador (2026-12-13): **omitir a comparação enquanto o treino vinculado estiver em
revisão.** Estendida à narrativa, pelo mesmo princípio:

- `planejado(...)` devolve vazio quando `treinoPlanejado.isRevisaoPendente()`; o DTO ganha
  `prescricaoEmRevisao = true` e o veredito vem vazio.
- `WorkoutAnalysisPromptDataBuilder.build` omite o bloco `planned` quando o planejado está em revisão.
  A narrativa fala só do executado. O marcador, a prescrição e as etapas (`LAZY`, carregadas em `:55`)
  são lidos por um **leitor transacional separado** (`@Transactional(propagation = REQUIRES_NEW,
  readOnly = true, isolation = REPEATABLE_READ)`, em outro bean) que recebe o id do treino realizado,
  recarrega as entidades dentro do snapshot e **devolve os dados já materializados** (os campos do bloco
  `planned`, ou "em revisão"), nunca a entidade: o proxy preguiçoso continuaria preso à sessão externa.
  O listener (`WorkoutAnalysisListener.onTreinoRegistrado`, `REQUIRES_NEW`, `:92`), que também grava
  (`createPending`, resultado, `:226`), e `AtletaWorkoutAnalysisServiceImpl` (`:108`, UPDATE da primeira
  visualização) **não** mudam de transação; só chamam o leitor, e `build` recebe o resultado dele. Custo:
  uma conexão a mais por análise, durante a leitura. Teste de integração: edição das etapas confirmada
  por outra transação depois do início da leitura não entra na narrativa.
- Narrativa gerada **antes** da edição usou a prescrição aprovada e fica como está.
- Depois da re-aprovação o marcador cai e a comparação volta; a narrativa gerada durante a revisão não
  é regenerada (questão aberta 1 do proposal).
- O endpoint é só do atleta (`GET /api/v1/atletas/me/realizados/{id}/analise`, `ATLETA`/`ADMIN`,
  `AtletaTreinoController:143`): a omissão é incondicional ali.

## Plano de teste

| Nível | Cobre |
|---|---|
| Service (`TreinoPlanejadoServiceTest`) | captura antes do movimento e do patch; recaptura enquanto o marcador está desligado e congelamento depois; segundo movimento preserva a origem; treino criado na reabertura e movido não ganha origem; `PROVA` publicado convertido em outro tipo; treino movido de volta à origem (`D1`, `N7c'`, `N7c3`) |
| Service (`PlanoServiceImplTest`) | `diasEmRevisao` com origem e destino; volumes derivados para `ATLETA` em revisão; `TECNICO` vê os atuais; plano `APROVADO` editado e depois reaberto (`D1`, `D2`, `N7m`, `N7m'`) |
| Service + integração (`TreinoPlanejadoServiceTest`) | distância efetiva (distância só nas etapas) em adicionar, editar e excluir, na captura e no desvio; adicionar→consultar→editar→aprovar com recarga do banco (`D1`, `D2`) |
| Integração (banco real, `flush`/`clear`/recarga) | A→B + prova em B: origem A preservada; prova cancelada ou movida antes da aprovação mantém o selo de A; edição oculta + prova no lugar: atleta vê o total publicado; aprovação limpa treinos, lista e alvo; aprovação→reabertura→nova edição captura de novo (`D1`, `D2`, `N7c''`, `N7m''`) |
| Service (`TreinoPlanejadoServiceTest`) | alvo capturado antes de sobrescrito; alvo nulo capturado como nulo; edição publicada de treino vinculado à prova soma a variação ao capturado, na ordem capturar, deslocar, sobrescrever; `PROVA` → `CONTINUO` → `PROVA` não desloca o capturado e a aprovação posterior limpa; treino vinculado à prova que muda de dia não marca nenhum dia (`D2`) |
| Service (`PlanoReviewServiceImplTest`) | aprovação zera captura de todos os treinos, lista de origens e alvo (`D1`, `D2`) |
| Integração (banco real, duas transações) | leitura do atleta e leitor da narrativa em `REPEATABLE_READ`: edição confirmada por outra transação depois do início da leitura não aparece (`D2`, `D3`) |
| Service (`TreinoPlanejadoServiceTest`) | redução publicada maior que o alvo capturado: alvo em zero, nunca negativo (`D2`) |
| Migration (banco real) | `V124` cria as colunas sem tocar nos dados existentes (`D1`, `D2`) |
| Service (`AtletaWorkoutAnalysisServiceImplTest`) | sem comparação e com `prescricaoEmRevisao` em revisão; normal sem marcador (`D3`, `N7l`) |
| Service (`WorkoutAnalysisPromptDataBuilderTest`) | sem bloco `planned` em revisão (`D3`, `N7l'`) |
| Front (Vitest) | selo no dia com treino visível e no dia sem treino; aviso no `WorkoutAnalysisCard`; adapter propaga `prescricaoEmRevisao` |
| E2E (Playwright) | atleta vê a análise `PENDING` e `COMPLETED` do treino em revisão com aviso, e a comparação volta após a aprovação (`D3`, `N7l`) |

## Rollback

Reverter os merges de backend e front. As colunas da `V124` podem ficar: são nulas, não são lidas pelo
código anterior e não bloqueiam escrita.
