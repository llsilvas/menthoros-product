# Design: fix-weekly-close-jump-reason

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-pulo-declarado-20261220. Mostra as
> opções de cada pergunta aberta e onde cada uma toca o código. **Nenhuma decisão está tomada aqui:**
> Q1 a Q4, Q6 e Q7 são do fundador (ver `proposal.md`). Linhas conferidas em backend `develop`
> `4596100` e front `develop` `afeb5d7`. Revisado em 2026-12-21 (revisão de produto e pre-mortem):
> marcador da declaração = `pulado_em`; Q8 a Q10 acrescentadas no `proposal.md`.
> **2026-12-21, respostas do fundador (HND-decisoes-onda-atleta-20261221):** D2 = opção A (derivar);
> D3 = expor a contagem ao lado do número (Q6), sem crédito (Q3); D4 = motivo visível, `DOR` marcado,
> declarado fora da razão "não cumprido" e dentro do limiar (Q9); D5 = rótulo "sem registro" (Q8);
> D1 = segunda declaração sobrescreve o motivo e mantém `pulado_em` (Q10). A janela de D1 (Q1) está
> em conflito com o código: o fechamento do plano (`CONCLUIDO`) não é o domingo — ocorre sob demanda
> a partir do `semanaFim` ou no fallback em `semanaFim` + 3 dias
> (`EncerramentoSemanaServiceImpl.java:140-142`, `EncerramentoSemanaScheduler.java:38`); pendente.
> **2026-12-22:** Q1 decidida — a janela de D1 fecha na data `semanaFim` (fim do domingo, no "hoje"
> do atleta), não no evento `CONCLUIDO`; o buraco de até 3 dias até o encerramento é risco aceito
> (R8). Q10 confirmada. Pre-mortem do Codex incorporado no `proposal.md` (R9 a R15); Q11 (DOR abaixo
> do corte da fila, D4), Q12 (plano `CONCLUIDO` antes do domingo, D1) e Q13 (plano reaberto, D1) abertas.
> **2026-12-22, DoR:** Q11, Q12 e Q13 decididas pelo fundador, todas opção (a) — ver D1 e D4.
> **2026-12-22, DoR rodada 1:** D-STATUS (fundador) — `PENDENTE` declarado vira `PERDIDO` na hora,
> sem recalcular o plano; contrato do endpoint (E5) em D1; N7 e R7 ajustados em D1/D2.
> **2026-12-22, passada Codex do DoR (sobre `0d04c798`, NOT READY, 4 Major e 2 Minor, todos
> confirmados no código):** quarto escritor de `REALIZADO` (D2), "hoje" do servidor (E6, D1), R7
> restrito a `hoje >= semanaFim` (D1), "sem registro" de hoje renderizado (E7, D5); Q14 (semana
> corrente com a próxima aprovada) e Q15 (precedência no painel do treinador) abertas para o fundador.
> **2026-12-22, fundador:** Q14 e Q15 decididas, ambas (a) — ver D5.

## D1. Escrita da declaração retroativa (Q1)

**Rodada 1 do DoR (2026-12-22) — status e contrato decididos; prevalecem sobre o texto de opções
abaixo.**

Status (D-STATUS, fundador): `PENDENTE` → `PERDIDO` na hora, gravando `pulado_em` e motivo, como
`pularHoje` (`AtletaTreinoHojeServiceImpl.java:72-74`). `PERDIDO` sem declaração → continua `PERDIDO`,
grava `pulado_em` e motivo. `PERDIDO` já declarado → só o motivo muda, o primeiro `pulado_em` fica
(Q10). Em nenhum caso a declaração chama `marcarTreinosPerdidos` ou `atualizarStatusDoPlano`
(`TreinoServiceImpl.java:244-265`, `:504`): grava só o treino (`treinoPlanejadoRepository.save`), e o
status e a versão do plano não mudam (Q12).

Contrato (E5, padrão do `pularHoje`, `AtletaTreinoController.java:103-122`):

- `POST /api/v1/atletas/me/treinos/{treinoPlanejadoId}/pular`, no mesmo controller;
  `@PreAuthorize("hasAnyRole('ATLETA','ADMIN')")`; atleta resolvido por
  `atletaProgressService.resolverAtletaIdAtual()` (nunca por parâmetro).
- Corpo: `PularTreinoInputDto` reaproveitado, opcional (`@RequestBody(required = false)`), `motivo`
  opcional.
- Resposta 200: `TreinoPlanejadoOutputDto` do treino gravado (o tipo que a agenda já consome; o front
  troca a linha sem refetch). Se o mapeamento custar mais que um refetch, 204 e o front invalida o
  plano — escolha do implementador, desde que o 3.3 passe.
- Erros: 400 motivo fora da lista; 401; 403 sem papel; 404 atleta não encontrado, ou treino
  inexistente, de outro atleta/tenant, de plano não visível (`VISIVEL_AO_ATLETA`) ou congelado
  (`TREINO_VISIVEL_AO_ATLETA`) — a busca por id já aplica os predicados, como `planejadoDeHoje`, e não
  revela existência; 422 (`DomainRuleViolationException`) fora da janela (`hoje(atleta) >
  semanaFim`), data do treino depois de hoje, ou estado `REALIZADO`/`CONCLUIDO`/`PARCIAL`; 409 segunda
  perda do conflito otimista (R7).
- Busca: método novo em `TreinoPlanejadoRepository` por id + atleta + tenant com
  `VISIVEL_AO_ATLETA` e `TREINO_VISIVEL_AO_ATLETA`, os mesmos fragmentos de
  `findVisiveisParaAtletaNoPeriodo` (`:82-85`).
- `pularHoje` continua com rota e contrato próprios; passa a ter a guarda de `PARCIAL` (E3) e a manter
  o primeiro `pulado_em` (task 2.9). Declarar pelo endpoint novo o treino `PENDENTE` de hoje tem
  resultado idêntico ao `pularHoje`: `PERDIDO`, `pulado_em` e motivo, plano intacto.
- Data do treino depois de `hoje(atleta)`: 422, sem gravar (spec, cenário "treino futuro").
- **Fonte do "hoje" (E6, passada Codex do DoR, C4):** a janela é sempre
  `hojeResolver.hojeDe(atleta)` no servidor. O front não decide a fronteira pela data do aparelho
  (`buildWeekAgenda.ts:101`): `PlanoSemanalOutputDto` ganha o campo aditivo `hoje` (hoje do atleta),
  preenchido em `buscarPlanoPorAtleta` quando `apenasAprovados` (`PlanoServiceImpl.java:358-376`), e a
  agenda chama `buildWeekAgenda(plano, plano.hoje)`, com a data do aparelho só quando o campo falta
  (API antiga). A entrada é oferecida quando `data < hoje <= semanaFim` no `hoje` do servidor; o 422
  continua sendo a palavra final, e o front, ao recebê-lo, mostra o erro e recarrega o plano.

Hoje só existe `pularHoje` (`AtletaTreinoHojeServiceImpl.java:61-83`), que busca o planejado de hoje
visível ao atleta (`planejadoDeHoje`, `:85`, via `findVisiveisParaAtletaNoPeriodo`) e recusa só
`REALIZADO`/`CONCLUIDO` (`:67-68`), grava `PERDIDO` na hora, `motivo_pulo` como veio (o motivo é
opcional, `PularTreinoInputDto.java:7`, então pode ser nulo) e sempre `pulado_em` (`:72-74`). Opções
de contrato:

- **Endpoint por treino:** `POST /me/treinos/{treinoPlanejadoId}/pular` com motivo; valida dono,
  visibilidade e janela no serviço. O de hoje vira caso particular.
- **Parâmetro de data no existente:** `.../hoje/pular?data=` mantém um endpoint, mas o nome "hoje"
  passa a mentir.

Estados de origem aceitos dependem da Q1:

| Janela (Q1) | Aceita `PENDENTE` passado | Aceita `PERDIDO` sem motivo (já fechado) | Toca plano `CONCLUIDO` |
|---|---|---|---|
| Resto da semana / até o fechamento (rec. CPO) | sim | não (o fechamento encerra a janela) | não |
| N dias | sim | sim, se dentro de N | só grava motivo, nunca reabre (N5) |

Recusas em qualquer opção: `REALIZADO`, `CONCLUIDO`, `PARCIAL` (N2; a mesma transição que
`fix-athlete-partial-execution` proíbe no pulo de hoje), plano fora de `VISIVEL_AO_ATLETA` (N4).
**A recusa de `PARCIAL` é guarda nova** (R5): reaproveitar `pularHoje` como está aceitaria `PARCIAL`.
Duplicada (N3): um único `pulado_em` e um motivo por treino, sem estado novo; se a segunda declaração
sobrescreve o motivo ou é ignorada depende da Q10 (a versão anterior deste texto dava "sobrescreve"
como fato). O vínculo posterior de um realizado já limpa o pulo (`TreinoPlanejado.limparPulo`,
`:107-110`).

Disputa com o fechamento (R7, decidida em 2026-12-22, task 0.10; ajustada na rodada 1 do DoR com
D-STATUS): **a declaração prevalece dentro da janela.** A disputa é declaração `PENDENTE`→`PERDIDO` ×
encerramento `PENDENTE`→`PERDIDO`. As duas gravam o treino pela entidade (a declaração com `save`; o
encerramento com `marcarTreinosPerdidos` → `saveAll`), não por update em lote, então o UPDATE é
versionado pelo `@Version` (`TreinoPlanejado.java:33`) e a transação que commita depois falha com
`ObjectOptimisticLockingFailureException`.

- Declaração commita primeiro: o treino fica `PERDIDO` com `pulado_em`; o encerramento falha e a
  transação do plano volta. Sob demanda de um plano, 409 ao treinador (handler existente); lote e
  fallback automático registram a falha do plano e o reprocessam na próxima execução. No reprocesso o
  treino não é selecionado (`findPendentesAteHojeDoPlano` e o filtro em memória de
  `EncerramentoSemanaServiceImpl.java:193` só passam `PENDENTE`) e a declaração fica intacta (N7).
  O plano só fecha se o reprocesso roda com `hoje >= semanaFim` (`semanaTerminou`, `:259-261`).
  Antes disso o status do plano não muda (passada Codex do DoR, C6): com o último `PENDENTE` já
  declarado, `marcarTreinosPerdidos` recebe lista vazia e retorna sem `atualizarStatusDoPlano`
  (`TreinoServiceImpl.java:497-499`), e o plano pode seguir `EM_ANDAMENTO` com todos os treinos
  finalizados até o encerramento depois do `semanaFim` — coerente com D-STATUS. A promessa vale só sem
  outro `PENDENTE` elegível: havendo um, o reprocesso o finaliza e o recálculo
  (`TreinoServiceImpl.java:504` → `:258`) pode concluir o plano antes do `semanaFim`. O `hoje` do
  encerramento é o de `America/Sao_Paulo` (`EncerramentoSemanaServiceImpl.java:47`, `:269`); o da
  janela é `hojeResolver.hojeDe(atleta)`. Nada muda no encerramento.
- Encerramento commita primeiro: a declaração falha no commit. O serviço da declaração retenta **uma
  vez em transação nova** (orquestração fora do método `@Transactional`, com `TransactionTemplate`:
  a exceção sai no commit e o contexto da tentativa falha não serve mais), relê o treino — agora
  `PERDIDO` sem declaração — e reaplica as mesmas validações; pela janela em data (Q1, Q12) e pelo A1,
  grava só `pulado_em` e motivo e mantém `PERDIDO`. Segunda perda: 409, o atleta repete.
- A retentativa reaplica a validação inteira (janela, estado, visibilidade): se nesse intervalo o
  treino virou `REALIZADO`/`PARCIAL` ou saiu da janela, a recusa é a de sempre, não um 409.

Com a Q1 em data (2026-12-22), a validação da janela é `hoje(atleta) <= plano.semanaFim`, sem ler o
status do plano. Decididos em 2026-12-22: plano `CONCLUIDO` antes do fim do `semanaFim` **aceita**
(Q12 (a)); a declaração só grava o treino, o plano não muda de status e não há lock no plano (R11 sem
efeito: a janela não lê o status do plano). Plano reaberto (Q13 (a)): a busca do treino usa os dois
predicados de visibilidade, `VISIVEL_AO_ATLETA` (plano) e `TREINO_VISIVEL_AO_ATLETA`
(`revisaoPendente = false`), como `planejadoDeHoje`; treino congelado é recusado.

## D2. Representação do estado (Q2)

| Opção | O que muda | Custo |
|---|---|---|
| A. Derivar de `PERDIDO` + `pulado_em` (rec. CPO; motivo como detalhe) | nada no enum; leitores passam a olhar `pulado_em` | sem migration; segue o vocabulário fixado pela Q1 de `fix-athlete-partial-execution` |
| B. Valor `PULADO` no enum | `TreinoExecucaoStatus` e todo leitor de `status_treino` | migration de dado/constraint; colide com as outras changes da onda |

Marcador: `pulado_em is not null`, não `motivo_pulo` — o motivo é opcional e uma declaração sem
motivo sumiria (R6). **Definição única (rodada 1 do DoR): declarado = `pulado_em` não nulo**, em todo
leitor (resposta, tela, fila, contagem da aderência, métrica 5.1), sem combinar com o status: todo
caminho de declaração grava `PERDIDO` junto (D-STATUS) e todo caminho para `REALIZADO` chama
`limparPulo` (task 1.15). São **quatro** escritores de `REALIZADO` no planejado (conferido em backend
`develop` `621e6fd`, passada Codex do DoR, C1): `ManualReconciliationServiceImpl.java:90-91`,
`ReconciliationDecisionExecutor.java:127-128` e `TreinoServiceImpl.java:664-665` já limpam;
`TreinoServiceImpl.finalizarTreinoPlanejadoSeAplicavel` (`:177-181`, chamado por `addTreino` em `:163`,
o registro de realizado com `treinoPlanejadoId`) **não limpa** e passa a chamar `limparPulo` (task 2.13).

Fechamento sobre treino declarado (N7, reescrito na rodada 1 do DoR): com D-STATUS a declaração já
deixa o treino `PERDIDO`, e `finalizarPendentes` só seleciona `PENDENTE`
(`EncerramentoSemanaServiceImpl.java:190-193`); o fechamento não toca o treino declarado, que sai com
status, `pulado_em` e motivo iguais. O caso "declarado e ainda `PENDENTE`" não ocorre mais.

Leitores a ajustar em qualquer opção: `dayStatus.ts:25` (e o tipo `TreinoPlanejado` do front, que
ainda não tem `motivoPulo` nem `puladoEm`; o DTO já tem, `TreinoPlanejadoOutputDto.java:117` e `:120`), `selectTodayState.ts:23`,
`WeekOverviewCard.tsx:30`, `WeekAgendaRow.tsx:50`, e a fila (D4).

## D3. Aderência (Q3, Q6)

`AdherenceCalculator` conta pelo vínculo (`:73`, `:107`) e não lê status nem motivo. Com a Q3 em "não
vira crédito", o número não muda. A Q6 escolhe entre:

- **Expor ao lado:** a saída da aderência ganha a contagem de pulos declarados no período (campo novo
  no DTO, leitura de `pulado_em`), sem entrar no denominador nem no numerador.
- **Nada na aderência:** a distinção fica só na tela (D5) e na fila (D4); o A3 se cumpre pelo teste
  de que o número não muda.

## D4. Fila do treinador (A8)

`CoachAttentionQueueServiceImpl.java:289` filtra `PERDIDO || PARCIAL`; a razão é montada em
`CoachAttentionSignalEvaluator.java:143` e a fonte em `:147`. Para A8 a contagem separa `PERDIDO`
declarado (`pulado_em`) do não declarado, e a razão nomeia os dois. Se o pulo declarado continua
pesando no limiar do sinal (só com razão própria) ou sai do limiar, e se o motivo (ex. `DOR`) aparece
para o treinador, é a Q9; a recomendação do handoff (seção 3)
é que o treinador decida diferente nos dois casos (cobrar × ajustar a semana). As mesmas linhas são
tocadas por `fix-athlete-partial-execution` (PARCIAL).

Corte da fila (R9): o item só é exibido com severidade ALTA ou mais
(`CoachAttentionQueueServiceImpl.java:72`, `:128`). Com a Q9 (declarado no limiar), 1 pulo com `DOR` +
1 falta dá MEDIA e o item não aparece; como fazer o `DOR` chegar é a Q11.

Q11 decidida em 2026-12-22, opção (a): novo valor em `MotivoAtencao` (nome de trabalho `PULO_DOR`,
peso acima de `ADERENCIA`) e um método no `CoachAttentionSignalEvaluator` que recebe os pulos
declarados com `DOR` da janela de 14 dias (já carregados no mesmo filtro de `contarNaoCumpridos`, sem
query nova) e devolve sinal ALTA com a data de cada um como evidência. `montarItem` já consolida um
item por atleta: o sinal novo vira o principal e `ADERENCIA` (Q9, inalterada) fica em `motivos`. A
evidência do dia com `DOR` é emitida só pelo sinal novo, para não aparecer duas vezes. Consumidores do
enum: `SugestaoCoachGeneratorJob` (entra em `MOTIVOS_IGNORADOS`, como `DOR_RECORRENTE`; sem isso loga
"sem mapeamento") e o front do treinador (`types/Coach.ts`, `REASON_LABEL`, `MOTIVO_TEXTO`,
`MOTIVOS_DE_ENGAJAMENTO` em `coachInboxHelpers.ts`). O enum não é persistido (nenhuma migration o
cita). O front com o motivo novo vai a `main` junto ou antes do backend (R9).

## D5. Entrada no front (A6, A7)

A agenda do plano já abre o detalhe do dia (`AthletePlanPage.tsx:117-121`, `WorkoutDetailDrawer`). A
entrada natural é uma ação "Pulei este treino" no detalhe (ou na linha) para dia passado dentro da
janela, reaproveitando o `SkipWorkoutDialog` do pulo de hoje. O rótulo do não executado sem
declaração sai de `'pulado'` para um status próprio no `DayStatus` (texto conforme Q2 e Q8; a Q8
pesa o caso do dia com atividade sem vínculo, em que o atleta treinou). Rodada 1 do DoR (E4): o
declarado fica com o `'pulado'` existente, rótulo "pulado" seguido do motivo de
`MOTIVO_PULO_LABELS` ("pulado · dor"); sem motivo, só "pulado". O não declarado ganha o status novo
com o texto "sem registro" (Q8).

Pre-mortem de 2026-12-22: treino passado sem etapas e sem realizado só expande a linha
(`WeekAgendaRow.tsx:60-66`), então a ação precisa existir na linha expandida e no drawer (R14). O
hero lê `AtletaHomeDto.ProximoTreino`, que ganha `puladoEm` (R12). A contagem de pulos da Q6 vai em
`AderenciasSemanalDto` e aparece no `AdherenceBlock` do atleta (R15).

Passada Codex do DoR (2026-12-22, sobre `0d04c798`):

- **Renderização do "sem registro" de hoje (C3, E7).** O treino de hoje pode ficar `PERDIDO` sem
  declaração (encerramento no próprio `semanaFim` marca o `PENDENTE` de hoje,
  `EncerramentoSemanaServiceImpl.java:193-197`; `marcarTreinoPerdido`). A Home só renderiza os estados
  que conhece (`AthleteHomePage.tsx:310-323`) e `AthleteWorkoutPage.tsx:65-71` mostra
  `TodaySkippedCard` ("Hoje você pulou") para todo `PERDIDO`. `selectTodayState` ganha o estado
  `SEM_REGISTRO` (`PERDIDO` sem `puladoEm`), e as duas páginas o renderizam com o `TodaySkippedCard`
  em variante "sem registro" (sem linha de motivo, mesmo CTA "Registrar treino"); `'PULADO'` e "Hoje
  você pulou" só com `puladoEm`. Nenhum texto novo além de "sem registro" (E4, Q8).
- **Semana corrente com a próxima aprovada (C2, Q14 decidida (a)).** `buscarPlanoPorAtleta` devolve só o
  plano visível de `semanaInicio` mais recente (`PlanoServiceImpl.java:366-371`); o
  `selectAthletePlan` do front prefere a semana que contém hoje, mas recebe um plano só
  (`useAthletePlan.ts:29`). Aprovada a semana seguinte antes do domingo, a agenda mostra a próxima e
  os treinos da semana corrente saem da entrada de declaração com a janela aberta. A forma de
  garantir o acesso muda o que o atleta vê e é a Q14 do `proposal.md`. Decisão: em
  `buscarPlanoPorAtleta` com `apenasAprovados`, o backend prefere, entre os visíveis, o plano que
  contém `hojeResolver.hojeDe(atleta)` e cai no mais recente só sem ele. Contrato e front inalterados;
  a leitura do treinador não muda. No fim de semana a agenda não mostra o plano novo (custo aceito).
- **Precedência no painel do treinador (C5, Q15 decidida (a)).** `resolvePrimaryAction`
  (`coachInboxHelpers.ts:99-107`) dá "Aprovar plano" a todo plano `AGUARDANDO_REVISAO` antes dos
  motivos de conversa — hoje também para `DOR_RECORRENTE`. Com a Q13 (a), plano reaberto + `PULO_DOR`
  é possível. Decisão: "Aprovar plano" segue vencendo, o `PULO_DOR` aparece no item; sem plano em
  revisão, "Contatar atleta". `resolvePrimaryAction` não muda.

## Fora deste design

A pergunta de fechamento da semana ao atleta (handoff, seção 8; Q5, candidata a Gate 3) e o
fechamento com aprovação (Q4).
