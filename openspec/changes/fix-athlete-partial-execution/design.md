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
>
> **2026-12-22 (DoR rodada 1):** dois spec-reviewers deram NOT READY sobre `b7186c17` (M1 escritores
> que sobrescrevem o `PARCIAL`; M2 fila observável e contrato da escrita). Correções em D16 a D21; D1,
> D4 e D15 tiveram premissas corrigidas.
>
> **2026-12-22 (DoR, confirmações e R5):** o fundador confirmou três escolhas da engenharia da rodada 1
> (sem correção da fração pelo atleta; fração 0 recusada; "Concluí" com duração e distância
> prescritas), alterou uma (o treinador pode marcar `PERDIDO` um `PARCIAL`; D16, D17) e decidiu o R5
> ("Concluí" vincula o avulso do dia; D22).
>
> **2026-12-22 (DoR, resíduo R5 e auditoria da fração):** a ordem concluir → importar fica limite
> declarado, com change derivada sugerida `dedup-concluir-importar-reconciliacao` (D22); a fração
> anterior do `PARCIAL` marcado `PERDIDO` pelo treinador fica em log estruturado, sem schema novo (D16).

## D1. Conclusão fecha o planejado

"Concluí o treino" deixa de navegar ao log manual (`AthleteWorkoutPage.tsx:132`, asserção em
`AthleteWorkoutPage.test.tsx:69`) e chama uma escrita de conclusão no backend, que grava o estado no
`TreinoPlanejado` e cria o `TreinoRealizado` com `treino_planejado_id`. A escrita é idempotente por
planejado (N2) e respeita a regra de visibilidade canônica `PlanoSemanalRepository.VISIVEL_AO_ATLETA` (A5, A5b, N1). O match
manual (`findFirstForManualMatch`, `TreinoPlanejadoRepository.java:158`) já vincula sob essa regra
e já grava `REALIZADO` no planejado (`TreinoServiceImpl.java:663-672`). *Correção da rodada 1 do DoR
(2026-12-22):* a versão anterior dizia que faltava atualizar o estado; o código atual já o faz. O que
falta é o botão chegar a uma escrita que feche o planejado sem depender de tipo igual. A idempotência
(N2) não vem do `save` atual nem do `@Version` do planejado: precisa ser por planejado, devolvendo o
realizado existente (R6); mecanismo em D18. Contrato em D17. A fusão com a importação do mesmo treino
é a parte de maior risco (R5).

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
  classificação. *Correção da rodada 1 do DoR (2026-12-22):* o vínculo automático **já existe** e não
  é escrita nova: `CandidateSelector.buscarCandidatos` (janela de data −1 a +1, tipo compatível,
  tenant, planejado não ocupado) alimenta o `ReconciliationDecisionExecutor`, que em
  `VINCULADO_AUTOMATICO` grava `REALIZADO` e o vínculo (`ReconciliationDecisionExecutor.java:124-135`),
  nos três caminhos de importação (`IntervalsIcuActivityPersister.java:75-76`,
  `FitWorkoutReconciler.java:55-56`, `DailyActivitySyncSchedulerImpl.java:156-158`). A seleção não
  aplica a regra de visibilidade: isso é do GAP-159 (`fix-athlete-activity-link-visibility`), fora
  daqui. O que falta nesta change é só proteger o `PARCIAL` (D16).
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

**Tipo.** `BigDecimal` com escala 3, a da fração (`NUMERIC(4,3)`, D10), **sem arredondar na API**: a
soma de valores de escala 3 é exata, e o arredondamento a uma casa é só de exibição, no formatador do
front. O código usa `Double` para razões e percentuais (`DiaAdesaoDto.percentual`,
`SemanaAdesaoDiariaDto.percentualGeral`, `AderenciaJanela.aderencia`) e `BigDecimal` para quantidade
somada e exposta (`CoachAtletaResumoDto.weeklyVolume`, `DistanceSummaryDto`); a contagem é do
segundo tipo. Com `BigDecimal` o JSON sai sem ruído de ponto flutuante (`1.333`, não
`1.3330000000000002`) quando a fração é 1/3; `setScale(3)` garante a escala também nas semanas só com
inteiros (JSON `2.000`, valor 2). O percentual usa a mesma soma (`soma.doubleValue() * 100.0 / total`).
*Corrigido no DoR 2026-12-22 rodada 2 (pista P2 do Codex, conferida):* a versão anterior arredondava a
escala 1 (`HALF_UP`) na saída, mas o app do atleta soma as quatro contagens semanais
(`buildProgressReadings.ts:130-132`) e calcula o percentual de quatro semanas a partir dessa soma.
Com escala 1, quatro semanas de um `PARCIAL` 0,25 cada dariam 0,3 × 4 = 1,2 em vez de 1,0, e o
percentual de 16 planejados sairia 8% em vez de 6%; uma semana só com um `PARCIAL` 0,04 sairia `0.0`
e o `totalRealizado > 0` de `diagnosisChartsAdapters.ts:84` e `:134` (treinador) a trataria como semana
sem treino. Sem arredondar na API, as somas do front partem do valor cheio. Decisão de engenharia: o
que o atleta e o treinador veem continua "1,5 de 4" (o formatador arredonda a uma casa).

**Contrato.** Mudança de contrato declarada no proposal ("Impacto de contrato"). Para o front o campo
continua `number`; o que muda é poder vir fracionário. Teste de contrato assere o valor numérico
(`1.5`, serializado `1.500`).

**Front.** Um formatador de contagem PT-BR em `src/utils/` (o app do atleta não importa
`features/coach/adapters/format.ts`): `v.toLocaleString('pt-BR', { maximumFractionDigits: 1 })`, que
dá "1,5" e "2" (inteiro sem casa). Usado em `AdherenceBlock.tsx:17` e `:30` (atleta) e em
`diagnosisChartsAdapters.ts:245` e `:285` (treinador: só formatação, C1 decidido em 2026-12-22). Somas no front
(`buildProgressReadings.ts:131`, `aderenciaAdapter.ts`) continuam somando `number` cheio; o percentual
do atleta (`buildProgressReadings.ts:132`) já arredonda, e a soma exibida passa pelo formatador, que
absorve o ruído de ponto flutuante da soma em JS (0,1 + 0,2). `AderenciaJanela.cumpridos` não chega
ao front.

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
(que pelo D7 não casa) → `treinosRealizados = 0.5`, `percentual = 50.0`. A fila (D8) não conta o
treino como perdido e não emite sinal por ele: divergência aderência × fila = 0 no sentido do D19
(A7, A10). Mantém D7 (a) e D11 (e). O limite do
segundo item é generalização da engenharia para dias com mais de um planejado; o fundador decidiu o
caso de um planejado. Com dois planejados no dia, um `PARCIAL` 0,5 e um `PENDENTE` com realizado
vinculado: feito = 0,5 + min(1 realizado, 1 não parcial) = 1,5 de 2, 75%; um avulso a mais no mesmo
dia não muda o valor (task 1.27).

## Decisões do DoR, rodada 1 (2026-12-22)

Correções dos dois spec-reviewers (NOT READY sobre `b7186c17`, M1 e M2). Linhas conferidas em
backend `develop` `621e6fd`. D16 aplica a decisão do fundador "automático evita, treinador promove";
o resto é decisão de engenharia coerente com Q1-Q8 e (a)-(f), sem produto novo.

### D16. Escritores do status do planejado diante do `PARCIAL` (M1)

Regra: **escrita automática nunca toca um `PARCIAL`; o treinador, quando escolhe o planejado à mão,
promove ou marca perdido; o atleta não promove nem rebaixa.** Promover = `PARCIAL → REALIZADO` com
vínculo; marcar perdido = `PARCIAL → PERDIDO`. Nos dois, `fracao_execucao` volta a **nula** e a fração
anterior fica registrada.

| Escritor | Onde | Hoje com `PARCIAL` | Regra nesta change |
|---|---|---|---|
| Conciliação automática da importação (intervals.icu inline, FIT/Garmin, scheduler diário) | `CandidateSelector.java:42-85` → `ReconciliationDecisionExecutor.java:124-135` | o `PARCIAL` não tem vinculado (D11), então `descartarOcupados` não o vê e ele concorre; ao casar vira `REALIZADO` e a fração some | **Evita:** `buscarCandidatos` descarta planejado em `PARCIAL`. A atividade segue a decisão com os outros candidatos (ou `NAO_PLANEJADO`, avulsa); o dia continua valendo a fração (D15) |
| Vínculo manual do treinador | `ManualReconciliationServiceImpl.java:89-93` | promove sem saber | **Promove:** `REALIZADO`, vínculo e `fracao_execucao = null`; a fração anterior vai para o `reasonText` da auditoria (`TreinoReconciliacao`), não se perde |
| "Marcar realizado" com planejado explícito | `TreinoServiceImpl.java:120-169` (`addTreino`; vínculo em `:205`, status em `:177-181`), `POST /api/v1/treinos/{id}/marcar-realizado`, usado pela tela de planos do treinador (`TreinoRealizadoDialog.tsx:278`) | promove sem saber | Treinador (`atletaResolver.atuaComoTreinador()`): **promove**, igual ao vínculo manual. Atleta: **recusa** com 422 em `PARCIAL` (mesma regra do "Concluí", D17) |
| Registro manual do atleta (re-match) | `TreinoServiceImpl.java:632-635` e `:663-672` | `PARCIAL` fora de `statusesElegiveis` | **Sem mudança de código:** já exclui (D7, (a)); passa a ser declarado e testado |
| Pulo de hoje | `AtletaTreinoHojeServiceImpl.java:67-72` | `PARCIAL → PERDIDO` | **Recusa** 422 (N8, já no escopo) |
| Marcar perdido com planejado explícito | `TreinoServiceImpl.java:452-472` (`marcarTreinoPerdido`, `POST .../marcar-perdido`) | recusa só `REALIZADO`; `PARCIAL → PERDIDO` passa | Treinador (`atletaResolver.atuaComoTreinador()`): **marca perdido** (decisão do fundador, DoR 2026-12-22, alterando a proposta da rodada 1): `PERDIDO`, `fracao_execucao = null`, fração anterior em log estruturado (ver abaixo). Atleta: **recusa** 422 em `PARCIAL`, como o pulo de hoje (N8) |
| Marcação em lote e fechamento semanal | `TreinoServiceImpl.java:493-500`, `EncerramentoSemanaServiceImpl.java:190` | filtram `PENDENTE` | Sem mudança |
| Criação de treino pelo treinador | `TreinoPlanejadoServiceImpl.java:390` | grava `PENDENTE` em treino novo | Não é sobrescrita; sem mudança |
| Criação por mapper e default da entidade | `TreinoMapper.java:143` e `:230` (`toEntity`, só entidade nova), `TreinoPlanejado.java:71` e `:197-199` (default e `@PrePersist` `PENDENTE`) | só em treino novo; não há mapper de atualização (`@MappingTarget` só em `linkEtapas`, `:313`) | Sem mudança |

*Completude conferida no DoR 2026-12-22 rodada 2 (pista P3 do Codex):* os únicos `setStatusTreino` de
`src/main` são `ReconciliationDecisionExecutor.java:127`, `AtletaTreinoHojeServiceImpl.java:72`,
`ManualReconciliationServiceImpl.java:90`, `TreinoPlanejadoServiceImpl.java:390` e
`TreinoServiceImpl.java:179`, `:469`, `:500` e `:664`, todos na tabela. Não há `UPDATE` JPQL ou nativo
de `status_treino`, `toBuilder`/`BeanUtils.copyProperties` sobre `TreinoPlanejado` nem mapper que copie
o status para uma entidade existente. A exclusão de treino (`TreinoPlanejadoServiceImpl.java:206-227`)
recusa plano aprovado e reaberto, onde o `PARCIAL` vive.

**Por que contrariar o comentário do `CandidateSelector`** ("Critério é o vínculo, não
status_treino", `:64`): o critério existe porque o status é efeito colateral do vínculo e pode
divergir dele. O `PARCIAL` é a exceção por construção: pelo D11 ele é o único status que **não** tem
vínculo e mesmo assim está ocupado pelo relato do atleta. O critério do vínculo continua valendo para
todos os outros; o filtro de `PARCIAL` é um segundo critério, explícito e só para ele, e o comentário
passa a dizer isso. Ficar só no vínculo exigiria criar realizado no parcial, o que contraria (e).

**Onde fica a fração anterior quando o treinador marca perdido.** No vínculo manual ela vai para o
`reasonText` do `TreinoReconciliacao`, que exige `treino_realizado_id` (`TreinoReconciliacao.java:63`,
`nullable = false`). No `marcarTreinoPerdido` não há realizado (D11), e o `TreinoPlanejado` não tem
tabela de auditoria (`TreinoBase` não estende `AuditableEntity`). Proposta da engenharia, **confirmada pelo
fundador (DoR 2026-12-22, auditoria da fração)**, sem schema novo: log estruturado no mesmo método, `log.info("Treino {} PARCIAL -> PERDIDO pelo treinador {}:
fracao_execucao anterior {}", ...)`, ao lado do log que o método já emite (`TreinoServiceImpl.java:471`).
O log leva `atletaId`, `treinoId`, a fração anterior e o ator (id do treinador). A fração não fica
consultável por SQL: isso pediria coluna ou tabela nova e fica fora desta change.

**Por que fração nula ao promover ou marcar perdido, e não zero nem mantida:** os leitores só leem a fração quando o
status é `PARCIAL` (D9, D15), então um valor mantido seria dado morto que sugere parcial; zero se lê
como "fez nada". Nula preserva o invariante `fracao_execucao IS NOT NULL ⇒ status_treino = 'PARCIAL'`,
que a validação pós-deploy confere por SQL (5.1).

### D17. Contrato da escrita do atleta (M2-b)

Segue o padrão do pulo de hoje (`AtletaTreinoController.java:103-122`): rota sob
`/api/v1/atletas/me/treinos/hoje`, `@PreAuthorize("hasAnyRole('ATLETA','ADMIN')")`, atleta resolvido
do JWT por `atletaProgressService.resolverAtletaIdAtual()`, planejado resolvido por
`planejadoDeHoje` (`AtletaTreinoHojeServiceImpl.java:85-90`, já com `VISIVEL_AO_ATLETA` e
`TREINO_VISIVEL_AO_ATLETA`), resposta `200` com `TreinoHojeDto`, regra de domínio como
`DomainRuleViolationException` → 422 (`GlobalExceptionHandler.java:430-438`).

**`POST /api/v1/atletas/me/treinos/hoje/concluir`** — sem corpo. Cria o `TreinoRealizado`
(`fonteDados = MANUAL`, `criadoPor` atleta, data de hoje no fuso do atleta, tipo, duração e distância
prescritas: os mesmos valores com que o botão hoje pré-preenche o log manual,
`AthleteWorkoutPage.tsx:27`; entra no volume como qualquer realizado; *confirmado pelo fundador, DoR
2026-12-22*) pelo seam `ingestaoTreinoRealizadoService.registrar`, e fecha o planejado
com o bloco de vínculo que o registro manual já usa (`TreinoServiceImpl.java:663-672`, extraído para
método compartilhado: `REALIZADO`, `limparPulo`, vínculo, `atualizarPlanoSemanalSeAplicavel`,
`provaResultadoSyncer.aoVincular`). O relato vem depois, pelo "Como foi?" (abaixo). **Exceção (R5,
D22):** havendo realizado avulso elegível no dia, `concluir` não cria realizado: vincula o avulso.

**`POST /api/v1/atletas/me/treinos/hoje/parcial`** — corpo `ExecucaoParcialInputDto`:

```json
{ "etapasConcluidas": 2, "duracaoFeitaMin": null }
```

- `etapasConcluidas` (`Integer`, `@Min(0)`): **contagem**, não índices. A fração da Q1 depende só de
  quantas, e nenhuma coluna guarda conclusão por etapa (`EtapaTreino`, P2); índices pediriam schema
  novo sem leitor. Obrigatório quando o planejado tem etapas.
- `duracaoFeitaMin` (`Integer`, `@Min(0)`): obrigatório quando o planejado não tem etapas e tem
  duração prescrita (não `Duration.ZERO`).
- Sem etapas e prescrito zero: corpo pode vir vazio; grava `PARCIAL` com fração nula (N10).
- O campo que não se aplica ao planejado é ignorado.
- Fração calculada no backend (`etapasConcluidas ÷ etapas`, ou `duracaoFeitaMin ÷ prescrita`), em
  `BigDecimal` escala 3 `HALF_UP`, e precisa ficar em **(0, 1) aberto**: 0 é treino não feito (o
  caminho é "Não vou conseguir hoje", senão um não feito escaparia da fila, D19) e 1 é treino
  completo (o caminho é "Concluí", que cria o realizado). *Fração 0 recusada: confirmado pelo
  fundador, DoR 2026-12-22.*

**Delta do `TreinoHojeDto`** (aditivo): `fracaoExecucao` (`BigDecimal`, nulo fora de `PARCIAL`) e
`treinoRealizadoId` (`UUID`, nulo sem vínculo), para a tela mostrar o parcial (A3) e o passo de relato
saber para qual realizado enviar.

**Delta do "Como foi?"** (`POST /api/v1/atletas/me/realizados/{id}/feedback`,
`FeedbackTreinoInputDto`): ganha `nivelDor`, `nivelFadiga`, `qualidadeSonoNoiteAnterior` e
`nivelRecuperacao`, `Integer` opcionais, `@Min(1) @Max(10)`, as mesmas validações e colunas do registro
manual (`TreinoManualInputDto.java:47-64`, `TreinoRealizado.java:93-107`). `percepcaoEsforco` continua
obrigatório e "um segundo envio substitui tudo" continua valendo para os cinco
(`AtletaTreinoFeedbackServiceImpl.java:59-62`). O passo de relato da tela (A9) é este endpoint; pular o
passo não chama nada.

**Respostas e transições** (estado do planejado de hoje antes da chamada):

| Estado | `concluir` | `parcial` |
|---|---|---|
| Sem planejado hoje, ou fora da visibilidade (plano não visível, `revisaoPendente`) | 422 "Não há treino planejado para hoje" (como o pulo: invisível responde como inexistente) | 422, idem |
| `PENDENTE` | 200; → `REALIZADO` + realizado vinculado | 200; → `PARCIAL` + fração, sem realizado (D11) |
| `PENDENTE` com avulso elegível no dia (D22) | 200; → `REALIZADO` vinculado ao avulso escolhido, sem criar realizado; `treinoRealizadoId` = id do avulso | 200; → `PARCIAL` + fração; o avulso **não** é vinculado e segue como está (D22) |
| `PERDIDO` (pulado ou fechado) | 422 "Treino marcado como não feito" (N3; o registro manual continua revertendo o pulo, como hoje) | 422, idem |
| `REALIZADO`/`CONCLUIDO` com vínculo | 200 idempotente: devolve o estado e o `treinoRealizadoId` existentes, sem criar nada (N2; cobre importar → concluir quando a importação vinculou) | 422 "Treino já realizado" |
| `REALIZADO` sem vínculo (legado) | 422 "Treino já realizado" | 422, idem |
| `PARCIAL` | 422 "Execução parcial já declarada": o atleta não promove o próprio parcial; só o treinador (D16) | mesma fração calculada: 200 idempotente; outra fração: 422 "Execução parcial já declarada" |
| Corpo inválido (`@Min`) | — | 400 (`MethodArgumentNotValidException`) |
| Campo aplicável ausente, `etapasConcluidas` ≥ etapas, `duracaoFeitaMin` ≥ prescrita, ou 0 | — | 422 "Fração fora de (0, 1)" / "Informe etapas concluídas" / "Informe a duração feita" |
| Papel errado / sem token / atleta fora do tenant | 403 / 401 / 404, como o pulo | idem |
| Concorrência com outro escritor fora do lock (D18) | 409 (`OptimisticLockingFailureException`, `GlobalExceptionHandler.java:114-122`) | 409 |

Limite declarado, *confirmado pelo fundador (DoR 2026-12-22)*: o atleta não corrige uma fração já
declarada (correção = o treinador promove ou marca perdido, D16, ou nada).

**Transições do planejado `PARCIAL` por papel** (resumo de D16 e desta tabela):

| Para | Atleta | Treinador | Automático |
|---|---|---|---|
| `REALIZADO` | 422 (`concluir`, `marcar-realizado`); re-match não casa (D7) | `linkManually` ou `marcar-realizado`: promove, fração nula, fração anterior no `reasonText` | nunca (`CandidateSelector` descarta) |
| `PERDIDO` | 422 (`pularHoje`, `marcar-perdido`) | `marcar-perdido`: marca, fração nula, fração anterior em log estruturado com `atletaId`, `treinoId`, fração e ator (D16; confirmado pelo fundador em 2026-12-22) | nunca (lote e fechamento filtram `PENDENTE`) |
| `PARCIAL` com outra fração | 422 | sem endpoint | nunca |

### D18. Idempotência, concorrência e transação (N2, N5, R6)

- **Mecanismo: lock pessimista na linha do planejado**, não `@Version` + retentativa. Método novo
  `TreinoPlanejadoRepository.lockRow(UUID id, UUID tenantId)`, nativo, no padrão de
  `AtletaRepository.lockRow` (`AtletaRepository.java:118-128`): `select id from tb_treino_planejado
  where id = :id and tenant_id = :tenantId for no key update`, sem carregar a entidade e sem
  `@Transactional` próprio. `concluir` e `parcial` resolvem o planejado de hoje com `planejadoDeHoje`
  (`AtletaTreinoHojeServiceImpl.java:85-90`), travam a linha com `lockRow` e **só então** fazem
  `entityManager.refresh(tp)` e reavaliam o estado, nessa ordem, como `UsuarioSyncServiceImpl.java:156-161`
  e `OnboardingServiceImpl.java:281-286`. *Corrigido no DoR 2026-12-22 rodada 2 (M-A):* a versão
  anterior previa `findByIdForUpdate` com `@Lock(PESSIMISTIC_WRITE)`; como `planejadoDeHoje` já pôs o
  `TreinoPlanejado` no contexto de persistência, a consulta travaria a linha mas devolveria a
  instância velha (`AtletaRepository.java:101-108`), e a segunda chamada seguiria com `PENDENTE` em
  memória, criaria um segundo realizado e terminaria em 409 no `@Version`. `refresh(tp,
  PESSIMISTIC_WRITE)` também não serve (follow-on locking, lê antes de travar). Com a ordem fixada, a
  segunda de duas chamadas simultâneas espera a primeira commitar, o `refresh` lê `REALIZADO` com
  vínculo e ela cai na linha "`REALIZADO` com vínculo → 200 idempotente" da tabela do D17. Isso
  devolve o realizado vencedor, que o `@Version` sozinho não faz (R6). O `@Version` do planejado
  (`TreinoPlanejado.java:33`) continua como guarda contra escritores que não usam o lock (conciliação
  automática): o perdedor recebe 409, sem estado parcial. `FOR NO KEY UPDATE` conflita com o `UPDATE`
  desses escritores, então eles também esperam.
- **Fronteira transacional:** um único `@Transactional` no método de serviço
  (`AtletaTreinoHojeServiceImpl`), que inclui lock, `ingestaoTreinoRealizadoService.registrar`
  (participa da mesma transação), vínculo, atualização do plano semanal e da prova. Qualquer exceção
  desfaz tudo (N5). Nada é chamado fora da transação.
- **Evento do realizado criado por "Concluí"** (DoR 2026-12-22 rodada 2, m1): `registrar` publica
  `TreinoRegistradoEvent` dentro da transação (`IngestaoTreinoRealizadoServiceImpl.java:86-89`). O único
  ouvinte é `WorkoutAnalysisListener.onTreinoRegistrado` (`WorkoutAnalysisListener.java:90-93`),
  `@TransactionalEventListener(phase = AFTER_COMMIT)` com `@Async`: só roda depois do commit. Um
  rollback (422, 409, exceção no vínculo) descarta o evento e não deixa efeito externo (nenhuma
  análise de IA, nenhum custo). Sem mudança de código; o teste 1.25 confere que a chamada perdedora
  não dispara análise.
- **Teste em PostgreSQL real** (`TestcontainersConfiguration`): duas threads chamam `concluir` no
  mesmo planejado; o lock não é simulável com H2/mocks.
- **Limite declarado:** retry depois de resposta perdida é coberto pela linha idempotente; não há
  chave de idempotência por requisição (não precisa: o planejado do dia é a chave).

### D19. Fila de atenção: o que é observável (M2-a)

A fila não lista treinos: emite um sinal agregado por atleta (`CoachAttentionSignalEvaluator.java:137-147`,
chamado em `CoachAttentionQueueServiceImpl.java:180-195`). "A fila lista o treino como parcial" não é
verificável; o observável, coerente com (b), é:

- `contarNaoCumpridos` (`CoachAttentionQueueServiceImpl.java:286-291`) passa a contar só `PERDIDO`;
  uma contagem separada de `PARCIAL` acompanha. `avaliarAderencia(long perdidos, long parciais)`:
  disparo e severidade só por `perdidos` (≥3 `ALTA`, 1-2 `MEDIA`, 0 → sem sinal, mesmo com
  `parciais > 0`).
- Com sinal, a razão diz "N treino(s) perdido(s) nos últimos 14 dias" e, se `parciais > 0`, "; M
  parcial(is), fora da contagem"; as evidências passam a ser duas: "Treinos perdidos (14d)" e
  "Treinos parciais (14d)"; `sourceRules` troca `PERDIDO|PARCIAL` por `PERDIDO`.
- **Onde cada severidade é observável** (DoR 2026-12-22 rodada 2, pista P1 do Codex, conferida): a
  fila só exibe itens com severidade ≥ `ALTA` (`CoachAttentionQueueServiceImpl.java:71-72`, filtro em
  `:128` e `:159`). Um sinal `ADERENCIA` `MEDIA` existe no `CoachAttentionSignalEvaluator`, mas não
  chega à resposta da fila. Por isso `MEDIA` se assere no `avaliarAderencia` (unitário), e a fila se
  assere por presença ou ausência do item `ALTA`. Consequência de (b), já decidida e sem mudança de
  regra aqui: hoje 2 `PERDIDO` + 1 `PARCIAL` somam 3 e o item sai `ALTA`; depois, só os 2 contam, o
  sinal é `MEDIA` e o atleta não aparece na fila. É o fixture que discrimina a mudança.
- **Definição de divergência aderência × fila** para um `PARCIAL`: (i) a aderência diária daquele dia
  conta o treino pela fração (ou 0,5), nunca 0 nem 1; **e** (ii) a fila não o conta em
  "Treinos perdidos (14d)" nem gera sinal por ele. Divergência = 0 quando os dois valem. Teste: task
  1.6 (fixture com um `PARCIAL` 0,5 e nenhum `PERDIDO` → dia 50% e `avaliarAderencia(0, 1)` vazio;
  na fila, 2 `PERDIDO` + 1 `PARCIAL` → nenhum item `ADERENCIA`, e 3 `PERDIDO` + 1 `PARCIAL` → item
  `ALTA` com "Treinos perdidos (14d)" = 3 e "Treinos parciais (14d)" = 1; no evaluator,
  `avaliarAderencia(1, 1)` → `MEDIA` com as duas evidências = 1).
- Contrato com `fix-weekly-close-jump-reason`, que também muda `avaliarAderencia(long)`: a assinatura
  de contagens separadas nasce aqui; a outra rebaseia (D21).

### D20. Capability da spec

`athlete-workout-execution` não existe em `openspec/specs`. Escolha do menor: a spec desta change
declara **capability nova** (`## ADDED Requirements`), arquivada como spec canônica nova. Mover os
cenários de aderência para `athlete-adherence` exigiria `MODIFIED` sobre requisitos que esta change
não reescreve inteiros; fica como candidata de consolidação no arquivamento, sem bloquear.

### D21. Ordem com `fix-weekly-close-jump-reason`

As duas mexem em `avaliarAderencia`/`contarNaoCumpridos`, `AderenciasSemanalDto`, `pularHoje` (lá a
mesma guarda de `PARCIAL`, por coerência) e, no front, `AdherenceBlock.tsx`/`buildProgressReadings.ts`.
Ordem acordada nas duas proposals: **esta entra primeiro**; a outra rebaseia e ajusta o teste de
contrato (1.18 daqui) no rebase dela. Gate na task 0.5.

## Decisões do DoR, confirmações e R5 (2026-12-22, fundador)

### D22. "Concluí" vincula o avulso do dia (R5)

Decisão do fundador: se já existe realizado avulso no dia (atividade importada que não vinculou),
`concluir` vincula esse avulso ao planejado em vez de criar outro, sem duplicar volume. Linhas em
backend `develop` `621e6fd`.

**Elegível** (critério da engenharia; os filtros seguem os do `CandidateSelector.buscarCandidatos`,
`CandidateSelector.java:42-85`, no sentido inverso: lá o realizado procura planejados, aqui o planejado
procura realizados):

1. mesmo atleta e mesmo tenant (o `CandidateSelector` loga `SECURITY` e descarta o de outro tenant,
   `:50-59`);
2. `dataTreino` igual ao hoje do atleta (`AtletaHojeResolver.hojeDe`). A importação já grava a data no
   fuso do atleta (`FitTreinoPersister.java:151-152`) ou na data local da atividade
   (`IntervalsIcuActivityMapper.java:75`). Janela de um dia, e não a de −1 a +1 do `CandidateSelector`:
   o planejado é o de hoje e a escrita é do atleta, não um palpite por score;
3. sem vínculo (`treino_planejado_id` nulo; o critério é o vínculo, como em `descartarOcupados`, `:64-85`);
4. tipo compatível pela mesma matriz (`ActivityTypeCompatibilityMatrix.isCompatible`, `:91-99`);
5. não cancelado (`statusSincronizacao` nulo ou diferente de `CANCELADO`, o filtro das consultas de
   `TreinoRealizadoRepository`);
6. não triado por humano como não planejado: fora quem tem `reconciliationStatus = NAO_PLANEJADO` com
   `reconciledBy` diferente de `SYSTEM` (a regra de `AdherenceCalculator.java:203-206`). Entram
   `PENDENTE` (inclui a FIT do Garmin antes do listener), `AMBIGUO` e `NAO_PLANEJADO` do sistema.

Consulta nova no `TreinoRealizadoRepository` para 1, 2, 3 e 5; 4 e 6 em Java, como no
`CandidateSelector`.

**Mais de um elegível:** ordena pelo score do `MatchingScoreCalculator.calculate(realizado, planejado,
atleta)` (o mesmo cálculo que o `ReconciliationDecisionExecutor.java:67-75` aplica aos candidatos do
`CandidateSelector`), decrescente; empate por `criadoEm` crescente e depois `id` crescente. Vincula só o
primeiro; os outros seguem avulsos. Sem limiar de score: o toque do atleta é a confirmação humana que
falta ao `AMBIGUO`, e o filtro de tipo e de data já restringe. Nenhum elegível: cria o realizado como
no D17.

**O que a escrita grava no avulso** (bloco do vínculo manual, `ManualReconciliationServiceImpl.java:89-118`,
no mesmo `@Transactional` e sob o lock do D18): planejado `REALIZADO`, `limparPulo`, vínculo;
`reconciliationStatus = VINCULADO_MANUAL`, `reconciledBy` = subject do JWT do atleta (como `registrarPromocaoDoParcial`; QA 2026-12-23), `reconciledAt`; evento
`TreinoReconciliacao` com `VINCULAR_MANUALMENTE`, `reasonCode = "ATLETA_CONCLUIU"`, status anterior e
ator atleta; `ingestaoTreinoRealizadoService.reprocessar`; `atualizarPlanoSemanalSeAplicavel` e
`provaResultadoSyncer.aoVincular`. Duração, distância, FC e fonte do avulso **não** mudam: os dados do
relógio valem mais que o prescrito (a escolha (4) só vale quando `concluir` cria o realizado). Reusar
`VINCULADO_MANUAL` em vez de valor novo no enum evita migration; o `reasonCode` distingue o atleta do
treinador. A descrição do enum (`"Manually linked by coach"`, `ReconciliationStatus.java:19`) não tem leitor: nenhum
código chama `getDescription()` desse enum, nenhuma query filtra por `VINCULADO_MANUAL` e o front não a
exibe (rótulo próprio "Vinculado (manual)", `AtividadePendenteCard.tsx:44`); o reuso fica como decisão
de engenharia, e a descrição pode virar "Manually linked" na implementação. O avulso sai da lista de pendentes do treinador (`ReconciliacaoPendentesServiceImpl.java:55`
lista só `AMBIGUO` e `NAO_PLANEJADO`).

**"Como foi?":** o `TreinoHojeDto.treinoRealizadoId` devolve o id do avulso vinculado, e o passo de
relato envia para ele pelo mesmo endpoint, com as mesmas regras (C6): o feedback grava RPE e os quatro
sinais no realizado importado e substitui o que houver (`AtletaTreinoFeedbackServiceImpl.java:59-62`).
Nada muda no endpoint; o `registrarFeedback` já aceita realizado de qualquer fonte e já reprocessa e
dispara a análise quando ela não existe (`:67-74`).

**`PARCIAL` com avulso no dia:** `parcial` **não** vincula o avulso. Pelo D11 o parcial não tem
realizado, e vincular o avulso faria dele um `PARCIAL` com vínculo, contrário a (e); escolher um avulso
sem o treinador seria escrita que "automático evita" (D16) não deixa fazer. O avulso fica como está
(inclusive na lista de pendentes do treinador), entra no volume como hoje, e o dia vale a fração (D15).
Quem junta os dois é o treinador, por `linkManually`, que promove (D16). Avulso importado **depois** do
parcial: N11, com o mesmo efeito. **Limite declarado** (DoR 2026-12-22 rodada 2, m2): nas duas ordens o
avulso fica `NAO_PLANEJADO` na lista de pendentes do treinador (`ReconciliacaoPendentesServiceImpl.java:55`)
até ele vincular à mão ou ignorar; esta change não o tira da lista nem o liga ao `PARCIAL`.

**Concorrência com a conciliação** (D18): o lock pessimista no planejado faz o listener do Garmin
(`FitWorkoutReconciliationListener`) esperar e falhar no `@Version` do planejado se `concluir` commitou
primeiro; se o listener commitou primeiro, `concluir` relê depois do lock, acha `REALIZADO` com vínculo
e devolve 200 idempotente com o id dele.

**Fora do D22 (R5 residual):** a ordem inversa, `concluir` → importar. O realizado do "Concluí" ocupa o
planejado, a importação o descarta (`descartarOcupados`) e grava a atividade avulsa: dois realizados e
volume dobrado, como hoje. **Limite declarado (fundador, DoR 2026-12-22, resíduo R5)**, com change
derivada sugerida `dedup-concluir-importar-reconciliacao` (deduplicação concluir → importar na
reconciliação automática). A task 1.5 não testa essa ordem.

## Fora deste design

Separar o sinal de atenção do parcial (derivada D1, candidata a Gate 3 (T2), sem change aberta). A
fração na leitura do treinador (Q8: adiada). O limiar de fechamento do gap (Q6, decidido; só afeta a
validação pós-deploy).
