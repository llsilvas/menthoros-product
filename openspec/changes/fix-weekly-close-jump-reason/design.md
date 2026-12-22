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

## D1. Escrita da declaração retroativa (Q1)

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

Disputa com o fechamento (R7, decidida em 2026-12-22, task 0.10): **a declaração prevalece dentro da
janela.** O encerramento grava o treino pela entidade (`marcarTreinosPerdidos` → `saveAll`), não por
update em lote, então o UPDATE é versionado pelo `@Version` (`TreinoPlanejado.java:33`) e a transação
que commita depois falha com `ObjectOptimisticLockingFailureException`.

- Declaração commita primeiro: o encerramento falha e a declaração fica. Sob demanda de um plano, 409
  ao treinador (handler existente); lote e fallback automático registram a falha do plano e o
  reprocessam na próxima execução, quando o treino vira `PERDIDO` com `pulado_em`/motivo preservados
  (N7). Nada muda no encerramento.
- Encerramento commita primeiro: a declaração falha no commit. O serviço da declaração retenta **uma
  vez em transação nova** (orquestração fora do método `@Transactional`, com `TransactionTemplate`:
  a exceção sai no commit e o contexto da tentativa falha não serve mais), relê o treino — agora
  `PERDIDO` sem declaração — e reaplica as mesmas validações; pela janela em data (Q1, Q12) e pelo A1,
  grava `pulado_em` e motivo e mantém `PERDIDO`. Segunda perda: 409, o atleta repete.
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
motivo sumiria (R6).

Declarado e ainda `PENDENTE` no fechamento (N7): na opção A, `finalizarPendentes` o marca `PERDIDO`
e `marcarTreinosPerdidos` (`TreinoServiceImpl.java:500`) só troca o estado, então `pulado_em` e
`motivo_pulo` sobrevivem — o teste prende isso; na opção B, o fechamento não pode rebaixar o valor
próprio a `PERDIDO`. Com o fluxo atual de `pularHoje` (grava `PERDIDO` na hora) o caso não ocorre; ele
aparece se a declaração retroativa não mudar o estado.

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
pesa o caso do dia com atividade sem vínculo, em que o atleta treinou).

Pre-mortem de 2026-12-22: treino passado sem etapas e sem realizado só expande a linha
(`WeekAgendaRow.tsx:60-66`), então a ação precisa existir na linha expandida e no drawer (R14). O
hero lê `AtletaHomeDto.ProximoTreino`, que ganha `puladoEm` (R12). A contagem de pulos da Q6 vai em
`AderenciasSemanalDto` e aparece no `AdherenceBlock` do atleta (R15).

## Fora deste design

A pergunta de fechamento da semana ao atleta (handoff, seção 8; Q5, candidata a Gate 3) e o
fechamento com aprovação (Q4).
