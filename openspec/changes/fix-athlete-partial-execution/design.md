# Design: fix-athlete-partial-execution

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-parcial-execucao-20261220. Mostra as
> opções de cada pergunta aberta e onde cada uma toca o código. Linhas conferidas em backend `develop`
> `4596100` e front `develop` `afeb5d7`.
>
> **2026-12-21:** o fundador decidiu Q1 a Q8 (HND-decisoes-onda-atleta-20261221). Cada seção abaixo
> marca a opção escolhida; as demais ficam como registro. Pendentes para o DoR: regra concreta do
> re-match de `PARCIAL` (D6), sinal `ADERENCIA` só com `PARCIAL` na janela (D3), valor de `PARCIAL` sem
> fração (D2) e desenho da coluna (D2, task 0.3).
>
> **2026-12-22:** o fundador aceitou o pacote técnico do DoR (a)-(f), registrado como D7 a D12 no fim
> deste design. Os pendentes acima ficam resolvidos ali; aberta só a task 0.2c (ver D12).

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
enum. Coluna e tipo: D10. `PARCIAL` sem fração nos leitores: D9 (vale 0,5).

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
sinal próprio do parcial é a derivada D1 (Gate 3, fora). Sinal e severidade com só `PARCIAL` na
janela: D8. Soma da fração e arredondamento: D12.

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
trata `PARCIAL` como `PERDIDO` nem o promove a `REALIZADO` perdendo a fração. Regra concreta: D7.

## Decisões do DoR (2026-12-22, pacote (a)-(f) aceito pelo fundador)

Linhas conferidas em backend `develop` `621e6fd`.

### D7. Re-match não casa com `PARCIAL` (a)

`PARCIAL` fica fora dos `statusesElegiveis` de `findFirstForManualMatch`, que seguem `PENDENTE` e
`PERDIDO` (`TreinoServiceImpl.java:632-633`; hoje o `PARCIAL` já não está na lista, e a regra passa a
ser declarada e testada). O registro manual posterior na mesma data e tipo é gravado sem vínculo, como
avulso; o planejado mantém `PARCIAL` e a fração. Como D11 deixa o parcial sem realizado vinculado, o
filtro `tp.treinoRealizado IS NULL` (`TreinoPlanejadoRepository.java:151`) não o exclui: a exclusão é
pelo status. Cobre R11 e N9.

### D8. `PARCIAL` sozinho não dispara `ADERENCIA` (b)

`avaliarAderencia` (`CoachAttentionSignalEvaluator.java:137-147`) dispara e gradua a severidade
(≥3 `ALTA`, 1-2 `MEDIA`) só por `PERDIDO`. Janela com `PARCIAL` e nenhum `PERDIDO`: sem sinal. Com
sinal disparado por `PERDIDO`, a razão lista `PERDIDO` e `PARCIAL` separados (D3), e o `PARCIAL` não
soma na severidade. Muda a entrada de `contarNaoCumpridos`
(`CoachAttentionQueueServiceImpl.java:286-291`), que hoje soma os dois.

### D9. `PARCIAL` sem fração vale 0,5 (c)

Com `fracao_execucao` nula (prescrito zero, N10), aderência diária e `AdherenceCalculator` contam o
treino como 0,5 cumprido. A coluna continua nula: o 0,5 é regra de leitura, não valor gravado.

### D10. Coluna da fração (d)

`ALTER TABLE tb_treino_planejado ADD COLUMN fracao_execucao NUMERIC(4,3) NULL`, migration
`V126` (V125 é a última em `develop`; nenhuma change ativa reivindica V126). Aditiva, sem default e
sem backfill: só `PARCIAL` declarado depois do deploy tem valor. Faixa esperada 0 a 1 (escala 3 cabe
1,000). Rollback do código: a coluna pode ficar.

### D11. Parcial não cria realizado (e)

Declarar parcial grava `PARCIAL` e `fracao_execucao` no `TreinoPlanejado` e não cria
`TreinoRealizado`, nem vinculado nem avulso. Consequência nos leitores: hoje a aderência diária conta
realizados do dia (`MetricasAdesaoService.java:114-120`) e o `AdherenceCalculator` conta o planejado
pelo realizado vinculado (`:72`, `:106`, `:153-158`); os dois passam a ler o status `PARCIAL` e a
fração do planejado, antes do teste de vínculo. Na janela fechada, sem isso, um `PARCIAL` sem
vinculado cairia em `faltas` ou `pendentes` (`:162-167`).

### D12. Soma da fração com DTOs inteiros (f)

O `AdherenceCalculator` soma a fração do `PARCIAL` (ou 0,5, D9) no cumprido. O percentual é calculado
com a soma fracionária e arredondado pela regra que o código já aplica,
`(int) Math.round(x * 100.0 / total)` (`AdherenceCalculator.java:75` e `:109`; o meio arredonda para
cima, igual a HALF_UP em valores positivos). `Aderencia4SemanasDto` e `AderenciasSemanalDto` mantêm
os campos `int` e o JSON consumido pelo front não muda; teste de contrato prova os tipos.

**Em aberto (task 0.2c, não decidido):**

1. Os DTOs têm campos de contagem além do percentual: `Aderencia4SemanasDto.realizado`,
   `AderenciasSemanalDto.totalRealizado` e `AderenciaJanela.cumpridos`, todos `int`. Com fração 0,5,
   o pacote não diz o que eles mostram (arredondar a soma, truncar, ou contar só cumpridos inteiros).
2. `AderenciaJanela` (`AdherenceCalculator.java:217`) não é DTO de saída nem é inteiro: é record
   interno consumido por `ProgressaoTreinoServiceImpl.java:111-130`, e `aderencia` é `Double` (razão
   0 a 1, sem arredondamento, `:214`). A regra "percentual arredondado" não se aplica a ele como
   escrita.
3. Com D7 e D11, um registro manual no dia de um `PARCIAL` vira avulso, e a aderência diária conta
   todo realizado do dia, vinculado ou não (`MetricasAdesaoService.java:118-120`): o dia daria 100%
   em vez da fração, e a divergência aderência × fila (A7, A10) deixaria de ser 0.

## Fora deste design

Separar o sinal de atenção do parcial (derivada D1, candidata a Gate 3 (T2), sem change aberta). A
fração na leitura do treinador (Q8: adiada). O limiar de fechamento do gap (Q6, decidido; só afeta a
validação pós-deploy).
