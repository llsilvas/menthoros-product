# Proposal: add-imported-activity-partial-proposal

**Tamanho:** M · **Trilha:** Full (backend + front; contrato da API; migration aditiva; escrita de estado de execução)
**Iniciativa:** nenhuma — caso de produção posterior à foto do G5 (2026-12-07)
**Gaps:** nenhum
**Decisões:** EMENDA-1 (fundador, 2026-12-27): a importação propõe o parcial e o atleta confirma; fundador, 2026-12-27, sessão Claude Code: proposta só no dia, cobertura de 15% a 85%, fração por duração, card do treinador em change separada e anterior; fundador, 2026-12-27: passada do Codex dispensada na segunda versão (limite de uso da conta até 12:49)
**Evidências:** HND-importacao-propoe-parcial-20261227, EV-20261227-538, EV-20261227-539, GAP-191 (registro do atleta, fora do G5; o handoff o lista como gap, mas o verificador recusa gap em change sem iniciativa)

**IMPLEMENTATION_AUTHORIZATION:** GRANTED (fundador, 2026-12-27, "implemente agora"). Substitui a
espera até 2027-01-14 para reavaliar com dado de produção. Não autoriza deploy em produção.
`fix-coach-partial-workout-state` já foi mergeada.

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
- O atleta **confirma** (grava `PARCIAL` + fração, sem criar realizado) ou **recusa** (status e atividade
  não mudam; a proposta daquele planejado não volta).
- A conciliação automática não vincula atividade de um dia cujo parcial foi confirmado.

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
- **A3.** When o atleta recusa, Then o status do planejado e a atividade não mudam, a proposta daquele
  planejado não reaparece depois de recarregar, e "Concluí o treino", "Fiz só uma parte" e o pulo seguem
  disponíveis como hoje.
- **A4.** Sem confirmação do atleta o planejado nunca vira `PARCIAL` pela proposta: importação
  (intervals.icu, FIT, Strava), scheduler e fechamento semanal não a aplicam.
- **A5.** Não há proposta com cobertura abaixo de 15% ou acima de 85%, atividade de outro dia, registro
  manual, atividade vinculada, atividade que o motor vincularia, atividade triada por humano como não
  planejada, **duas ou mais atividades compatíveis no dia**, proposta já recusada, ou planejado fora de
  `PENDENTE`.
- **A6.** Depois de confirmar, o volume do dia é o mesmo de antes (a corrida conta uma vez, como avulsa),
  a conciliação automática não vincula atividade daquele dia a planejado algum, inclusive cópia vinda de
  outra fonte, e o treinador continua podendo levar o parcial a `PERDIDO`.
- **A7.** When o planejado de hoje é outro, ou a atividade ou a fração da proposta mudaram entre a
  exibição e a confirmação, Then a confirmação é recusada (409, ou 422 se não há mais proposta) e nada
  vira `PARCIAL`.

## Métrica de sucesso

- Taxa de propostas confirmadas entre as exibidas (colunas de `design.md` D4). Sem meta na primeira
  leitura: a amostra esperada é de poucos casos.
- Taxa semanal de `PARCIAL` entre os planejados (5.1 de `fix-athlete-partial-execution`, hoje 0).
- Para o treinador: entre os dias com atividade importada parcial e treino planejado, quantos terminam a
  semana como `PARCIAL` e quantos como `PENDENTE` ou `PERDIDO`. O baseline sai por SQL, retroativo, e
  conta também quem nunca abriu a tela.

## Impact

- **Backend:** `AtletaTreinoHojeService`, `TreinoHojeDto` (campo novo, aditivo), três endpoints `/me/*`,
  migration aditiva em `tb_treino_planejado`, `ReconciliationDecisionExecutor` (cálculo separado da
  gravação) e `CandidateSelector`.
- **Front:** `AthleteWorkoutPage`, `useTodayWorkout`, cliente da API e E2E.
- **Capability:** `athlete-workout-execution` (ainda não consolidada em `openspec/specs/`).
- **Deploy:** backend antes do front; o campo é aditivo.
- **Rollback:** reverter o front esconde a proposta. Reverter o backend remove a exclusão de D6, e aí uma
  atividade confirmada pode vincular um vizinho: sem o planejado de hoje nos candidatos, um empate que
  segurava o vínculo deixa de existir. Só acontece enquanto o scheduler ainda olha o dia da atividade
  (o anterior). Antes de reverter, conferir os `partial_confirmed_at` das últimas 48 h. As colunas nulas
  podem ficar.
- **Desvio declarado:** os campos em português de `TreinoPlanejado` não são renomeados nesta change
  (ADR-0007): a entidade inteira é legado e o rename quebraria o contrato do front.

## Riscos e mitigações

- **O atleta toca "Concluí o treino" com a proposta na tela** e o treino de 60% vira `REALIZADO`
  (comportamento atual, D22 da change anterior). Mitigação: a proposta fica acima das ações (D5).
- **Duas fontes importando a mesma corrida** deixam o atleta sem proposta (limite aceito em `design.md`;
  preferido a contar a corrida duas vezes).
- **Vínculo manual do treinador:** ligar a atividade confirmada ao mesmo planejado promove a `REALIZADO`
  (já é assim); ligá-la a outro conta a corrida duas vezes na aderência. Limite declarado.
- **Poucos casos** (2 em 60 dias): a métrica pode não ser conclusiva; o custo é contido.

## Open Questions & Assumptions

Decididas pelo fundador em 2026-12-27:

- **Fração:** duração feita ÷ prescrita, também com etapas. O parcial declarado usa etapas feitas ÷
  etapas (`AtletaTreinoHojeServiceImpl.java:226-231@7ab7b6f`); a divergência é aceita.
- **Faixa:** 15% a 85%. Fora dela nada muda.
- **Prazo:** só no dia. Quem sincroniza depois de fechar o app não vê a proposta (limite aceito).
- **Ordem:** o card do treinador sai antes; esta proposta espera o dado da declaração manual.

OQ4 e OQ5 (duas atividades no dia) foram resolvidas pelo desenho revisado: com duas ou mais não há
proposta.

**Hipótese (não é critério):** atividade que cobre só parte do prescrito é minoria (2 curtas contra 65
órfãs em 60 dias).

**Premissas:** a atividade importada do dia já chegou quando o atleta abre a tela (a tela não atualiza
sozinha); a data da atividade é a do fuso do atleta, como o "Concluí" já assume.

## Premissas conferidas no código

Backend `7ab7b6f`, front `c9cdb30`, ambos `develop` em 2026-12-27.

- `CandidateSelector` só é usado pelos três caminhos automáticos (`7ab7b6f`):
  `DailyActivitySyncSchedulerImpl.java:156`, `IntervalsIcuActivityPersister.java:75`,
  `FitWorkoutReconciler.java:55`.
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

## DoR (2026-12-27)

- **NOT READY** sobre `5395569c` (backend `7ab7b6f`, front `1a94eda`): Codex (7 Major) e duas passadas do
  `spec-reviewer` (2 Critical e 4 Major; 5 Major). Achados: corrida completa ignorada e aquecimento
  proposto; corrida contada duas vezes por cópia; "score < 0,80" diferente de "o motor não vincularia";
  ordem de lock invertida; atividade Strava invisível ao treinador, ao contrário do afirmado; A7 maior que
  o desenho; scheduler só de atletas com Strava. Respondidos pela segunda versão do `design.md`.
- **READY** sobre `bc8a5f86` (`spec-reviewer`, depois de duas correções). Codex não rodou sobre a segunda
  versão: dispensado pelo fundador.
