# Proposal: fix-weekly-close-jump-reason

**Tamanho:** M · **Trilha:** Full (backend + front; escrita da declaração de pulo retroativa, leitura
do estado pela fila do treinador, entrada de declaração e rótulo do dia no app do atleta)
**Iniciativa:** INI-04
**Gaps:** GAP-149
**Evidências:** EV-20261205-286, EV-20261205-305, EV-20261205-332, EV-20261205-326,
HND-pulo-declarado-20261220 (adendo do CPO de 2026-12-20,
`menthoros-brain/10-Product/Engineering Handoffs/INI-04/HND-pulo-declarado-20261220.md`)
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
- Gap **não** fecha no merge (ver Q4).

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
  identifica. Nesta change, "declarado" significa `pulado_em` preenchido; o motivo é detalhe.
- `pularHoje` já grava `PERDIDO` na hora (`:72`), e `finalizarPendentes` só pega `PENDENTE`; um
  declarado pelo fluxo de hoje não passa pelo fechamento. Uma declaração que não mude o estado (ou a
  Q2 em valor próprio) cria o caso "declarado e ainda `PENDENTE` no fechamento" (N7).

- Vincular um realizado limpa o pulo (`TreinoPlanejado.limparPulo`, `:107-110`): um treino declarado
  pulado que depois recebe atividade deixa de ser pulo. Isso preserva N2/A9 por construção no caminho
  do vínculo.
- `pularHoje` recusa só `REALIZADO`/`CONCLUIDO` (`AtletaTreinoHojeServiceImpl.java:67-68`); um
  `PARCIAL` viraria `PERDIDO`. A mesma regra precisa valer na declaração retroativa (ver dependência
  com `fix-athlete-partial-execution`, N8 de lá).

Leitura refutada que a spec não deve repetir: o fechamento em lote **não** sobrescreve nem apaga
`motivo_pulo` — ele nunca escreve motivo. A causa é a janela do canal de declaração, não a
sobrescrita.

## Escopo

- Backend: permitir a declaração de pulo para treino de dia passado dentro da janela do plano (Q1),
  gravando o motivo, com as mesmas recusas de estado do pulo de hoje.
- Backend: a fila de atenção do treinador separa pulo declarado de não executado (A8).
- Front: entrada de declaração para dia passado a partir da agenda ou do detalhe do dia (A6).
- Front: agenda, "Sua semana" e hero deixam de chamar de "pulado" o não executado sem declaração
  (`dayStatus.ts`, `WeekAgendaRow.tsx`, `selectTodayState.ts`) (A7).
- Representação do estado: derivada de `PERDIDO` + `pulado_em` (motivo como detalhe) ou valor novo
  no enum (Q2).
- O fechamento semanal continua marcando os não executados como hoje.

## Fora de escopo

- Não altera a fórmula nem o número da aderência; o pulo declarado não vira crédito (restrição do
  handoff, seção 6; Q3).
- Não mexe em GAP-141 (plano reaberto) nem no congelamento.
- Não muda o fechamento para exigir aprovação (segunda metade da recomendação do GAP-149; Q4).
- Sem backfill dos `PERDIDO` históricos (30 nos 90 dias até 2026-12-20).
- Pergunta de fechamento da semana ao atleta (proposta derivada, seção 8 do handoff): candidata a
  Gate 3, fora desta change (Q5).

## Dependências

- `fix-athlete-partial-execution`: a Q1 de lá fixa o vocabulário de estado da onda Atleta, e a Q2
  daqui segue essa resposta. As duas changes tocam a mesma contagem da fila
  (`CoachAttentionQueueServiceImpl.java:289`, `CoachAttentionSignalEvaluator.java:143`); quem mergear
  depois rebaseia sobre a outra.

## Critérios de aceite

- **A1.** É possível declarar pulo para treino de dia passado dentro da janela, e `pulado_em` é
  gravado, com `motivo_pulo` quando informado.
- **A2.** Depois do fechamento semanal, um treino com pulo declarado é distinguível de um treino não
  executado sem declaração, na resposta e na tela do atleta.
- **A3** (reescrito com o HND A3). A spec não promete na aderência o que ela não lê. O número da
  aderência é o mesmo com ou sem declaração (Q3, recomendação: não vira crédito). A forma é a Q6:
  **ou** a leitura de aderência expõe a contagem de pulos declarados ao lado do número, sem mudá-lo,
  **ou** a distinção sai da aderência e vive só na tela do atleta (A7) e na fila do treinador (A8).
  Verifica-se com o cálculo de aderência de uma semana com um pulo declarado e uma falta.
- **A4.** O fechamento semanal continua marcando `PERDIDO` os pendentes elegíveis não declarados.
- **A5.** Teste exercita o dia corrente e um dia passado da mesma semana.

Critérios de produto do handoff HND-pulo-declarado-20261220 (seção 4; lá A1 a A6). O HND A3 substituiu
o A3 acima; os demais foram renumerados para não colidir:

- **A6** (HND A1). O atleta declara pulo de dia passado dentro da janela, com motivo, a partir de uma
  entrada que existe na spec (linha da agenda da semana ou detalhe do dia). Verifica-se com a
  declaração de um dia anterior pela agenda.
- **A7** (HND A2). A agenda, a "Sua semana" e o hero deixam de chamar de "pulado" o dia não executado
  sem declaração; feito, pulado declarado e não executado são distinguíveis. Verifica-se com dois
  `PERDIDO`, um declarado (`pulado_em` preenchido, com ou sem motivo) e um sem declaração. O texto do
  rótulo do não declarado é a Q8.
- **A8** (HND A4). O treinador vê a diferença: pulo declarado não entra na mesma razão de "não
  cumprido" que o não executado. Verifica-se com 1 pulo declarado e 1 falta na janela da fila.
- **A9** (HND A5). A declaração não altera treino já realizado nem reabre plano encerrado (N2 e N5
  preservados). Verifica-se por cenário.
- **A10** (HND A6). `tasks.md` cobre o front (entrada e rótulo) e a trilha declarada deixa de dizer só
  "backend". Verifica-se por conferência do `tasks.md` (seção 3).

## Cenários negativos

- **N1.** Declaração fora da janela do plano: recusada com erro de negócio, sem gravar.
- **N2.** Declaração para treino já `REALIZADO` (ou `PARCIAL`): não altera estado nem motivo.
- **N3.** Declaração duplicada: um único registro de declaração por treino (um `pulado_em`, um
  motivo), sem estado novo. Se a segunda declaração sobrescreve o motivo ou é ignorada é a Q10.
- **N4.** Treino de dia passado de plano rejeitado ou em revisão: não recebe declaração.
- **N5.** Semana já encerrada: declaração tardia não reabre o plano nem muda o estado dele; se a Q1
  permitir declarar depois do fechamento, só a declaração (`pulado_em`, motivo) é gravada (mesmo texto
  do cenário A9/N5 da spec).
- **N6.** Atleta sem plano na data: nada muda.
- **N7** (revisão de 2026-12-21; depende da Q2). Treino declarado e ainda `PENDENTE` quando o
  fechamento roda: com a Q2 em derivar, o fechamento o marca `PERDIDO` e preserva `pulado_em` e
  `motivo_pulo` (hoje `marcarTreinosPerdidos` só troca o estado e não os apaga); com a Q2 em valor
  próprio, o fechamento não o rebaixa a `PERDIDO`. Em qualquer opção ele sai do fechamento lido como
  declarado.

## Métrica de sucesso

Do handoff (seção 3), lida depois do deploy (`## Validação pós-deploy` do `tasks.md`, 5.1):

- taxa de `PERDIDO` declarados (`pulado_em` preenchido) entre os `PERDIDO` da janela — baseline 0 de
  30 (90 dias até 2026-12-20, medido como "0 com `motivo_pulo`"; reconferir o baseline por
  `pulado_em` na primeira leitura); o motivo é detalhe da leitura;
- dias exibidos como "pulado" sem declaração — baseline 30 de 30 no rótulo do front; alvo 0 por
  construção depois do deploy.

O limiar de sucesso da primeira taxa é a Q7. O gap não fecha no merge (Q4).

## Open Questions & Assumptions

Do handoff, seção 7 (Q1 a Q5), mais duas do refine (Q6, Q7) e três da revisão de 2026-12-21 (Q8 a
Q10). Nenhuma vira critério de aceite: cada resposta
muda o texto dos critérios acima, não os substitui. Todas são do fundador.

- **Q1. Janela da declaração retroativa:** resto da semana, até o fechamento do plano (domingo) ou N
  dias? Recomendação do CPO: até o fechamento do plano, a "janela do plano" que o Escopo já cita.
  Define também se um `PERDIDO` sem motivo já fechado aceita declaração (ver design D1).
- **Q2. Estado:** valor novo no enum `status_treino` (`PULADO`) ou derivar de `PERDIDO` +
  `pulado_em` (motivo como detalhe; ver "Outros fatos")? Recomendação do CPO: derivar, sem valor novo (restrição da seção 6 do handoff). O
  vocabulário de estado da onda é fixado pela Q1 de `fix-athlete-partial-execution`; esta resposta
  segue aquela. O texto do rótulo do não executado é decidido junto.
- **Q3. Pulo declarado deixa de contar como falta na aderência?** Recomendação do CPO: não; a
  aderência continua sendo cumprimento, o pulo declarado é contexto, não crédito.
- **Q4. GAP-149 não fecha no merge?** A segunda metade da recomendação do gap ("não fechar plano sem
  aprovação") fica fora. Recomendação do CPO: confirmar; é outra change (rotina do treinador e
  fechamento silencioso).
- **Q5. Fora do DoR.** A proposta derivada (handoff, seção 8: pergunta de fechamento da semana ao
  atleta) vira candidata a Gate 3? Decisão de roadmap; não entra nesta change em nenhum caso, e o DoR
  não espera por ela.
- **Q6. Forma do A3:** a aderência expõe a contagem de pulos declarados ao lado do número, ou a
  distinção fica só na tela e na fila? Pergunta acrescentada no refine (o HND A3 aceita as duas).
- **Q7. Limiar de sucesso** da taxa de `PERDIDO` declarados na leitura 5.1. Pergunta acrescentada no
  refine; o handoff dá a métrica sem limiar.
- **Q8. Texto do rótulo do não declarado** (acrescentada na revisão de 2026-12-21). Com a janela
  recomendada na Q1 ("até o fechamento"), todo `PERDIDO` sem declaração fica definitivo e o rótulo
  aparece sem ação possível — inclusive nos 3 de 30 `PERDIDO` com atividade sem vínculo no mesmo dia
  (o atleta treinou). O rótulo pode dizer "não fez"/"não executado" nesses casos ou precisa de texto
  neutro (ex. "sem registro")?
- **Q9. O treinador vê o motivo declarado, e o pulo declarado continua pesando no limiar do sinal de
  atenção?** (acrescentada na revisão de 2026-12-21). A8 só pede razões separadas na fila; um motivo
  como `DOR` (sinal de lesão) hoje não chega ao treinador. O peso no limiar está em aberto no design
  D4.
- **Q10. Segunda declaração do mesmo treino** (acrescentada na revisão de 2026-12-21): sobrescreve o
  motivo (como o design D1 descrevia) ou é ignorada/recusada, mantendo a primeira (leitura
  idempotente da N3)? Muda N3 e o teste 1.4.

Premissas:

- **P1:** derivar o estado (Q2) não exige migration — `motivo_pulo` e `pulado_em` já existem em
  `tb_treino_planejado` (`TreinoPlanejado.java:76`).
- **P2:** a declaração do atleta pode ser rara (0 de 30 hoje; o handoff atribui confiança 0,7 à
  proposta derivada por isso). A métrica 5.1 diz se a entrada é usada.

## Riscos

- **R1.** Esconder `PERDIDO` pode parecer relaxar a cobrança de execução. Mitigação: `PERDIDO` segue
  para não declarado; o que muda é o pulo declarado ser nomeado, e o número da aderência não muda (A3).
- **R2.** A distinção no estado pode afetar consumidores que leem `status_treino`. Mitigação: com a
  Q2 por derivar, o enum não muda e só os leitores nomeados (fila, `dayStatus.ts`,
  `selectTodayState.ts`) passam a ler `pulado_em` (e `motivo_pulo` como detalhe); nenhum
  consumidor novo.
- **R3.** Mudar o rótulo do não declarado sem entrada usável faz o atleta ver "não feito" sem saída.
  Mitigação: A6 e A7 entram juntos.
- **R4.** Colisão com `fix-athlete-partial-execution` na contagem da fila. Mitigação: Dependências.
- **R5** (pre-mortem, verificado). Reaproveitar o fluxo de `pularHoje` na declaração retroativa herda a
  aceitação de `PARCIAL`: ele recusa só `REALIZADO`/`CONCLUIDO` (`AtletaTreinoHojeServiceImpl.java:67-68`).
  Mitigação: a recusa de `PARCIAL` (N2) é uma guarda **nova**, declarada na spec e com teste próprio
  (1.3) e task 2.7, não um efeito do reaproveitamento.
- **R6** (pre-mortem, verificado). Usar `motivo_pulo` como marcador conta errado: o motivo é opcional e
  a declaração sem motivo sumiria da distinção, da fila e da métrica. Mitigação: `pulado_em` é o
  marcador em spec, leitores e consulta 5.1 (testes 1.10 e 3.1).
- **R7** (pre-mortem, suposição não conferida em teste). A declaração retroativa disputa a mesma janela
  com o fechamento semanal; `TreinoPlanejado` tem `@Version` (`:33`), mas a spec não define o resultado
  da disputa (declaração perde com 409 e o atleta repete, ou vence). Mitigação: definir o resultado na
  spec antes do GREEN e testar a concorrência com duas transações (1.11).

## Rollback

Reverter os PRs (backend e front). Sem migration destrutiva; com a Q2 por derivar, sem migration.
