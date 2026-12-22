# Proposal: fix-weekly-close-jump-reason

**Tamanho:** M · **Trilha:** Full (backend + front; escrita da declaração de pulo retroativa, leitura
do estado pela fila do treinador, entrada de declaração e rótulo do dia no app do atleta)
**Iniciativa:** INI-04
**Gaps:** GAP-149
**Evidências:** EV-20261205-286, EV-20261205-305, EV-20261205-332, EV-20261205-326,
HND-decisoes-onda-atleta-20261221, HND-pulo-declarado-20261220 (adendo do CPO de 2026-12-20,
`menthoros-brain/10-Product/Engineering Handoffs/INI-04/HND-pulo-declarado-20261220.md`)
**Decisões:** HND-decisoes-onda-atleta-20261221 (Q2 a Q10); Q1 e confirmação da Q10 (fundador,
2026-12-22); DoR 2026-12-22 Q11-Q13 (fundador); DoR 2026-12-22 Q14-Q15 (fundador); D-STATUS (fundador, DoR rodada 1, 2026-12-22:
`PENDENTE` declarado vira `PERDIDO` na hora, sem recalcular o plano); E1 a E5 (decisões de
engenharia; ver Open Questions)
INI-04 = predicado único de visibilidade e publicação ao atleta. GAP-149 = P1 · CONFIRMED ·
FRAGMENTED · HIGH · TWO_ROUTES.
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente (pre-mortem pela trilha Full).
- Backend conferido em `develop` `18a7ea65`.
- 2026-12-20: refinada com o handoff HND-pulo-declarado-20261220 (seções 2, 3, 4 e 7); linhas
  reconferidas em backend `develop` `4596100` e front `develop` `afeb5d7`. Tamanho M mantido; a
  trilha passa a incluir o front (A10).
- 2026-12-21: revisão de produto e pre-mortem (Codex, parcial) incorporados — marcador da declaração
  passa a ser `pulado_em`, N3/N5 alinhados ao design e à spec, N7 (declarado ainda `PENDENTE` no
  fechamento), R5 a R7, Q8 a Q10. Achados conferidos em backend `develop` `4596100`.
- 2026-12-21: respostas do fundador registradas (HND-decisoes-onda-atleta-20261221, seção 6). Q2 a
  Q10 decididas e levadas aos critérios; **Q1 registrada em conflito com o código** (o fechamento do
  plano não é o domingo; ver Q1) e segue pendente de nova decisão. Vocabulário herdado do bloco 1
  (`fix-athlete-partial-execution`): nada novo em `TreinoExecucaoStatus`; o pulo declarado deriva de
  `PERDIDO` + `pulado_em`. A change aguarda o DoR (`/menthoros-workflow:implement init`), que não fecha
  enquanto a Q1 estiver em conflito, o resultado da disputa R7 não estiver definido e o pre-mortem
  não estiver completo: a segunda rodada do Codex (2026-12-21) parou por limite de uso antes de
  emitir achados — **pre-mortem NÃO FEITO** (tasks 0.3).
  `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.
- 2026-12-22: fundador decidiu a Q1 (janela fecha na data `semanaFim`, domingo, não no evento
  `CONCLUIDO`; buraco de até 3 dias aceito como risco, R8) e confirmou a Q10 (mantém o primeiro
  `pulado_em`). Pre-mortem do Codex concluído (backend `621e6fd`, front `85eb2ab`, veredito NO-GO):
  7 achados conferidos no código — 6 confirmados e 1 parcial, nenhum refutado — entram como R9 a R15;
  três exigem decisão de produto e viram Q11 a Q13. O DoR não fecha enquanto Q11 a Q13 e o resultado
  da disputa R7 estiverem abertos. `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.
- 2026-12-22 (DoR, segunda leva): fundador decidiu Q11 (a), Q12 (a) e Q13 (a). Q11: pulo declarado
  com motivo `DOR` gera sinal próprio ALTA na fila (motivo novo em `MotivoAtencao`), sem mexer no
  limiar da aderência; a Q9 segue valendo para o sinal de aderência. Q12: plano `CONCLUIDO` antes do
  domingo aceita declaração até o fim do `semanaFim` (a data manda), sem lock no plano (R11 sem
  efeito). Q13: plano reaberto segue o predicado de visibilidade (aceita treino sem `revisaoPendente`,
  recusa o congelado). Registradas também E1 e E2 (decisões de engenharia) e a ordem de merge com
  `fix-athlete-partial-execution` em `AderenciasSemanalDto` (Dependências). Tamanho M mantido: o
  sinal novo é um valor de enum, um método do avaliador, um mapeamento no job de sugestões e três
  mapas de rótulo no front do treinador. Resta aberto para o DoR: o resultado da disputa R7.
  `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.
- 2026-12-22 (0.10): resultado da disputa R7 definido como decisão de engenharia, sem objeção do
  fundador: a declaração prevalece dentro da janela (uma retentativa em transação nova; 409 se perder
  de novo). Mecanismo real em R7. Nenhum item do DoR segue aberto no `tasks.md`.
- 2026-12-22 (DoR rodada 1, sobre `ef18fe39`): dois spec-reviewers NOT READY com o mesmo Major — o
  status do treino depois da declaração retroativa estava indefinido. **Decisão do fundador
  (2026-12-22, D-STATUS):** a declaração retroativa sobre treino `PENDENTE` o torna `PERDIDO` **na
  hora**, como o `pularHoje` (`AtletaTreinoHojeServiceImpl.java:72-74`), gravando `pulado_em` e motivo;
  a gravação mexe **só no treino**, sem recalcular o status do plano (não chama
  `marcarTreinosPerdidos` nem `atualizarStatusDoPlano`, `TreinoServiceImpl.java:244-265` e `:504`),
  o que mantém a Q12. Sobre treino já `PERDIDO` a declaração só grava `pulado_em`/motivo (Q10: mantém
  o primeiro `pulado_em`). Alinhados A1, A2, A3, A6, A7, A8, A10, N7, R7, os dois cenários R7, design
  D1/D2 e tasks; minors com destino (E3 a E5, tasks 1.14 a 1.16, 2.12, 3.10, 4.3).
  `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED` até a nova rodada do DoR.
- 2026-12-22 (DoR, sobre `0d04c798`): re-revisão do spec-reviewer READY (3 Minors, incorporados);
  passada cross-model do Codex NOT READY (4 Major, 2 Minor), cada achado conferido no código (backend
  `621e6fd`, front `85eb2ab`): os 6 confirmados (C1 a C6, em Riscos). Engenharia aplicada: C1, C3, C4
  e C6 (E6, E7). Decisão de produto aberta: **Q14** (C2) e **Q15** (C5). O DoR não fecha sem elas.
  `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.
- 2026-12-22 (fundador): Q14 e Q15 decididas, ambas opção (a). Levadas a A6, cenários A6 e A8 da
  spec, design D5 e tasks 1.18, 2.15, 3.8 e 3.13.
- Gap **não** fecha no merge (Q4, confirmado pelo fundador em 2026-12-21).

## Problema

O fechamento semanal marca em lote os treinos `PENDENTE` elegíveis como `PERDIDO`
(`EncerramentoSemanaServiceImpl.finalizarPendentes`, `:178-182`, chamada a `marcarTreinosPerdidos` em
`:180`; elegibilidade em `:188-197`, filtro de data em `:194-195`). `marcarTreinosPerdidos` só troca o
estado (`TreinoServiceImpl.java:500`) e não escreve motivo. A elegibilidade é só `PENDENTE` com data
passada (ou hoje no último dia da semana); não há critério de atividade no dia.
*Correção do refine de 2026-12-20:* a versão anterior citava `:176-180` e `:185-196`, conferidos em
`18a7ea65`; o conteúdo é o mesmo, as linhas andaram.

O canal de declaração de pulo só alcança o dia corrente: o único chamador de `setMotivoPulo` é
`AtletaTreinoHojeServiceImpl.pularHoje` (`:73`), exposto em `POST /api/v1/atletas/me/treinos/hoje/pular`
(`AtletaTreinoController.java:103`), e ele só busca o treino de hoje (`planejadoDeHoje`, chamada em
`:65`, definição em `:85`). `MotivoPulo` tem quatro valores: `SEM_TEMPO, CANSADO, DOR, OUTRO`
(`MotivoPulo.java:8-11`).

Medido em produção (HND, 2026-12-20, 90 dias): 40 treinos planejados — **30 `PERDIDO`**, 8 `REALIZADO`,
2 `PENDENTE`; **0 com `motivo_pulo`**. 3 dos 30 `PERDIDO` têm atividade importada no mesmo dia sem
vínculo: parte da "falta" é dia treinado sem conciliação. *Correção do refine de 2026-12-20:* a versão
anterior trazia 34 de 36 `PERDIDO` (auditoria de 2026-12-05, outra janela); a leitura atual substitui
aquela como baseline.

Consequência (E7): o rótulo `PERDIDO` é calendário, não comportamento. O atleta não tem como dizer
"pulei de propósito" depois do dia, e o treinador lê o mesmo valor para os dois casos.

### Leitores do estado (reconferido em backend `4596100` e front `afeb5d7`)

- **Aderência não lê status.** `AdherenceCalculator` conta cumprimento pelo vínculo
  (`tp.getTreinoRealizado() != null`, `:73` e `:107`). Pulo declarado e falta são a mesma coisa na
  conta, por construção. *Correção do refine de 2026-12-20:* a versão anterior prometia que "a leitura
  de aderência distingue os dois casos sem mudar a fórmula" (A3) e listava aderência como consumidor
  do estado no Escopo; isso não se cumpre com o calculador atual. A3 foi reescrito.
- **Fila de atenção do treinador** conta `PERDIDO` e `PARCIAL` como não cumprido
  (`CoachAttentionQueueServiceImpl.java:289`, `CoachAttentionSignalEvaluator.java:143` e `:147`), com a
  mesma razão textual para pulo declarado e falta. O handoff citava `:237` e `:132` em `20fa9c7f`; o
  conteúdo é o mesmo.
- **Front chama tudo de "pulado".** `statusDoDia` (`src/features/athlete/adapters/dayStatus.ts:25`)
  mapeia `PERDIDO` e `CANCELADO` para `'pulado'`; a agenda usa o ícone de pulo
  (`WeekAgendaRow.tsx:50`) e a "Sua semana" da Home lê o mesmo status (`WeekOverviewCard.tsx:30`). O
  hero de hoje faz igual: `selectTodayState.ts:23` devolve `PULADO` para todo `PERDIDO`, com ou sem
  motivo. Hoje o app já chama de "pulado" todo dia não executado sem declaração — a outra metade do
  gap. O tipo `TreinoPlanejado` do front (`src/types/TreinoPlanejado.ts`) não tem `motivoPulo` nem `puladoEm`,
  embora o DTO do backend já os exponha (`TreinoPlanejadoOutputDto.java:117` e `:120`).
- **Sem superfície de dia passado.** A única rota de treino do atleta é `workout/today`
  (`src/App.tsx:156`; o handoff citava `:155`). A agenda do plano já abre um detalhe do dia
  (`AthletePlanPage.tsx:117-121`, `WorkoutDetailDrawer`), candidato à entrada da declaração.
  *Correção do refine de 2026-12-20:* a versão anterior declarava a trilha "backend" com A2 falando
  "na tela do atleta"; o front entra no escopo.

Outros fatos que restringem a solução:

- **O motivo é opcional; a marca da declaração é `pulado_em`** (revisão de 2026-12-21).
  `PularTreinoInputDto` documenta "Motivo opcional" (`:7`), e `pularHoje` grava
  `setMotivoPulo(motivo)` possivelmente nulo e sempre `setPuladoEm` (`AtletaTreinoHojeServiceImpl.java:72-74`).
  Logo `PERDIDO` + `motivo_pulo` **não** identifica toda declaração; `pulado_em is not null`
  identifica. **Definição única desta change: "declarado" = `pulado_em` não nulo.** Vale para
  spec, leitores (resposta, tela, fila, contagem da aderência) e métrica 5.1; o motivo é detalhe e o
  status não entra no predicado. É suficiente porque todo caminho que grava `pulado_em` grava
  `PERDIDO` junto (pulo de hoje e declaração retroativa, D-STATUS) e todo caminho que leva a
  `REALIZADO` chama `limparPulo` (`ManualReconciliationServiceImpl.java:91`,
  `ReconciliationDecisionExecutor.java:128`, `TreinoServiceImpl.java:665`; task 1.15).
- `pularHoje` já grava `PERDIDO` na hora (`:72`), e a declaração retroativa faz o mesmo (D-STATUS);
  `finalizarPendentes` só pega `PENDENTE` (query `findPendentesAteHojeDoPlano` e filtro em memória,
  `EncerramentoSemanaServiceImpl.java:193`), então um treino declarado nunca passa pelo fechamento.
  O caso "declarado e ainda `PENDENTE` no fechamento" deixou de existir (N7 reescrito).

- Vincular um realizado limpa o pulo (`TreinoPlanejado.limparPulo`, `:107-110`): um treino declarado
  pulado que depois recebe atividade deixa de ser pulo. Isso preserva N2/A9 por construção no caminho
  do vínculo.
- `pularHoje` recusa só `REALIZADO`/`CONCLUIDO` (`AtletaTreinoHojeServiceImpl.java:67-68`); um
  `PARCIAL` viraria `PERDIDO`. A mesma regra precisa valer na declaração retroativa (ver dependência
  com `fix-athlete-partial-execution`, N8 de lá). Por coerência, `pularHoje` ganha a mesma guarda
  (E3, R5).

Leitura refutada que a spec não deve repetir: o fechamento em lote **não** sobrescreve nem apaga
`motivo_pulo` — ele nunca escreve motivo. A causa é a janela do canal de declaração, não a
sobrescrita.

## Escopo

- Backend: permitir a declaração de pulo para treino de dia passado até o fim do `semanaFim` do plano
  (Q1, decidida em 2026-12-22), gravando o motivo, com as recusas de estado do pulo de hoje mais a de `PARCIAL`
  (R5). `PENDENTE` vira `PERDIDO` na hora; o status do plano não é recalculado (D-STATUS). Endpoint
  novo `POST /api/v1/atletas/me/treinos/{treinoPlanejadoId}/pular` (contrato no design D1).
- Backend: a fila de atenção do treinador separa pulo declarado de não executado, mostra o motivo e
  marca `DOR` (A8, Q9); pulo declarado com `DOR` gera sinal próprio ALTA (A8, Q11).
- Front do treinador: rótulo e texto do motivo novo nos mapas por motivo (`coachInboxHelpers.ts`,
  `types/Coach.ts`) (A8, Q11).
- Backend: a aderência expõe a contagem de pulos declarados ao lado do número, sem mudá-lo (A3, Q6).
- Front: entrada de declaração para dia passado a partir da agenda ou do detalhe do dia (A6).
- Front: agenda, "Sua semana" e hero deixam de chamar de "pulado" o não executado sem declaração
  (`dayStatus.ts`, `WeekAgendaRow.tsx`, `selectTodayState.ts`) (A7).
- Representação do estado: derivada de `PERDIDO` + `pulado_em` (motivo como detalhe), sem valor novo
  no enum (Q2 decidida).
- O fechamento semanal continua marcando os não executados como hoje.

## Fora de escopo

- Não altera a fórmula nem o número da aderência; o pulo declarado não vira crédito (restrição do
  handoff, seção 6; Q3).
- Não mexe em GAP-141 (plano reaberto) nem no congelamento.
- Não muda o fechamento para exigir aprovação (segunda metade da recomendação do GAP-149; Q4).
- Sem backfill dos `PERDIDO` históricos (30 nos 90 dias até 2026-12-20).
- **Limite aceito (Minor do DoR, 2026-12-22):** `useShareWorkout.buscarPlanejado`
  (`useShareWorkout.ts:81-84`, front `85eb2ab`) procura o planejado só no plano devolvido. Com a Q14 (a)
  esse plano é o da semana corrente, então um realizado vinculado a planejado da semana seguinte
  (treino adiantado) é compartilhado como "sem planejado". Sem task nesta change.
- Pergunta de fechamento da semana ao atleta (proposta derivada, seção 8 do handoff): **D3, candidata
  a Gate 3 (T2), sem change aberta** (Q5; HND-decisoes-onda-atleta-20261221, seção 10).

## Dependências

- `fix-athlete-partial-execution`: a Q1 de lá fixa o vocabulário de estado da onda Atleta, e a Q2
  daqui segue essa resposta. As duas changes tocam a mesma contagem da fila
  (`CoachAttentionQueueServiceImpl.java:286-291`, `CoachAttentionSignalEvaluator.java:137-148`); quem
  mergear depois rebaseia sobre a outra. Com as respostas de 2026-12-21 as duas tiram um caso da razão
  "não cumprido" nas mesmas linhas: lá o `PARCIAL` (contado separado na mesma razão), aqui o `PERDIDO`
  declarado (razão própria, mas no limiar, Q9). `avaliarAderencia(long)` hoje recebe um único total
  (`:138`); as duas changes mudam essa assinatura para contagens separadas e precisam chegar ao mesmo
  contrato. O peso do `PARCIAL` no limiar é decisão de lá, não daqui.
- `fix-athlete-partial-execution`, segunda colisão (registrada em 2026-12-22): `AderenciasSemanalDto`.
  Lá a contagem de feitos passa a decimal ("contagem com decimal", fundador 2026-12-22; hoje
  `totalRealizado` é `int`, `AderenciasSemanalDto.java`) e o teste de contrato da task 1.17 de lá
  assere "o mesmo conjunto de campos e tipos de antes"; aqui o mesmo record ganha um campo aditivo
  inteiro, a contagem de pulos declarados (E1, task 2.4). Não há colisão de significado (pulo
  declarado é contagem inteira e fica fora do numerador e do denominador), mas há colisão textual no
  record, nos construtores de `AdherenceCalculator` e, no front, em `AthleteAderencia`,
  `buildProgressReadings.ts` e `AdherenceBlock.tsx` (o "N de M" que lá vira decimal e aqui ganha a
  contagem ao lado). **Ordem de merge recomendada: `fix-athlete-partial-execution` primeiro** — ela
  muda o tipo de campo existente, esta só acrescenta um. Esta change rebaseia sobre a outra e, no
  rebase, atualiza o teste de contrato de lá para incluir o campo novo (gate de rebase, task 4.3).
  *Correção da rodada 1 do DoR (2026-12-22):* o teste de contrato que assere "o mesmo conjunto de
  campos de antes" é a task **1.18** de lá (a 1.17 é a soma da fração); a 1.17 só é tocada se o
  record ganhar o campo antes dela rodar. Se a ordem se inverter, quem
  mergear depois faz o mesmo ajuste. Esta change não edita a outra.

## Critérios de aceite

- **A1.** É possível declarar pulo para treino de dia passado dentro da janela (Q1, decidida em
  2026-12-22: até o fim do dia `semanaFim` do plano, domingo, inclusive, no "hoje" do atleta
  resolvido pelo `hojeResolver`; a data manda, não o evento `CONCLUIDO`), e `pulado_em` é gravado, com
  `motivo_pulo` quando informado.
  Dentro da janela a declaração aceita `PENDENTE` e `PERDIDO` sem declaração (o encerramento sob
  demanda no meio da semana já marca `PERDIDO` os pendentes passados sem fechar o plano,
  `EncerramentoSemanaServiceImpl.java:59-62` e `:188-197`). **Status depois da declaração
  (D-STATUS):** `PENDENTE` vira `PERDIDO` na hora; `PERDIDO` continua `PERDIDO`. A gravação toca só o
  treino: o status e a versão do plano não mudam (não recalcula, Q12). Verifica-se com um `PENDENTE`
  de ontem: depois da declaração, `status_treino = PERDIDO`, `pulado_em` preenchido e o plano com o
  mesmo `status`/`versao`.
- **A2.** A partir da declaração (antes e depois do fechamento semanal), um treino com pulo declarado
  é distinguível de um treino não executado sem declaração, na resposta e na tela do atleta. Como a
  declaração já grava `PERDIDO` (D-STATUS), a distinção não espera o fechamento; o fechamento não a
  altera (N7).
- **A3** (reescrito com o HND A3; Q3 e Q6 decididas). A spec não promete na aderência o que ela não
  lê. O número da aderência é o mesmo com ou sem declaração: o pulo declarado não vira crédito (Q3). A
  leitura de aderência expõe a contagem de pulos declarados (`pulado_em` preenchido) no período ao
  lado do número, fora do numerador e do denominador (Q6). Verifica-se com o cálculo de aderência de
  uma semana com um pulo declarado e uma falta: mesmo número, contagem 1. Qual saída leva a contagem
  (`Aderencia4SemanasDto`, `AderenciasSemanalDto` ou `AderenciaJanela`, `AdherenceCalculator.java:58`,
  `:82`, `:126`) foi resolvido por E1: só `AderenciasSemanalDto` (R15), a que o app do
  atleta consome (`/api/v1/atletas/me/aderencia`) e mostra no bloco de aderência. Exceção declarada: a fração do `PARCIAL` que
  `fix-athlete-partial-execution` leva ao calculador muda o número; o pulo declarado não.
  **Quais semanas entram (rodada 1 do DoR):** as mesmas de `getAderenciaSemanal`
  (`AdherenceCalculator.java:82-112`): as `semanas` ISO até o fim da semana em curso, inclusive a
  atual, agrupadas pela segunda-feira da `dataTreino`. A contagem de cada semana é o número de
  planejados daquela semana com `pulado_em` não nulo. Como a declaração já grava `PERDIDO` na hora e
  o calculador não depende do fechamento, um pulo declarado na semana em curso conta na próxima
  leitura, sem esperar o encerramento. O front soma as 4 semanas que já lê (task 3.6).
- **A4.** O fechamento semanal continua marcando `PERDIDO` os pendentes elegíveis não declarados.
- **A5.** Teste exercita o dia corrente e um dia passado da mesma semana.

Critérios de produto do handoff HND-pulo-declarado-20261220 (seção 4; lá A1 a A6). O HND A3 substituiu
o A3 acima; os demais foram renumerados para não colidir:

- **A6** (HND A1). O atleta declara pulo de dia passado dentro da janela, com motivo, a partir de uma
  entrada que existe na spec (linha da agenda da semana ou detalhe do dia). Verifica-se com a
  declaração de um dia anterior pela agenda: a linha passa a "pulado" logo depois da resposta,
  sem esperar o fechamento (D-STATUS). A entrada segue alcançável enquanto a janela está aberta,
  inclusive com a semana seguinte já aprovada (Q14 (a): a agenda abre na semana que contém o "hoje" do
  servidor), e a fronteira usa o "hoje" do servidor
  (E6).
- **A7** (HND A2). A agenda, a "Sua semana" e o hero deixam de chamar de "pulado" o dia não executado
  sem declaração; feito, pulado declarado e não executado são distinguíveis. Verifica-se com dois
  `PERDIDO`, um declarado (`pulado_em` preenchido, com ou sem motivo) e um sem declaração. O rótulo do
  não declarado é neutro: **"sem registro"** (Q8). O rótulo do declarado é **"pulado"**, imediato
  depois da declaração, com o vocabulário que o front já usa (E4): `DayStatus` `'pulado'`
  (`dayStatus.ts:5`), seguido do motivo em `MOTIVO_PULO_LABELS` (`types/AthleteWorkoutToday.ts:46-47`)
  quando houver — "pulado · dor"; declarado sem motivo fica só **"pulado"**, sem sufixo, como o hero
  de hoje já faz ao omitir a linha de motivo (`TodaySkippedCard.tsx:13` e `:23`).
- **A8** (HND A4; Q9 decidida em 2026-12-21; Q11 decidida em 2026-12-22). O treinador vê a diferença,
  em duas partes:
  - **Sinal de aderência (Q9, continua valendo):** pulo declarado sai da razão de "não cumprido" e tem
    razão própria, com o motivo declarado visível. O pulo declarado **continua contando no limiar** de
    severidade do sinal de aderência (hoje ≥3 ALTA, 1-2 MEDIA,
    `CoachAttentionSignalEvaluator.java:137-142`), sem mudança de limiar. A separação lê `pulado_em` e
    `motivo_pulo` no mesmo filtro de `CoachAttentionQueueServiceImpl.java:286-291`; sem valor novo em
    `TreinoExecucaoStatus`. A verificação da Q9 ("severidade igual à de 2 não cumpridos") vale **só
    para o sinal de aderência**.
  - **Sinal próprio de `DOR` (Q11):** pulo declarado com motivo `DOR` na janela da fila
    (`JANELA_ADERENCIA_DIAS`, 14 dias, `CoachAttentionQueueServiceImpl.java:66`) gera um sinal próprio,
    motivo novo em `MotivoAtencao` (nome de trabalho `PULO_DOR`), severidade ALTA, com a data do treino
    como evidência. É o sinal que leva o `DOR` marcado ao treinador: ALTA passa o corte da fila
    (`CORTE_SEVERIDADE`, `:72` e `:128`). Sem dedupe por supressão: a fila já consolida um item por
    atleta (`montarItem`, `:171-237`), o sinal ALTA vira o principal sobre a aderência MEDIA e a
    `ADERENCIA` fica em `motivos`; a data do pulo com `DOR` aparece uma vez nas evidências do item
    (não repetida pelo sinal de aderência). O motivo novo exige rótulo e texto no front do treinador,
    que renderiza por motivo (`REASON_LABEL` e `MOTIVO_TEXTO`, `coachInboxHelpers.ts:135` e `:148`;
    union em `types/Coach.ts:140-149`), e entra nos motivos de conversa (`MOTIVOS_DE_ENGAJAMENTO`,
    `:87`) e nos ignorados do `SugestaoCoachGeneratorJob` (`:58-60`), como `DOR_RECORRENTE`.
  **Chegada (rodada 1 do DoR):** imediata. A fila lê os `PERDIDO` da janela até hoje sem depender do
  fechamento (`contarNaoCumpridos(atletaId, inicioJanela, hoje)`, `CoachAttentionQueueServiceImpl.java:180`
  e `:286-291`) e não tem cache; como a declaração grava `PERDIDO` na hora (D-STATUS), o `PULO_DOR` e a
  razão de pulo declarado aparecem na próxima leitura da fila depois da declaração.
  Verifica-se com 1 pulo declarado (motivo `DOR`) e 1 falta na janela da fila: o item aparece na fila
  com severidade ALTA e motivo principal `PULO_DOR`; `ADERENCIA` em `motivos` com severidade MEDIA
  (igual à de 2 não cumpridos) e razões separadas; a data do pulo com `DOR` aparece uma vez. E com 1
  pulo declarado com motivo `CANSADO` e 1 falta: nenhum sinal próprio, item MEDIA cortado como hoje.
- **A9** (HND A5). A declaração não altera treino já realizado nem reabre plano encerrado (N2 e N5
  preservados). Verifica-se por cenário.
- **A10** (HND A6). `tasks.md` cobre o front (entrada e rótulo) e a trilha declarada deixa de dizer só
  "backend". **Verificação documental, não de código:** conferência do `tasks.md` (seção 3) e da linha
  de trilha da proposta, feita no DoR; não tem teste.

## Cenários negativos

- **N1.** Declaração fora da janela (depois do `semanaFim` do plano, Q1): recusada com erro de
  negócio, sem gravar — mesmo que o plano ainda não esteja `CONCLUIDO` (encerramento pendente, R8). O
  caso inverso (plano `CONCLUIDO` antes do fim do `semanaFim`) **aceita** a declaração até o fim do
  `semanaFim` (Q12 (a), 2026-12-22): a data manda, a declaração só grava o treino e o plano continua
  `CONCLUIDO`.
- **N2.** Declaração para treino já `REALIZADO` (ou `PARCIAL`): não altera estado nem motivo.
- **N3** (Q10 decidida). Declaração duplicada: um único registro de declaração por treino (um
  `pulado_em`, um motivo), sem estado novo. Dentro da janela a segunda declaração **sobrescreve o
  motivo e mantém o primeiro `pulado_em`** (confirmado pelo fundador em 2026-12-22); depois do
  `semanaFim` é recusada (N1). Hoje `pularHoje`
  regrava `pulado_em` numa segunda chamada (`AtletaTreinoHojeServiceImpl.java:74`); como a resposta
  vale para o mesmo treino, o pulo de hoje também passa a manter o primeiro `pulado_em` (task 2.9).
- **N4** (Q13 (a), 2026-12-22). A declaração segue o predicado de visibilidade do atleta: plano
  visível (`VISIVEL_AO_ATLETA`, `PlanoSemanalRepository.java:28-31`) **e** treino não congelado
  (`TREINO_VISIVEL_AO_ATLETA`, `revisaoPendente = false`, `TreinoPlanejadoRepository.java:21`). Recusa
  em plano rejeitado, em revisão inicial (`AGUARDANDO_REVISAO` sem `motivoReabertura`) e no treino
  congelado de plano reaberto; aceita no treino não congelado de plano reaberto.
- **N5.** Semana já encerrada (depois do `semanaFim`, Q1): declaração tardia é recusada e não reabre o
  plano nem muda o estado dele (mesmo texto do cenário A9/N5 da spec). Plano `CONCLUIDO` com o
  `semanaFim` ainda por vir não é "semana encerrada" para a declaração (Q12): aceita, e o status do
  plano não muda.
- **N6.** Atleta sem plano na data: nada muda.
- **N7** (reescrito na rodada 1 do DoR, D-STATUS). Treino declarado (já `PERDIDO`) quando o
  fechamento roda: o fechamento **não o toca** — só seleciona `PENDENTE`
  (`findPendentesAteHojeDoPlano` e filtro em memória, `EncerramentoSemanaServiceImpl.java:190-193`) —, e
  `status_treino`, `pulado_em` e `motivo_pulo` saem iguais. É preservação simples; o caso "declarado e
  ainda `PENDENTE`" da versão anterior não ocorre mais por nenhum caminho de declaração.

## Métrica de sucesso

Do handoff (seção 3), lida depois do deploy (`## Validação pós-deploy` do `tasks.md`, 5.1):

- taxa de `PERDIDO` declarados (`pulado_em` preenchido) entre os `PERDIDO` da janela — baseline 0 de
  30 (90 dias até 2026-12-20, medido como "0 com `motivo_pulo`"; reconferir o baseline por
  `pulado_em` na primeira leitura); o motivo é detalhe da leitura;
- dias exibidos como "pulado" sem declaração — baseline 30 de 30 no rótulo do front; alvo 0 por
  construção depois do deploy.

Limiar de sucesso da primeira taxa (Q7, decidida): **≥ 25% dos `PERDIDO` com `pulado_em` em 30 dias
a partir do deploy**, só treinos em dia com plano visível ao atleta (baseline 0 de 30). O gap não
fecha no merge (Q4, confirmado).

## Open Questions & Assumptions

Do handoff, seção 7 (Q1 a Q5), mais duas do refine (Q6, Q7), três da revisão de 2026-12-21 (Q8 a
Q10) e três do pre-mortem de 2026-12-22 (Q11 a Q13). Nenhuma vira critério de aceite: cada resposta
muda o texto dos critérios acima, não os substitui. Todas são do fundador. Respostas de 2026-12-21 em
HND-decisoes-onda-atleta-20261221 (seção 6).

- **Q1. Janela da declaração retroativa:** resto da semana, até o fechamento do plano (domingo) ou N
  dias? Recomendação do CPO: até o fechamento do plano, a "janela do plano" que o Escopo já cita.
  Define também se um `PERDIDO` sem motivo já fechado aceita declaração (ver design D1).
  **Resposta do fundador em 2026-12-21 (HND-decisoes-onda-atleta-20261221) — resposta do fundador em
  conflito com o código; não vira critério:** "janela até o fechamento do plano (domingo), depois não
  aceita". Conflito: no código o fechamento do plano não é o domingo. O plano só passa a `CONCLUIDO`
  quando o encerramento roda com `hoje >= semanaFim` (`EncerramentoSemanaServiceImpl.java:140-142`,
  `:259-261`): sob demanda pelo treinador a partir do `semanaFim`, ou pelo fallback automático às 03:30
  de `semanaFim` + carência (`EncerramentoSemanaScheduler.java:38` e `:44`, carência padrão 3 dias;
  `PlanoSemanalRepository.java:191-196`). "Até o fechamento" (evento `CONCLUIDO`) e "até domingo" (data
  `semanaFim`) dão janelas diferentes em até 3 dias, ou mais se o scheduler estiver desligado
  (`menthoros.encerramento-semana.enabled`, `:41`). A parte que não conflita (depois do fechamento, não aceita;
  `PERDIDO` já fechado não aceita) está nos critérios A1, N1, N5.
  **Decidida em 2026-12-22 (fundador): a janela fecha na data `semanaFim` (domingo), não no evento
  `CONCLUIDO`.** Lido como: aceita até o fim do dia `semanaFim`, inclusive, no "hoje" do atleta
  (`hojeResolver`, o mesmo do pulo de hoje). O fundador escolheu sabendo do custo: entre o domingo e o
  encerramento (sob demanda a partir do `semanaFim`, ou automático em `semanaFim` + 3,
  `EncerramentoSemanaScheduler.java:38/44`) fica um buraco de até 3 dias em que o atleta não declara e
  o treino ainda não virou `PERDIDO` — **risco aceito** (R8). O caso inverso, plano `CONCLUIDO` antes do
  fim do `semanaFim`, não estava na pergunta e virou a Q12 (R10).
- **Q2. Estado:** valor novo no enum `status_treino` (`PULADO`) ou derivar de `PERDIDO` +
  `pulado_em` (motivo como detalhe; ver "Outros fatos")? Recomendação do CPO: derivar, sem valor novo (restrição da seção 6 do handoff). O
  vocabulário de estado da onda é fixado pela Q1 de `fix-athlete-partial-execution`; esta resposta
  segue aquela. O texto do rótulo do não executado é decidido junto.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** derivar de `PERDIDO` + `pulado_em`, sem valor novo no enum. Conferido:
  `pularHoje` grava `PERDIDO` e sempre `pulado_em` (`AtletaTreinoHojeServiceImpl.java:72-74`,
  `develop` `4596100`).
- **Q3. Pulo declarado deixa de contar como falta na aderência?** Recomendação do CPO: não; a
  aderência continua sendo cumprimento, o pulo declarado é contexto, não crédito.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** o pulo declarado não vira crédito na aderência.
- **Q4. GAP-149 não fecha no merge?** A segunda metade da recomendação do gap ("não fechar plano sem
  aprovação") fica fora. Recomendação do CPO: confirmar; é outra change (rotina do treinador e
  fechamento silencioso).
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** confirmado que o GAP-149 não fecha no merge.
- **Q5. Fora do DoR.** A proposta derivada (handoff, seção 8: pergunta de fechamento da semana ao
  atleta) vira candidata a Gate 3? Decisão de roadmap; não entra nesta change em nenhum caso, e o DoR
  não espera por ela.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** a derivada é **D3, candidata a Gate 3 (T2), sem change aberta**.
- **Q6. Forma do A3:** a aderência expõe a contagem de pulos declarados ao lado do número, ou a
  distinção fica só na tela e na fila? Pergunta acrescentada no refine (o HND A3 aceita as duas).
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** a aderência expõe a contagem de pulos ao lado do número, sem mudar o número.
- **Q7. Limiar de sucesso** da taxa de `PERDIDO` declarados na leitura 5.1. Pergunta acrescentada no
  refine; o handoff dá a métrica sem limiar.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** ≥ 25% dos `PERDIDO` em 30 dias com `pulado_em` (baseline 0 de 30), só
  treinos em dia com plano visível.
- **Q8. Texto do rótulo do não declarado** (acrescentada na revisão de 2026-12-21). Com a janela
  recomendada na Q1 ("até o fechamento"), todo `PERDIDO` sem declaração fica definitivo e o rótulo
  aparece sem ação possível — inclusive nos 3 de 30 `PERDIDO` com atividade sem vínculo no mesmo dia
  (o atleta treinou). O rótulo pode dizer "não fez"/"não executado" nesses casos ou precisa de texto
  neutro (ex. "sem registro")?
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** rótulo neutro "sem registro".
- **Q9. O treinador vê o motivo declarado, e o pulo declarado continua pesando no limiar do sinal de
  atenção?** (acrescentada na revisão de 2026-12-21). A8 só pede razões separadas na fila; um motivo
  como `DOR` (sinal de lesão) hoje não chega ao treinador. O peso no limiar está em aberto no design
  D4.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** o treinador vê o motivo; o pulo declarado sai da razão "não cumprido" e
  segue no limiar; motivo `DOR` chega marcado.
- **Q10. Segunda declaração do mesmo treino** (acrescentada na revisão de 2026-12-21): sobrescreve o
  motivo (como o design D1 descrevia) ou é ignorada/recusada, mantendo a primeira (leitura
  idempotente da N3)? Muda N3 e o teste 1.4.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** dentro da janela sobrescreve o motivo mantendo `pulado_em`; depois do
  fechamento, recusa. (A fronteira "fechamento" segue a Q1, pendente.)
  **Confirmada em 2026-12-22 (fundador):** numa segunda declaração do mesmo treino vale o primeiro
  `pulado_em`; o motivo pode ser atualizado. A fronteira é o `semanaFim` (Q1). Task 2.9 inalterada.
- **Q11. `DOR` declarado chega ao treinador abaixo do corte da fila?** (pre-mortem de 2026-12-22, R9).
  A fila só mostra itens ALTA ou mais (`CoachAttentionQueueServiceImpl.java:72`, `:128`); 1 pulo com
  `DOR` + 1 falta dá MEDIA (`CoachAttentionSignalEvaluator.java:142`) e o item some — o `DOR` marcado da
  Q9 não chega. Opções: (a) pulo declarado com `DOR` gera sinal próprio ALTA, sem mudar o limiar da
  aderência (Q9 intacta); (b) o item com `DOR` declarado entra na fila como os de lesão, fora do corte
  e do teto; (c) mantém: `DOR` só aparece quando o atleta já passa do corte por outro motivo.
  Recomendação: (a) — menor mudança, e "chega marcado" (Q9) só se cumpre se chegar. Muda o texto de
  verificação do A8 e o teste 1.7.
  **Decidida em 2026-12-22 (fundador): (a).** Pulo declarado com motivo `DOR` gera sinal próprio de
  severidade ALTA na fila do treinador, sem mexer no limiar da aderência. A Q9 **continua valendo**
  para o sinal de aderência (declarado fora da razão "não cumprido", dentro do limiar; a verificação
  "severidade igual à de 2 não cumpridos" é desse sinal); o `DOR` chega por sinal próprio. Levada ao
  A8, ao cenário A8 da spec, ao design D4 e às tasks 1.7, 1.13, 2.3, 2.11, 3.8 e 3.9.
- **Q12. Plano `CONCLUIDO` antes do fim do `semanaFim` aceita declaração?** (pre-mortem de 2026-12-22,
  R10). O plano vira `CONCLUIDO` sem olhar data quando todos os treinos estão `REALIZADO`/`PERDIDO`
  (`TreinoServiceImpl.java:258`, chamado de `:188`, `:476` e `:504`), e o treinador pode encerrar no
  próprio domingo. Opções: (a) aceita até o fim do `semanaFim` — a data manda, como na Q1 (só grava a
  declaração no treino, não toca o status do plano); (b) recusa assim que o plano estiver `CONCLUIDO`.
  Recomendação: (a) — coerente com a Q1 e previsível para o atleta; (b) traz de volta a referência por
  evento que a Q1 descartou e exige lock no plano (R11). Muda N1/N5, o cenário A9/N5 e os testes 1.2 e
  1.6.
  **Decidida em 2026-12-22 (fundador): (a).** Com plano `CONCLUIDO` antes do domingo, a declaração é
  aceita até o fim do `semanaFim`; a data manda. A declaração só grava o treino e não toca o status do
  plano. Sem lock no plano: a task 2.8 deixa de travar o plano e o R11 fica sem efeito (ver R11).
  Levada a N1, N5, cenários N1 e A9/N5 da spec, design D1 e testes 1.2 e 1.6.
- **Q13. Plano reaberto pelo treinador aceita declaração?** (pre-mortem de 2026-12-22, R13). O
  predicado único `VISIVEL_AO_ATLETA` aceita `AGUARDANDO_REVISAO` reaberto
  (`PlanoSemanalRepository.java:28-31`); o congelamento é por treino (`revisaoPendente`,
  `TreinoPlanejadoRepository.java:21`). N4 diz "em revisão" sem separar revisão inicial de reabertura.
  Opções: (a) segue o predicado de visibilidade (plano visível + treino sem `revisaoPendente`): aceita
  no reaberto, recusa no treino congelado, na revisão inicial e no rejeitado; (b) recusa qualquer
  `AGUARDANDO_REVISAO`, inclusive reaberto. Recomendação: (a) — é o predicado único da INI-04, e o
  atleta vê o treino. Muda N4 e o teste 1.6.
  **Decidida em 2026-12-22 (fundador): (a).** Em plano reaberto pelo treinador, a declaração segue o
  predicado de visibilidade do atleta: aceita nos treinos não congelados (`revisaoPendente = false`),
  recusa nos congelados. Levada a N4, cenário N4 da spec, design D1 e tasks 1.6 e 2.1.
- **Q14. Semana corrente com a próxima já aprovada** (passada Codex do DoR, C2). A agenda recebe só o
  plano visível mais recente (`PlanoServiceImpl.java:366-371`, `useAthletePlan.ts:29`): aprovada a
  semana seguinte no sábado, os treinos da semana corrente somem da entrada de declaração com a janela
  aberta até domingo. Opções: (a) a agenda mostra a semana que contém o "hoje" do atleta enquanto ela
  durar — o backend prefere esse plano e cai no mais recente só sem ele (a regra que
  `selectAthletePlan.ts` já documenta e não consegue aplicar); a próxima semana aparece na agenda na
  segunda; (b) a agenda segue abrindo na semana mais recente e ganha navegação para a semana anterior
  (contrato de leitura por semana e controle novo na tela). Recomendação: (a) — menor mudança, sem
  controle novo, e o pulo de domingo continua a um toque; custo: no fim de semana a agenda não mostra o
  plano novo (a Home segue mostrando o próximo treino). Muda A6, o cenário A6 da spec e as tasks 0.13,
  1.18 e 3.13.
  **Decidida em 2026-12-22 (fundador): (a).** A agenda mostra a semana que contém o "hoje" do atleta no
  servidor (E6), mesmo com a semana seguinte já aprovada; no fim de semana o plano novo não aparece na
  abertura da agenda (custo aceito). Menor mudança: só o backend. Em `buscarPlanoPorAtleta` com
  `apenasAprovados`, entre os visíveis de `findVisiveisParaAtletaOrderBySemanaInicioDesc`, prefere o
  plano com `semanaInicio <= hojeResolver.hojeDe(atleta) <= semanaFim` e cai no mais recente só sem ele
  (o mesmo `hoje` da task 2.14). Contrato inalterado (um plano só); o front não muda de código
  (`selectAthletePlan` devolve o único plano recebido). Consumidores afetados, todos com `ROLE_ATLETA`:
  `useAthletePlan` → `AthletePlanPage` (agenda) e `AthleteHomePage` ("Sua semana",
  `selectWeekClosedInfo`), e `useShareWorkout.buscarPlanejado` (passa a achar o planejado da semana
  corrente, não o da próxima). Leitura do treinador (`apenasAprovados = false`) e
  `listarSemanasDoAtleta` intocadas. Tasks 1.18, 2.15 e 3.13.
- **Q15. Plano em revisão + `PULO_DOR`: qual ação primária?** (passada Codex do DoR, C5).
  `resolvePrimaryAction` (`coachInboxHelpers.ts:99-107`) põe "Aprovar plano" à frente dos motivos de
  conversa quando o plano está `AGUARDANDO_REVISAO`; com a Q13 (a), plano reaberto + `PULO_DOR` existe.
  Opções: (a) mantém a precedência de hoje (aprovar vence, como já vale para `DOR_RECORRENTE`);
  "Contatar atleta" é a primária só sem plano em revisão; (b) `PULO_DOR` vence a aprovação. Recomendação:
  (a) — coerente com o `DOR_RECORRENTE` e sem mudar uma regra de painel que vale para todos os motivos;
  custo: no plano reaberto a conversa sobre a dor fica atrás da aprovação. Muda a task 3.8.
  **Decidida em 2026-12-22 (fundador): (a).** Com plano `AGUARDANDO_REVISAO`, "Aprovar plano" segue
  como ação primária, como em `DOR_RECORRENTE`; o `PULO_DOR` aparece no item. "Contatar atleta" é a
  primária só sem plano em revisão. `resolvePrimaryAction` não muda; task 3.8 testa os dois casos.

Decisões de engenharia (tomadas no refine de 2026-12-22, sem objeção do fundador):

- **E1.** A contagem de pulos declarados da Q6 vai só em `AderenciasSemanalDto`
  (`/api/v1/atletas/me/aderencia`) e aparece só no bloco de aderência do atleta (`AdherenceBlock`);
  `Aderencia4SemanasDto`, `AderenciaJanela` e os gráficos de aderência do treinador ficam como estão
  (o treinador vê o pulo pela fila, A8). Resolve o "detalhe do DoR" do A3. Colide textualmente com
  `fix-athlete-partial-execution` no mesmo record (ver Dependências).
- **E2.** "Até o domingo" (Q1) é inclusivo e medido no "hoje" do atleta: aceita enquanto
  `hoje(atleta) <= plano.semanaFim`, com `hoje` resolvido pelo `hojeResolver`, o mesmo do pulo de hoje.

Decisões de engenharia da rodada 1 do DoR (2026-12-22), para os minors dos revisores:

- **E3.** `pularHoje` ganha a mesma guarda de `PARCIAL` da declaração retroativa, por coerência (R5):
  as duas entradas recusam `REALIZADO`, `CONCLUIDO` e `PARCIAL` com a mesma regra, num ponto só do
  serviço. Se `fix-athlete-partial-execution` mergear antes (ordem recomendada), a guarda de lá (N8,
  task 2.6) é a mesma e esta change só a reaproveita no caminho retroativo. Task 1.14/2.12.
- **E4.** Rótulo do declarado: vocabulário que o front já tem — `'pulado'` e `MOTIVO_PULO_LABELS`;
  sem motivo, só "pulado" (A7). Nenhum texto novo além de "sem registro" (Q8).
- **E5.** Contrato do endpoint novo: segue o padrão do `pularHoje`
  (`AtletaTreinoController.java:103-122`); detalhado no design D1. Busca o treino por id já com os
  dois predicados de visibilidade, e treino de outro atleta, invisível ou congelado responde 404
  (não revela existência); as recusas de regra respondem 422 como hoje.
- **E6** (passada Codex do DoR, C4). O "hoje" da janela é o do servidor (`hojeResolver.hojeDe`), também
  na tela: `PlanoSemanalOutputDto` ganha o campo aditivo `hoje` na leitura do atleta e a agenda o usa
  no lugar da data do aparelho (design D1). Tasks 1.17, 2.14, 3.12.
- **E7** (passada Codex do DoR, C3). Treino de hoje `PERDIDO` sem declaração tem estado próprio no hero
  e na página do treino ("sem registro"), em vez de cair fora da Home ou virar "Hoje você pulou"
  (design D5). Task 3.11.
- **Destino dos demais minors:** `limparPulo` nos três pontos de vínculo ganha teste de regressão
  (task 1.15); gate de rebase sobre `fix-athlete-partial-execution` (task 4.3); A10 é verificação
  documental (A10); fluxo agenda → declaração → fila coberto por E2E Playwright (task 3.10).

Premissas:

- **P1:** derivar o estado (Q2) não exige migration — `motivo_pulo` e `pulado_em` já existem em
  `tb_treino_planejado` (`TreinoPlanejado.java:76`).
- **P2:** a declaração do atleta pode ser rara (0 de 30 hoje; o handoff atribui confiança 0,7 à
  proposta derivada por isso). A métrica 5.1 diz se a entrada é usada.

## Riscos

- **R1.** Esconder `PERDIDO` pode parecer relaxar a cobrança de execução. Mitigação: `PERDIDO` segue
  para não declarado; o que muda é o pulo declarado ser nomeado, e o número da aderência não muda (A3).
- **R2.** A distinção no estado pode afetar consumidores que leem `status_treino`. Mitigação: a Q2
  decidiu derivar, o enum não muda e só os leitores nomeados (fila, `dayStatus.ts`,
  `selectTodayState.ts`) passam a ler `pulado_em` (e `motivo_pulo` como detalhe); nenhum
  consumidor novo.
- **R3.** Mudar o rótulo do não declarado sem entrada usável faz o atleta ver "não feito" sem saída.
  Mitigação: A6 e A7 entram juntos.
- **R4.** Colisão com `fix-athlete-partial-execution` na contagem da fila. Mitigação: Dependências.
- **R5** (pre-mortem, verificado). Reaproveitar o fluxo de `pularHoje` na declaração retroativa herda a
  aceitação de `PARCIAL`: ele recusa só `REALIZADO`/`CONCLUIDO` (`AtletaTreinoHojeServiceImpl.java:67-68`).
  Mitigação: a recusa de `PARCIAL` (N2) é uma guarda **nova**, declarada na spec e com teste próprio
  (1.3) e task 2.7, não um efeito do reaproveitamento. `pularHoje` passa a ter a mesma guarda (E3,
  tasks 1.14 e 2.12).
- **R6** (pre-mortem, verificado). Usar `motivo_pulo` como marcador conta errado: o motivo é opcional e
  a declaração sem motivo sumiria da distinção, da fila e da métrica. Mitigação: `pulado_em` é o
  marcador em spec, leitores e consulta 5.1 (testes 1.10 e 3.1).
- **R7** (pre-mortem, suposição não conferida em teste). A declaração retroativa disputa a mesma janela
  com o fechamento semanal; `TreinoPlanejado` tem `@Version` (`:33`), mas a spec não define o resultado
  da disputa (declaração perde com 409 e o atleta repete, ou vence). Mitigação: definir o resultado na
  spec antes do GREEN e testar a concorrência com duas transações (1.11). Com a Q1 decidida
  (2026-12-22), a disputa que sobra no `@Version` do treino é a de um `PENDENTE` declarado enquanto o
  encerramento o marca `PERDIDO`; a de treino já `PERDIDO` é a R11.
  — 2026-12-22 (0.10, decisão de engenharia sem objeção do fundador): **a declaração prevalece dentro
  da janela.** Mecanismo conferido no código: o encerramento não usa update em lote; carrega os
  `PENDENTE` (`findPendentesAteHojeDoPlano`), muda o status na entidade e grava com `saveAll`
  (`TreinoServiceImpl.java:494-501`), então o UPDATE do Hibernate é versionado (`WHERE versao = ?`) e
  regrava todas as colunas (sem `@DynamicUpdate`). No PostgreSQL (READ COMMITTED) a segunda transação
  espera o lock de linha da primeira, reavalia o `WHERE`, acha a versão nova, atualiza 0 linhas e
  falha com `ObjectOptimisticLockingFailureException` no flush/commit. Sem o `@Version`, o encerramento
  regravaria `pulado_em`/`motivo_pulo` nulos: perda silenciosa.
  — Rodada 1 do DoR (D-STATUS): a disputa agora é **declaração `PENDENTE`→`PERDIDO` × encerramento
  `PENDENTE`→`PERDIDO`** no mesmo treino; as duas gravam o treino pela entidade, versionado. Os dois
  sentidos:
  (1) **declaração commita primeiro** — o treino fica `PERDIDO` com `pulado_em`. O encerramento, que
  carregou o treino ainda `PENDENTE`, falha no `saveAll` e a transação do plano volta inteira. Sob
  demanda de um plano (`encerrarSemana`, `@Transactional`), o treinador recebe 409
  (`GlobalExceptionHandler.java:114`) e repete; no lote e no fallback automático (`REQUIRES_NEW` por
  plano), o plano entra em `falhas`/log e é reprocessado na próxima execução (cron diário 03:30). No
  reprocesso o treino já é `PERDIDO`: `findPendentesAteHojeDoPlano` não o devolve e o filtro em
  memória (`EncerramentoSemanaServiceImpl.java:193`) só passa `PENDENTE`, então o encerramento não o
  toca (N7, preservação simples); o plano fecha pela data só se o reprocesso roda com
  `hoje >= semanaFim`. Antes disso o status do plano não muda (C6): sem `PENDENTE` elegível,
  `marcarTreinosPerdidos` retorna sem recalcular (`TreinoServiceImpl.java:497-499`) e o plano pode
  seguir `EM_ANDAMENTO` até o encerramento depois do `semanaFim`. Com outro `PENDENTE` elegível, o
  reprocesso o finaliza e o recálculo (`TreinoServiceImpl.java:504` → `:258`) pode concluir o plano
  antes do `semanaFim`, comportamento já existente. O `hoje` do encerramento é o de
  `America/Sao_Paulo` (`EncerramentoSemanaServiceImpl.java:47`, `:269`), não o do atleta da janela; o
  encerramento não muda (Minor do Codex no DoR, task 1.11). (2) **encerramento commita primeiro** —
  o treino fica `PERDIDO` sem `pulado_em`; a declaração falha no commit. O serviço relê o treino em
  **transação nova** (o contexto de persistência da tentativa falha está sujo e a exceção só sai no
  commit, então a retentativa fica fora do método `@Transactional`, num `TransactionTemplate`) e
  reaplica a declaração **uma vez**: vê `PERDIDO` sem declaração, que a janela por data (Q1, Q12) e o A1
  aceitam, e grava só `pulado_em` e motivo, com o status mantido. Se a segunda tentativa também
  perder, responde 409 e o atleta repete. Nenhum dos sentidos depende de produto; o lock no plano
  continua desnecessário (R11) e a declaração não recalcula o plano em nenhuma tentativa.
- **R8** (Q1, risco aceito pelo fundador em 2026-12-22). Entre o fim do `semanaFim` e o encerramento
  (sob demanda, ou automático em `semanaFim` + 3, `EncerramentoSemanaScheduler.java:38/44`), o atleta
  não declara e o treino não declarado ainda está `PENDENTE`. Mitigação: nenhuma nesta change; a
  entrada some no front quando a data passa (N1), e o rótulo segue a regra do A7.

Pre-mortem do Codex de 2026-12-22 (backend `621e6fd`, front `85eb2ab`, veredito NO-GO), cada achado
conferido no código nas mesmas versões:

- **R9** (Codex R-1, confirmado). O `DOR` declarado não chega ao treinador no cenário do A8: 1 pulo + 1
  falta dá MEDIA (`CoachAttentionSignalEvaluator.java:142`), a severidade do item é a do sinal principal
  (`CoachAttentionQueueServiceImpl.java:215-217` e `:229`) e o corte descarta abaixo de ALTA (`:72`, `:128`).
  Mitigação: decisão de produto, Q11 (task 0.6). — 2026-12-22: Q11 (a), sinal próprio ALTA (A8, tasks
  1.7, 1.13, 2.3, 2.11, 3.8, 3.9). Risco derivado: o front do treinador renderiza por motivo, e um
  front publicado antes do motivo novo mostraria `undefined` no rótulo e no rascunho ao atleta (o
  mesmo problema que fez o `DOR_RECORRENTE` nascer atrás de flag, `CoachAttentionQueueServiceImpl.java:92-97`).
  Mitigação: o PR do front com o motivo novo vai para `main` junto ou antes do PR do backend (task
  3.9); sem flag nova.
- **R10** (Codex R-2, confirmado). `CONCLUIDO` pode ocorrer antes do `semanaFim`:
  `atualizarStatusDoPlano` conclui quando todos os treinos estão `REALIZADO`/`PERDIDO`, sem checar data
  (`TreinoServiceImpl.java:244-265`, `:258`; chamado em `:188`, `:476` e por `marcarTreinosPerdidos` em
  `:504`). Com a Q1 em data, o plano `CONCLUIDO` no meio da semana fica com a janela aberta até domingo,
  e N5/A9 ("plano encerrado") passam a ter duas leituras. Mitigação: decisão de produto, Q12 (task 0.7).
  — 2026-12-22: Q12 (a); uma leitura só, a data. N5/A9 valem depois do `semanaFim`; antes dele o
  plano `CONCLUIDO` aceita a declaração e não muda de status.
- **R11** (Codex R-3, parcial). Fato confirmado: o encerramento só seleciona `PENDENTE`
  (`EncerramentoSemanaServiceImpl.java:188-197`, `TreinoPlanejadoRepository.java:35`) e, para treino já
  `PERDIDO`, só altera o plano (`:137-149`), lido sem lock (`findByIdAndTenantId`); a declaração só
  grava o treino. Os dois `@Version` (`TreinoPlanejado.java:33`, `PlanoSemanal.java:165`) não se
  cruzam, então nada arbitra. Impacto condicional: com a Q12 em (a) a disputa é inócua (a janela é a
  data, e o resultado — plano `CONCLUIDO` com declaração gravada até o domingo — é coerente); com a Q12
  em (b) a declaração precisa travar o plano (`findByIdAndTenantIdForUpdate`,
  `PlanoSemanalRepository.java:148-150`) e o encerramento também. Mitigação: task 2.8 conforme Q12.
  — 2026-12-22: Q12 em (a), **R11 sem efeito**, sem lock no plano. Por quê: a validação da janela é
  `hoje(atleta) <= plano.semanaFim` e não lê o status do plano; a declaração só grava o treino. O
  encerramento que concorre com ela só muda o plano (para treino já `PERDIDO`) ou o treino `PENDENTE`
  (essa é a disputa R7, arbitrada pelo `@Version` do treino). Qualquer ordem entre declaração e
  `CONCLUIDO` termina no mesmo estado coerente: plano `CONCLUIDO`, declaração gravada. A task 2.8
  fica só com a R7.
- **R12** (Codex R-4, confirmado). O hero lê `AtletaHomeDto.ProximoTreino`, que expõe só `statusTreino`
  e `motivoPulo` (`AtletaHomeDto.java:98-104`, montado em `AtletaProgressServiceImpl.java:282-292`), sem
  `puladoEm`; `selectTodayState.ts:23` não tem como separar declarado sem motivo de não declarado (R6).
  Mitigação: engenharia, campo aditivo `puladoEm` no DTO e leitura no hero (tasks 1.12, 2.10, 3.4).
- **R13** (Codex R-5, confirmado). "Em revisão" ≠ invisível: `VISIVEL_AO_ATLETA` aceita plano reaberto
  em `AGUARDANDO_REVISAO` (`PlanoSemanalRepository.java:28-31`), e o congelamento é por treino
  (`TreinoPlanejadoRepository.java:21`). Mitigação: decisão de produto, Q13 (task 0.8).
  — 2026-12-22: Q13 (a); N4 reescrito com os dois predicados (plano e treino), teste 1.6.
- **R14** (Codex R-6, confirmado). Treino passado sem etapas e sem realizado não abre o drawer, só
  expande a linha (`WeekAgendaRow.tsx:60-66`); a linha expandida só oferece ação no dia de hoje
  (`:174`). Uma entrada só no `WorkoutDetailDrawer` não alcança esses dias. Mitigação: engenharia, a
  entrada existe nos dois caminhos (tasks 3.3, 3.5).
- **R15** (Codex R-7, confirmado). A contagem de pulos da Q6 só chegaria à API: o app do atleta monta a
  aderência em `buildProgressReadings.ts:111-133` e mostra em `AdherenceBlock.tsx:12-21`, sem campo
  para ela, e não havia task de front. Mitigação: engenharia, contagem em `AderenciasSemanalDto` e no
  bloco de aderência do atleta (tasks 1.8, 2.4, 3.6, 3.7). Gráficos de aderência do treinador
  (`features/coach`) ficam como estão: o treinador vê o pulo pela fila (A8).

Achados refutados: nenhum.

Passada cross-model do Codex no DoR (2026-12-22, sobre `0d04c798`, NOT READY), conferida em backend
`621e6fd` e front `85eb2ab`:

- **C1** (Major, confirmado). `addTreino` (`POST .../{treinoPlanejadoId}/marcar-realizado`,
  `TreinoRealizadoController.java:61-67`) chega a `finalizarTreinoPlanejadoSeAplicavel`
  (`TreinoServiceImpl.java:163`, `:177-181`), que grava `REALIZADO` sem `limparPulo`: o declarado
  ficaria `REALIZADO` com `pulado_em`, e a definição única o contaria como pulo. Mitigação: quarto
  escritor com `limparPulo` (design D2; tasks 1.15, 2.13).
- **C2** (Major, confirmado). A leitura do atleta devolve um plano só, o de `semanaInicio` mais recente
  (`PlanoServiceImpl.java:366-371`); o `selectAthletePlan` do front não tem o que escolher. Mitigação:
  Q14 decidida (a), backend prefere o plano da semana de hoje (tasks 1.18, 2.15, 3.13).
- **C3** (Major, confirmado). A Home só renderiza estados conhecidos (`AthleteHomePage.tsx:310-323`) e
  `AthleteWorkoutPage.tsx:65-71` chama de "Hoje você pulou" todo `PERDIDO`. Mitigação: E7, task 3.11.
- **C4** (Major, confirmado). Servidor mede a janela no fuso do atleta; a agenda, na data do aparelho
  (`buildWeekAgenda.ts:96-101`, comentário "Hoje é a data local do aparelho"). Mitigação: E6.
- **C5** (Minor, confirmado). Precedência "Aprovar plano" × "Contatar atleta"
  (`coachInboxHelpers.ts:99-107`). Mitigação: Q15 decidida (a), precedência de hoje mantida (task 3.8).
- **C6** (Minor, confirmado). R7 (1) prometia o fechamento do plano no reprocesso também antes do
  `semanaFim`; `marcarTreinosPerdidos` retorna sem recalcular com lista vazia
  (`TreinoServiceImpl.java:497-499`) e o encerramento só conclui pela data
  (`EncerramentoSemanaServiceImpl.java:140-142`). Mitigação: promessa restrita a `hoje >= semanaFim`
  (R7, design D1, spec, task 1.11).

## Rollback

Reverter os PRs (backend e front). Sem migration (Q2 decidida: derivar).
