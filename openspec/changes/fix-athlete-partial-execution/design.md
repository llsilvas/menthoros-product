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
>
> **2026-12-22 (0.2c):** o fundador decidiu os três itens que estavam "Em aberto" no D12; viraram D13
> a D15. O D13 emenda a parte "DTOs inteiros" do D12. Linhas conferidas em backend `develop` `621e6fd`
> e front `develop` `85eb2ab`.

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

### D12. Soma da fração com percentual inteiro (f, emendado pelo D13)

O `AdherenceCalculator` soma a fração do `PARCIAL` (ou 0,5, D9) no cumprido. O percentual é calculado
com a soma fracionária e arredondado pela regra que o código já aplica,
`(int) Math.round(x * 100.0 / total)` (`AdherenceCalculator.java:75` e `:109`; o meio arredonda para
cima, igual a HALF_UP em valores positivos), e continua `int` no JSON. *Texto original do pacote:*
"`Aderencia4SemanasDto` e `AderenciasSemanalDto` mantêm os campos `int` e o JSON consumido pelo front
não muda". Vale para `percentual` e para `planejado`/`totalPlanejado`; para as contagens de feitos, o
D13 substitui.

## Decisões do DoR, task 0.2c (2026-12-22, fundador)

### D13. Contagens de feitos passam a decimais (mudança de contrato)

O fundador decidiu "contagem com decimal": o atleta e o treinador veem "1,5 de 4". Mudam de tipo:

- `Aderencia4SemanasDto.realizado` (`int` → `BigDecimal`), `AdherenceCalculator.java:72-76`;
- `AderenciasSemanalDto.totalRealizado` (`int` → `BigDecimal`), `:106-110`;
- `DiaAdesaoDto.treinosRealizados` (`Integer` → `BigDecimal`), `MetricasAdesaoService.java:145-151`.
  Na visão da assessoria (`getAdesaoDiariaAssessoria`, que grava `0` nesse campo) vira
  `BigDecimal.ZERO`, sem outra mudança.

**Tipo.** `BigDecimal` com escala 1, arredondado `HALF_UP` só na saída: a soma é feita sobre as
frações cheias (`NUMERIC(4,3)`, D10) e o `setScale(1, RoundingMode.HALF_UP)` vem no fim, como no volume
semanal (`SeasonPlanServiceImpl.java:393-397`: soma `BigDecimal` por semana e escala 1 na saída). O
código usa `Double` para razões e percentuais (`DiaAdesaoDto.percentual`,
`SemanaAdesaoDiariaDto.percentualGeral`, `AderenciaJanela.aderencia`) e `BigDecimal` para quantidade
somada e exposta (`CoachAtletaResumoDto.weeklyVolume`, `DistanceSummaryDto`); a contagem é do
segundo tipo. Com `BigDecimal` escala 1 o JSON sai `1.5` e `2.0`, sem ruído de ponto flutuante
(`1.3330000000000002`) quando a fração é 1/3. O percentual usa a soma sem escala
(`soma.doubleValue() * 100.0 / total`), para que a escala 1 da contagem não mude o percentual.

**Contrato.** Mudança de contrato declarada no proposal ("Impacto de contrato"). Para o front o campo
continua `number`; o que muda é poder vir fracionário. Teste de contrato assere o JSON `1.5`.

**Front.** Um formatador de contagem PT-BR em `src/utils/` (o app do atleta não importa
`features/coach/adapters/format.ts`): `v.toLocaleString('pt-BR', { maximumFractionDigits: 1 })`, que
dá "1,5" e "2" (inteiro sem casa). Usado em `AdherenceBlock.tsx:17` e `:30` (atleta) e em
`diagnosisChartsAdapters.ts:245` e `:285` (treinador: só formatação, C1 decidido em 2026-12-22). Somas no front
(`buildProgressReadings.ts:131`, `aderenciaAdapter.ts`) continuam somando `number`; o percentual do
atleta (`buildProgressReadings.ts:132`) já arredonda. `AderenciaJanela.cumpridos` não chega ao front.

Fora do D13: `SemanaAdesaoDto.treinosRealizados` (`calcularSemana`, `MetricasAdesaoService.java:276-301`)
conta realizados por consulta, sem ler status; não é leitor da Q2 e fica `Integer`. O mesmo vale
para `getAdesaoDiariaAssessoria`. Limite declarado (C1, 2026-12-22); alinhar é candidata a change
derivada.

### D14. `AderenciaJanela` recebe a fração sem arredondamento

`AderenciaJanela` (`AdherenceCalculator.java:217`) é record interno, não DTO de saída: lido por
`ProgressaoTreinoServiceImpl.java:111-130`, que o copia para `ProgressaoHistoricoResumo`. Em
`calcularAderenciaJanelaFechada` (`:145-171`) um `PARCIAL` soma a fração (ou 0,5) em `cumpridos`, antes
do teste de vínculo (D11), e `calcularAderenciaComTeto` (`:210-215`) calcula
`cumpridos / (cumpridos + faltas)` com a fração, sem arredondar (`aderencia` segue `Double` de 0 a 1).

`cumpridos` passa a `double` no record e em `ProgressaoHistoricoResumo.treinosCumpridos`. É só
interno: ninguém o serializa nem o expõe; os leitores são o log (`ProgressaoTreinoServiceImpl.java:117-120`)
e testes (`ProgressaoTreinoServiceImplTest`, asserções `isEqualTo(3)` passam a `isEqualTo(3.0)`). O
planner (`PlannerInputSnapshot`, `LoadTargetResolver`, `InjuryRiskEvaluator`) recebe o resumo mas não lê
`treinosCumpridos`. `faltas` e `pendentes` seguem `int`. A regra antiga (`calcularAderenciaRegraAntiga`,
flag desligada) não lê status e não muda.

### D15. Dia com `PARCIAL` vale a fração, mesmo com avulso

Na aderência diária (`getAdesaoDiaria`, `MetricasAdesaoService.java:97-173`) o valor feito do dia
deixa de ser só a contagem de realizados (`:118-120`). Para cada dia:

- cada planejado `PARCIAL` do dia contribui com a sua fração (0,5 se nula, D9);
- os realizados do dia (vinculados ou avulsos) contam no máximo até o número de planejados do dia que
  **não** estão em `PARCIAL`. Um avulso não completa nem substitui o parcial;
- dia sem `PARCIAL` segue exatamente como hoje.

Exemplo do fundador: único planejado do dia em `PARCIAL` 0,5 + registro manual avulso no mesmo dia
(que pelo D7 não casa) → `treinosRealizados = 0.5`, `percentual = 50.0`. A fila (D8) lista o mesmo
treino como parcial: divergência aderência × fila = 0 (A7, A10). Mantém D7 (a) e D11 (e). O limite do
segundo item é generalização da engenharia para dias com mais de um planejado; o fundador decidiu o
caso de um planejado.

## Fora deste design

Separar o sinal de atenção do parcial (derivada D1, candidata a Gate 3 (T2), sem change aberta). A
fração na leitura do treinador (Q8: adiada). O limiar de fechamento do gap (Q6, decidido; só afeta a
validação pós-deploy).
