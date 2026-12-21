# Design: fix-weekly-close-jump-reason

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-pulo-declarado-20261220. Mostra as
> opções de cada pergunta aberta e onde cada uma toca o código. **Nenhuma decisão está tomada aqui:**
> Q1 a Q4, Q6 e Q7 são do fundador (ver `proposal.md`). Linhas conferidas em backend `develop`
> `4596100` e front `develop` `afeb5d7`.

## D1. Escrita da declaração retroativa (Q1)

Hoje só existe `pularHoje` (`AtletaTreinoHojeServiceImpl.java:61-83`), que busca o planejado de hoje
visível ao atleta (`planejadoDeHoje`, `:85`, via `findVisiveisParaAtletaNoPeriodo`) e recusa só
`REALIZADO`/`CONCLUIDO` (`:67-68`). Opções de contrato:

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
Idempotência (N3): segunda declaração sobrescreve o motivo, sem novo estado. O vínculo posterior de
um realizado já limpa o pulo (`TreinoPlanejado.limparPulo`, `:107-110`).

## D2. Representação do estado (Q2)

| Opção | O que muda | Custo |
|---|---|---|
| A. Derivar de `PERDIDO` + `motivo_pulo` (rec. CPO) | nada no enum; leitores passam a olhar `motivo_pulo` | sem migration; segue o vocabulário fixado pela Q1 de `fix-athlete-partial-execution` |
| B. Valor `PULADO` no enum | `TreinoExecucaoStatus` e todo leitor de `status_treino` | migration de dado/constraint; colide com as outras changes da onda |

Leitores a ajustar em qualquer opção: `dayStatus.ts:25` (e o tipo `TreinoPlanejado` do front, que
ainda não tem `motivoPulo`; o DTO já tem, `TreinoPlanejadoOutputDto.java:117`), `selectTodayState.ts:23`,
`WeekOverviewCard.tsx:30`, `WeekAgendaRow.tsx:50`, e a fila (D4).

## D3. Aderência (Q3, Q6)

`AdherenceCalculator` conta pelo vínculo (`:73`, `:107`) e não lê status nem motivo. Com a Q3 em "não
vira crédito", o número não muda. A Q6 escolhe entre:

- **Expor ao lado:** a saída da aderência ganha a contagem de pulos declarados no período (campo novo
  no DTO, leitura de `motivo_pulo`), sem entrar no denominador nem no numerador.
- **Nada na aderência:** a distinção fica só na tela (D5) e na fila (D4); o A3 se cumpre pelo teste
  de que o número não muda.

## D4. Fila do treinador (A8)

`CoachAttentionQueueServiceImpl.java:289` filtra `PERDIDO || PARCIAL`; a razão é montada em
`CoachAttentionSignalEvaluator.java:143` e a fonte em `:147`. Para A8 a contagem separa `PERDIDO` com
motivo dos sem motivo, e a razão nomeia os dois. Se o pulo declarado continua pesando no limiar do
sinal (só com razão própria) ou sai do limiar é parte da decisão; a recomendação do handoff (seção 3)
é que o treinador decida diferente nos dois casos (cobrar × ajustar a semana). As mesmas linhas são
tocadas por `fix-athlete-partial-execution` (PARCIAL).

## D5. Entrada no front (A6, A7)

A agenda do plano já abre o detalhe do dia (`AthletePlanPage.tsx:117-121`, `WorkoutDetailDrawer`). A
entrada natural é uma ação "Pulei este treino" no detalhe (ou na linha) para dia passado dentro da
janela, reaproveitando o `SkipWorkoutDialog` do pulo de hoje. O rótulo do não executado sem
declaração sai de `'pulado'` para um status próprio no `DayStatus` (texto conforme Q2).

## Fora deste design

A pergunta de fechamento da semana ao atleta (handoff, seção 8; Q5, candidata a Gate 3) e o
fechamento com aprovação (Q4).
