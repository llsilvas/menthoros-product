# Design: fix-athlete-partial-execution

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-parcial-execucao-20261220. Mostra as
> opções de cada pergunta aberta e onde cada uma toca o código. Linhas conferidas em backend `develop`
> `4596100` e front `develop` `afeb5d7`.
>
> **2026-12-21:** o fundador decidiu Q1 a Q8 (HND-decisoes-onda-atleta-20261221). Cada seção abaixo
> marca a opção escolhida; as demais ficam como registro. Pendentes para o DoR: regra concreta do
> re-match de `PARCIAL` (D6), sinal `ADERENCIA` só com `PARCIAL` na janela (D3), valor de `PARCIAL` sem
> fração (D2) e desenho da coluna (D2, task 0.3).

## D1. Conclusão fecha o planejado

"Concluí o treino" deixa de navegar ao log manual (`AthleteWorkoutPage.tsx:132`, asserção em
`AthleteWorkoutPage.test.tsx:69`) e chama uma escrita de conclusão no backend, que grava o estado no
`TreinoPlanejado` e cria o `TreinoRealizado` com `treino_planejado_id`. A escrita é idempotente por
planejado (N2) e respeita a regra de visibilidade canônica `PlanoSemanalRepository.VISIVEL_AO_ATLETA` (A5, A5b, N1). O match
manual (`findFirstForManualMatch`, `TreinoPlanejadoRepository.java:158`) já vincula sob essa regra
(`TreinoServiceImpl.java:654`); o que falta nele é atualizar o estado do planejado. A idempotência
(N2) não vem do `save` atual nem do `@Version` do planejado: precisa ser por planejado, devolvendo o
realizado existente (R6). A fusão com a importação do mesmo treino é a parte de maior risco (R5).

## D2. Representação do parcial (Q1)

| Opção | O que grava | Custo | Efeito nos leitores |
|---|---|---|---|
| A. Só o estado | `PARCIAL` no planejado | nenhum campo novo | a aderência não sabe "quanto"; R2 continua |
| B. Estado + fração (recomendação do CPO) | `PARCIAL` + fração (etapas concluídas ÷ total, ou duração feita ÷ planejada) | campo novo ou derivado do realizado; P2 diz se precisa migration | a aderência pode ler a fração; a fila pode separar parcial de perdido |

Se a fração for derivável do `TreinoRealizado` vinculado (duração feita contra a planejada), B não
exige coluna nova. Etapas concluídas exigem o atleta marcar etapas, o que pesa na tela. Conferir na
0.3.

**Decidido (Q1, 2026-12-21): B.** Fração = etapas concluídas ÷ etapas planejadas; sem etapas no
planejado, duração feita ÷ prescrita; ausente quando o prescrito é zero. Declarada pelo atleta na tela
(Q7), sem inferência. Como nenhum campo guarda etapas concluídas (`EtapaTreino` sem campo de
conclusão), a fração é persistida em coluna nova aditiva; onde e com que tipo, na 0.3. Nada novo no
enum. Pendente: quanto um `PARCIAL` sem fração vale nos leitores (N10).

## D3. Qual leitor manda (Q2)

Hoje, para o mesmo treino parcial:

- aderência diária (`MetricasAdesaoService.java:114-140`) conta 1 realizado = 100% do dia;
- fila (`CoachAttentionQueueServiceImpl.java:289`, `CoachAttentionSignalEvaluator.java:143`) conta como
  não cumprido;
- `AdherenceCalculator` (`:72`, `:106`, `:153`) conta o vinculado que entra na carga como cumprido
  inteiro, em quatro semanas, semanal e progressão.

Qualquer opção abaixo precisa dizer o que acontece nos três.

Formas de cumprir A7, cada uma com a exceção que a proposal exige declarar:

1. **A aderência passa a ler o estado** (e a fração, com B). Exceção ao "não altera fórmula de
   aderência". A fila fica como está.
2. **A fila deixa de contar `PARCIAL`** como não cumprido. Exceção no leitor da fila, e encosta na
   proposta derivada (seção 8 do handoff), que está fora desta change.
3. **Os dois leitores mudam**: aderência lê a fração, fila conta só `PERDIDO`. É a recomendação do CPO
   somada à seção 8; maior, e metade dela é Gate 3.

**Decidido (Q2, 2026-12-21):** opção 1 ampliada ao `AdherenceCalculator`, com ajuste na razão da
fila. Aderência diária (`MetricasAdesaoService`) e `AdherenceCalculator` (`:72`, `:106`, `:153`) leem a
fração: é a exceção declarada ao "não altera fórmula de aderência". A fila conta `PERDIDO` e `PARCIAL`
separados na mesma razão, e o `PARCIAL` sai do "não cumprido" (`contarNaoCumpridos`,
`CoachAttentionQueueServiceImpl.java:286-291`; razão em `CoachAttentionSignalEvaluator.java:143`). O
sinal próprio do parcial é a derivada D1 (Gate 3, fora). Pendente para o DoR: se só `PARCIAL` na
janela ainda dispara `ADERENCIA` e se pesa na severidade (`:137-141`).

## D4. Importação (Q3)

`IntervalsIcuActivityMapper.java:87` carimba `REALIZADO` sem conhecer o planejado. Opções:

- **Cortar (recomendação do CPO; decidido na Q3, 2026-12-21):** a importação continua `REALIZADO` e só
  ganha o vínculo quando casar com o planejado da data. A8 cumprido pela declaração. Sem regra nova de
  classificação.
- **Critério de parcial:** precisa de um limiar declarado (ex.: duração importada abaixo de X% da
  planejada) e de testes por fonte. Abre perguntas de calibração que esta change não tem.

## D5. Passo de relato na conclusão direta (Q4)

O relato completo hoje só existe no log manual (`TreinoServiceImpl.java:645-650`), e o readiness lê o RPE do
último realizado (`AtletaProgressServiceImpl.java:176-182`). Opções que cumprem A9:

- **Mesma tela:** depois do toque, a própria tela pede o RPE e os quatro sinais (pulável).
- **Passo seguinte:** a conclusão grava e abre o relato como passo opcional; o realizado aceita o
  relato depois. Já existe o "Como foi?" (`FeedbackTreinoInputDto`, gravado por
  `AtletaTreinoFeedbackServiceImpl`), mas só com RPE, sensações e comentário: estendê-lo com os quatro
  sinais é parte da opção.

**Decidido (Q4, 2026-12-21): mesma tela**, opcional e sem bloquear a conclusão; e o "Como foi?"
passa a aceitar os cinco sinais (RPE, dor, fadiga, sono, recuperação). As colunas já existem em
`TreinoRealizado` (`:93-107`); muda o `FeedbackTreinoInputDto` (hoje RPE obrigatório, sensações,
comentário) e o `AtletaTreinoFeedbackServiceImpl` (`:59-61`). Sem migration.

Nas duas, um realizado sem RPE não pode ser estado final silencioso: o readiness mostra o fator como
ausente, não como zero. E o readiness precisa de uma seleção determinística do RPE: hoje pega o último
realizado por data, sem desempate no mesmo dia (R7).

## D6. Re-match manual com `PARCIAL` (acréscimo do CPO)

`registrarTreinoManualAtleta` chama `findFirstForManualMatch` com elegíveis `PENDENTE` e `PERDIDO`
(`TreinoServiceImpl.java:632-635`); ao casar, grava `REALIZADO` e limpa o pulo (`:664-666`). A consulta
exige `tp.treinoRealizado IS NULL` (`TreinoPlanejadoRepository.java:151`). Requisito: o re-match não
trata `PARCIAL` como `PERDIDO` nem o promove a `REALIZADO` perdendo a fração. **A regra concreta não
foi decidida pelo fundador: pendente para o DoR.** Este design não escolhe.

## Fora deste design

Separar o sinal de atenção do parcial (derivada D1, candidata a Gate 3 (T2), sem change aberta). A
fração na leitura do treinador (Q8: adiada). O limiar de fechamento do gap (Q6, decidido; só afeta a
validação pós-deploy).
