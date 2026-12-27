# Proposal: add-imported-activity-partial-proposal

**Tamanho:** M · **Trilha:** Full (backend + front; contrato da API; migration aditiva; escrita de estado de execução)
**Iniciativa:** nenhuma — caso de produção posterior à foto do G5 (2026-12-07)
**Gaps:** nenhum
**Decisões:** EMENDA-1 (fundador, 2026-12-27): a importação propõe o parcial e o atleta confirma; fundador, 2026-12-27, sessão Claude Code: proposta só no dia, cobertura de 15% a 85%, fração por duração, card do treinador em change separada e anterior
**Evidências:** HND-importacao-propoe-parcial-20261227, EV-20261227-538, EV-20261227-539, GAP-191 (registro do atleta, fora do G5; o handoff o lista como gap, mas o verificador recusa gap em change sem iniciativa)

**IMPLEMENTATION_AUTHORIZATION:** NOT_GRANTED (autoriza só a spec; implementação e deploy não).

**Momento:** não entra em implementação antes de 3 a 4 semanas de uso da declaração manual em produção
(desde 24/25-12-2026): reavaliar a partir de 2027-01-14, com o dado de parciais declarados e órfãs sem
registro. `fix-coach-partial-workout-state` sai antes.

## Why

Uma atividade do relógio que cobre só parte do prescrito não fecha o vínculo automático. O planejado fica
`PENDENTE`, e o treinador lê como não cumprido um treino feito em parte. O atleta só registra o parcial se
abrir a tela no mesmo dia, tocar "Fiz só uma parte" e contar o quanto fez.

Caso de 2026-12-26 (produção): planejado de 55 min / 7,85 km / 3 etapas; atividade de 33,6 min / 5,06 km;
score 0,45, atividade órfã, planejado `PENDENTE`. Em 60 dias: 65 atividades órfãs, 1 com planejado
pendente no mesmo dia, 2 cobrindo de 15% a 85% da duração prescrita, zero `PARCIAL` gravado desde a V126
(medição de 2026-12-27, não reconferida aqui: é dado de produção).

## What Changes

- A tela do treino do dia passa a mostrar uma **proposta de execução parcial** quando há atividade
  importada de hoje, sem vínculo, que cobre parte do prescrito. A proposta traz a fração já calculada.
- O atleta **confirma** (grava `PARCIAL` + fração, sem criar realizado) ou **recusa** (nada muda no
  planejado nem na atividade; a proposta daquela atividade não volta).
- A conciliação automática passa a ignorar a atividade cujo parcial foi confirmado, e as cópias dela.

### Emenda a `fix-athlete-partial-execution`

Vem de **decisão do fundador de 2026-12-27** (HND-importacao-propoe-parcial-20261227, seção 5).

- **Q7** ("o atleta declara na tela, o sistema não infere"; `proposal.md` daquela change, `:425-428`) é
  emendada: no caminho da importação, o sistema calcula a fração e o atleta confirma.
- **A8** ("a importação do relógio não grava `PARCIAL`"; `:317`) é emendada só no que descreve o caminho
  do atleta. A frase continua verdadeira ao pé da letra: a importação segue sem gravar `PARCIAL`, e os
  cenários A8, A8b e N11 da spec continuam válidos. Quem grava é a confirmação do atleta.
- A declaração manual "Fiz só uma parte" continua como está.

### Não muda

Limiar do vínculo automático (0,80 / 0,50) e pesos do score; enum de status; fórmula de aderência;
`fracao_execucao`; quem pode levar `PARCIAL` a `PERDIDO`.

### Fora de escopo

Parcial ou conclusão de dia passado (GAP-188); atividade de outro dia que fica órfã (GAP-189); leitura da
fração (percentual) pelo treinador (Q8; o card "Feito em parte" está em `fix-coach-partial-workout-state`); fechamento semanal (GAP-149); notificação ou push avisando da proposta.

## Critérios de aceite

"Fração proposta" é a definida em `design.md` D2. A faixa de cobertura é de 15% a 85%, inclusive.

- **A1.** Given um treino planejado visível de hoje `PENDENTE` e uma atividade importada de hoje, de tipo
  compatível, sem vínculo, cobrindo 60% do prescrito, When o atleta abre a tela do treino do dia, Then vê
  a proposta com a fração, e antes de confirmar o planejado segue `PENDENTE` e a atividade avulsa.
- **A2.** When o atleta confirma, Then o planejado fica `PARCIAL` com a fração exibida, o dia vale essa
  fração na aderência diária, semanal e de 4 semanas, como o parcial declarado, e nenhum
  `TreinoRealizado` é criado nem vinculado.
- **A3.** When o atleta recusa, Then planejado e atividade não mudam de estado, a proposta daquela
  atividade não reaparece depois de recarregar, e "Concluí o treino", "Fiz só uma parte" e o pulo seguem
  disponíveis como hoje.
- **A4.** Sem confirmação do atleta o planejado nunca vira `PARCIAL`: importação (intervals.icu, FIT,
  Strava), scheduler e fechamento semanal não aplicam a proposta.
- **A5.** Não há proposta para cobertura abaixo de 15% ou acima de 85%, atividade de outro dia, registro manual, treino `REALIZADO`, `CONCLUIDO`,
  `PARCIAL` ou `PERDIDO`, atividade sem planejado compatível no dia, atividade já vinculada ou que o
  motor vincularia sozinho (score ≥ 0,80), nem atividade triada por humano como não planejada.
- **A6.** Depois de confirmar, o volume do dia é o mesmo de antes (a corrida conta uma vez, como avulsa),
  a conciliação automática não vincula aquela atividade a nenhum planejado, e o treinador continua
  podendo levar o parcial a `PERDIDO`. Vale também para cópia da mesma corrida vinda de outra fonte.
- **A7.** When o planejado de hoje muda entre a exibição e a confirmação, Then a confirmação é recusada e
  nenhum treino fica `PARCIAL`.

## Métrica de sucesso

- Taxa de propostas confirmadas entre as exibidas (colunas de `design.md` D4). Sem meta na primeira
  leitura: a amostra esperada é de poucos casos.
- Taxa semanal de `PARCIAL` entre os planejados (5.1 de `fix-athlete-partial-execution`, hoje 0).
- Para o treinador: entre os dias com atividade importada parcial e treino planejado, quantos terminam a
  semana como `PARCIAL` e quantos como `PENDENTE` ou `PERDIDO`. O baseline sai por SQL, retroativo, e
  conta também quem nunca abriu a tela.

## Impact

- **Backend:** `AtletaTreinoHojeService` (proposta, confirmar, recusar), `TreinoHojeDto` (campo novo,
  aditivo), três endpoints `/me/*`, migration aditiva em `tb_treino_realizado`, filtro na conciliação.
- **Front:** `AthleteWorkoutPage` e o cliente da API.
- **Capability:** `athlete-workout-execution`.
- **Deploy:** backend antes do front; o campo é aditivo.
- **Rollback:** reverter o front esconde a proposta; as colunas novas são nulas e podem ficar. `PARCIAL`
  já confirmado é igual ao declarado e permanece.

## Riscos e mitigações

- **O atleta toca "Concluí o treino" com a proposta na tela** e o treino de 60% vira `REALIZADO`
  (comportamento atual, D22 da change anterior). Mitigação: a proposta fica acima das ações (D5).
- **A mesma corrida chega por duas fontes** (FIT e Strava têm `externalId` diferentes, e a deduplicação
  entre fontes só existe no baseline): recusa e confirmação valem para as cópias, pela regra de ±5% (D6).
  Cópia que difira mais que isso escapa.
- **Concorrência com a conciliação e com o re-sync do Strava** pode vincular a atividade confirmada ou
  apagar o marcador. Mitigação em D4 e D6, com teste concorrente.
- **Vínculo manual do treinador:** ligar a atividade confirmada ao **mesmo** planejado promove a
  `REALIZADO` (já é assim); ligá-la a **outro** planejado conta a corrida duas vezes na aderência. Limite
  declarado.
- **Poucos casos** (2 em 60 dias): a métrica pode não ser conclusiva; o custo é contido por derivar a
  proposta na leitura, sem rotina nova.

## Open Questions & Assumptions

Decididas pelo fundador em 2026-12-27:

- **Fração:** duração feita ÷ prescrita, também com etapas. O parcial declarado usa etapas feitas ÷
  etapas (`AtletaTreinoHojeServiceImpl.java:226-231@7ab7b6f`); a divergência é aceita.
- **Faixa:** 15% a 85%. Fora dela nada muda.
- **Prazo:** só no dia. Quem sincroniza depois de fechar o app não vê a proposta (limite aceito).
- **Ordem:** o card do treinador sai antes; esta proposta espera o dado da declaração manual.

| # | Questão em aberto | Recomendação | Quem responde | Bloqueia implementar? |
|---|---|---|---|---|
| OQ4 | Duas atividades compatíveis no dia: qual propor? Recusada a primeira, propor a segunda? | a de maior score, mesmo desempate do "Concluí" (`AtletaTreinoHojeServiceImpl.java:164-168`); a segunda pode ser proposta | engenharia, no DoR | não |
| OQ5 | Duas atividades que somadas cobrem o treino (corrida interrompida) | não somar | fundador | não |

**Hipótese (não é critério):** atividade que cobre só parte do prescrito é minoria (2 curtas contra 65
órfãs em 60 dias).

**Premissas:** a atividade importada do dia já chegou quando o atleta abre a tela (a tela não atualiza
sozinha); a data da atividade é a do fuso do atleta, como o "Concluí" já assume.

## Premissas conferidas no código

Backend `7ab7b6f`, front `c9cdb30`, ambos `develop` em 2026-12-27.

- Cortes 0,80 / 0,50 e `ORPHANED` sem candidato: `MatchingDecisionEngineImpl.java:18-20,51-84`;
  `ReconciliationDecisionExecutor.java:124-143`.
- Pesos 0,45 / 0,35 / 0,20 e componente zerado acima de 35% de desvio: `MatchingScoreCalculatorImpl.java:18-20,56-106`.
- `PARCIAL` fora dos candidatos: `CandidateSelector.java:62-64`.
- Importação grava `REALIZADO`: `IntervalsIcuActivityMapper.java:87`.
- O parcial resolve só o planejado de hoje e só nasce da declaração: `AtletaTreinoHojeServiceImpl.java:189-211,264-269`.
- Rota `POST /api/v1/atletas/me/treinos/hoje/parcial`, papéis ATLETA/ADMIN: `AtletaTreinoController.java:173-174`.
- Botão "Fiz só uma parte", oculto quando há exatamente 1 etapa: `AthleteWorkoutPage.tsx:113,216-222`.
- Só o FIT e o intervals.icu conciliam na entrada (`FitWorkoutReconciler.java:55-56`,
  `IntervalsIcuActivityPersister.java:75-76`); o scheduler concilia o dia anterior de tudo que está
  `PENDENTE` de sincronização (`DailyActivitySyncSchedulerImpl.java:135-158`), e Strava e intervals.icu
  gravam assim (`StravaActivityServiceImpl.java:670`, `IntervalsIcuActivityMapper.java:89`).

## Revisões (2026-12-27)

- **Produto:** Refine. Incorporado: card do treinador (change separada), teto de cobertura, prazo da
  proposta, ordem na fila, métrica que conta quem não abriu a tela.
- **Adversarial (Codex):** `needs-attention`, quatro achados altos, todos incorporados: corrida com a
  conciliação e com o re-sync (D4, D6), confirmação sem identificar o planejado (D3, A7), cópia entre
  fontes (D6). O desenho revisado não passou por segunda rodada.
