# season-plan-weekly-integration

> Promovida do épico `add-season-plan-macrocycle` (2026-11-30), ajustada ao entregue por
> `add-season-plan-weekly-context` e `add-season-plan-load-enforcement`. Decisão registrada no ADR-0014
> ("Temporada como teto da carga semanal, não piso"). Os gatilhos de replanejamento ficaram no ticket aberto
> `add-season-plan-replanning`.

## Requirements

### Requirement: Semana da temporada como contexto da geração

O `PlanGenerationContextLoader` SHALL carregar um `SeasonWeekSnapshot` (`seasonWeekId`, `weekIndex`,
`totalWeeks`, `phase`, `targetTss`, `targetVolumeKm`, `longRunKm`, `deload`, `keySessions`, próximo marco)
no `PlanGenerationContext` e no `PlannerInputSnapshot` somente quando `season-plan.enabled = true`, o atleta
tem temporada `ACTIVE` e existe `SeasonWeek` com `weekStart` igual à segunda-feira da semana de referência.

Em qualquer outro caso (flag desligada, sem temporada ativa, só `PROPOSED`, semana fora da temporada), o
snapshot SHALL ser vazio e a geração SHALL ser byte a byte a anterior.

#### Scenario: Atleta com temporada ativa
- **WHEN** a semana de referência corresponde à semana 9 da temporada ativa
- **THEN** o contexto carrega fase, `targetTss`, `targetVolumeKm`, `longRunKm`, descarga, sessões-chave e
  próximo marco daquela semana

#### Scenario: Atleta sem temporada ativa
- **WHEN** o atleta não tem temporada `ACTIVE`, ou tem só `PROPOSED`
- **THEN** o snapshot é vazio e o prompt é idêntico ao golden anterior

#### Scenario: Semana fora da temporada
- **WHEN** a semana de referência é posterior à semana da prova
- **THEN** o snapshot é vazio e a geração segue o caminho anterior

---

### Requirement: Fase da semana derivada da temporada

A fase da semana SHALL seguir a precedência: lesão (`phaseOverride` da política de lesão) > pós-prova (prova
realizada nos 7 dias anteriores à segunda-feira da semana) > fase da semana da temporada > derivação por dias
até a prova. A precedência SHALL valer no motor (`PlannerEngine`, com `planner-engine.enabled` ou `shadow`) e
no prompt; no prompt, com lesão ou pós-prova, o bloco de posição no ciclo SHALL declarar que essa fase
prevalece sobre a da temporada.

Com `planner-engine.shadow = true`, o sistema SHALL contar `season-plan.phase.divergence.count` (tags
`seasonPhase`, `heuristicPhase`, `tenant`) quando a fase da temporada difere da heurística, sem corrigir
nenhuma das duas. Com o shadow desligado, a métrica SHALL NOT ser produzida.

#### Scenario: Fase da temporada diverge da heurística
- **WHEN** a semana da temporada está em `PEAK`, a heurística daria `BUILD` e o shadow está ligado
- **THEN** a fase usada é `PEAK` e a métrica de divergência é incrementada

#### Scenario: Lesão sobrepõe a temporada
- **WHEN** a semana da temporada está em `PEAK` e há lesão ativa
- **THEN** vale a fase de lesão

#### Scenario: Pós-prova sobrepõe a temporada
- **WHEN** o atleta correu uma prova no sábado anterior à semana e a temporada está em `BUILD`
- **THEN** vale `POST_RACE`, e o prompt declara que a fase de pós-prova prevalece

---

### Requirement: Posição no ciclo no prompt de geração

Com snapshot presente, o `PeriodizacaoPromptFormatter` SHALL emitir o bloco "POSIÇÃO NO CICLO DA TEMPORADA"
no lugar da seção legada "PERIODIZAÇÃO E FASE ATUAL", com: semana N de M, fase da temporada, alvo de TSS da
semana, volume alvo, longão previsto, a linha `Sessões-chave (texto do treinador): "<texto>"` quando houver
(uma linha, até 500 caracteres, aspas trocadas por apóstrofo), semana de descarga (sim/não) e próximo marco
com data, ou "sem marco à frente".

O alvo de TSS do bloco SHALL ser:

- com o skeleton no caminho de enforcement (requisito seguinte), o alvo resolvido do skeleton, sem as reduções
  do prompt por cima;
- fora dele, o `targetTss` da semana com as reduções por fadiga do prompt: × 0,55 com TSB abaixo de
  `TSB_SOBRECARGA` ou semanas de progressão contínua em alerta; × 0,75 com TSB entre `TSB_SOBRECARGA` e
  `TSB_FADIGA_MODERADA`.

O prompt SHALL NOT conter o "TSS Alvo Semanal" calculado como `ctlAlvo × 7` nem a fase por semanas faltando
quando há snapshot. Sem snapshot, o prompt SHALL permanecer como antes.

#### Scenario: Prompt com temporada
- **WHEN** a geração roda na semana 9 de 18, em `BUILD`, com marco no fim da semana
- **THEN** o prompt traz a posição no ciclo, o alvo e o marco, e não traz a seção de periodização legada

#### Scenario: Fadiga moderada sem enforcement
- **WHEN** há snapshot, o enforcement está desligado e o TSB está entre `TSB_SOBRECARGA` e
  `TSB_FADIGA_MODERADA`
- **THEN** o alvo do bloco é `targetTss × 0,75`

#### Scenario: Alvo cortado com enforcement
- **WHEN** o skeleton resolveu 546 a partir de um `targetTss` de 620
- **THEN** o alvo do bloco é 546

#### Scenario: Sessões-chave
- **WHEN** a semana tem `keySessions` "5x1km no limiar"
- **THEN** o bloco traz a linha de sessões-chave com esse texto, com qualquer valor da flag de enforcement

---

### Requirement: Alvo de carga a partir da temporada, sob as proteções existentes

Com `season-plan.enforcement.enabled = true` (default `false`), snapshot presente e `targetTss > 0`, o
`LoadTargetResolver` SHALL resolver o alvo semanal nesta ordem (segurança > temporada > progressão reativa):

1. base = `targetTss` da semana; progressão reativa positiva e step-back SHALL NOT se aplicar;
2. fase de redução (lesão/pós-prova): alvo = base × 0,5;
3. progressão `REDUZIR` (fora de cold-start): alvo = min(alvo, CTL × 7 × (1 + ajuste)), com ajuste ≤ 0;
4. teto de rampa (fora de cold-start): alvo = min(alvo, 7 × (CTL + 8)); em `TAPER`/`RACE_WEEK`, também
   min(alvo, CTL × 7);
5. cold-start (com `calibrationStage`): alvo = min(alvo, alvo de cold-start), sem os passos 3 e 4;
6. teto da temporada: o alvo SHALL NOT passar do `targetTss`.

Com fase vinda da temporada, o `PlannerEngine` SHALL NOT aplicar a `TaperStrategy` sobre o alvo. A banda
SHALL ser o alvo resolvido ± 10% (± 25% em cold-start). O `WeeklyLoadTarget` SHALL registrar
`seasonTargetTss` e `seasonCutReason` (`REDUCAO_FASE`, `PROGRESSAO_REDUZIR`, `TETO_RAMPA`, `CONTENCAO_PROVA`
ou `COLD_START`, o mais restritivo; nulo sem corte). A semana da temporada SHALL NOT ser alterada pelo
planner, e a semana anterior realizada abaixo do alvo SHALL NOT gerar acréscimo compensatório.

O efeito no plano gerado SHALL exigir `planner-engine.enabled = true`; só com `planner-engine.shadow = true`,
o alvo novo vale para o skeleton auditado. Sem a flag, sem snapshot ou com `targetTss` nulo, vale o caminho
legado.

#### Scenario: Teto de rampa corta o alvo da temporada
- **WHEN** a semana pede 620 TSS e o CTL é 70
- **THEN** o alvo resolvido é 546, a banda é [491,4; 600,6], `seasonCutReason = TETO_RAMPA` e a semana da
  temporada continua com 620

#### Scenario: Progressão reativa acima da temporada
- **WHEN** a semana pede 400 TSS, o CTL é 60 e a progressão indicaria +10%
- **THEN** o alvo resolvido é 400 e `seasonCutReason` é nulo

#### Scenario: Semana de taper sem dupla redução
- **WHEN** a semana `TAPER` pede 300 TSS, o CTL é 50 e a progressão é `MANTER`
- **THEN** o alvo resolvido é 300 e a `TaperStrategy` não é aplicada

#### Scenario: Lesão sobre a temporada
- **WHEN** há lesão ativa, a semana pede 400 TSS e o CTL é 60
- **THEN** o alvo resolvido é 200 com `seasonCutReason = REDUCAO_FASE`

#### Scenario: Cold-start com piso acima da temporada
- **WHEN** há `calibrationStage`, o alvo de cold-start é 120 (piso) e a semana pede 100 TSS
- **THEN** o alvo resolvido é 100 e `seasonCutReason` é nulo

#### Scenario: Semana perdida não é compensada
- **WHEN** a semana anterior foi realizada a 40% do alvo, a semana pede 400 TSS e o CTL é 60
- **THEN** o alvo resolvido é 400

#### Scenario: Enforcement desligado
- **WHEN** `season-plan.enforcement.enabled = false`
- **THEN** alvo, banda, taper e compliance são os legados

---

### Requirement: Compliance do plano semanal contra a temporada

Quando o skeleton está no caminho de enforcement (`seasonTargetTss` presente), o compliance SHALL verificar,
no estágio 2 do persister (`planner-engine.enabled = true`) e na auditoria do shadow:

- volume: `TSS_FORA_DA_FAIXA`, com a banda do alvo resolvido;
- longão, quando `longRunKm > 0`: `LONGAO_DIVERGENTE_DA_TEMPORADA` quando o plano não tem sessão `LONGO`, ou
  quando a de maior `distanciaKm` difere do `longRunKm` em mais que
  `season-plan.enforcement.long-run-tolerance-pct` (default 15, limite inclusivo); sessão `LONGO` sem
  `distanciaKm` SHALL NOT ser avaliada. O `GeneratedSessionSnapshot` SHALL carregar `distanciaKm`.

`LONGO_ACIMA_TETO` SHALL ser suspenso para a sessão `LONGO` dentro da tolerância do `longRunKm`. Com
`seasonCutReason` `REDUCAO_FASE`, `PROGRESSAO_REDUZIR`, `COLD_START` ou `CONTENCAO_PROVA`, a checagem de
longão da temporada SHALL NOT rodar e `LONGO_ACIMA_TETO` SHALL NOT ser suspenso.

Violação SHALL seguir `planner-engine.fail-open`: `true` (default) persiste o plano `FAILED` com revisão
obrigatória; `false` responde 422. No shadow, a violação SHALL vetar a auto-aprovação. O estágio 2 SHALL
contar `planner.compliance.violation.count` com tag `key`, mesmo sem shadow. Invariantes de segurança
existentes SHALL continuar falhando fechado com 422.

#### Scenario: Volume fora da banda
- **WHEN** o TSS total do plano fica fora da banda do alvo resolvido
- **THEN** o plano nasce `FAILED` com revisão obrigatória, sem 422, e
  `planner.compliance.violation.count{key=TSS_FORA_DA_FAIXA}` é incrementado com o shadow desligado

#### Scenario: Longão divergente
- **WHEN** a semana prevê `longRunKm` 20 e o plano traz um `LONGO` de 24 km
- **THEN** há `LONGAO_DIVERGENTE_DA_TEMPORADA`; com 23 km, não há

#### Scenario: Longão previsto concentrado
- **WHEN** a semana prevê 24 km e o `LONGO` tem 24 km com TSS acima de 40% do alvo
- **THEN** não há `LONGO_ACIMA_TETO`; o mesmo `LONGO` com 30 km tem as duas violações

#### Scenario: Longão sem distância
- **WHEN** a semana prevê 20 km e o `LONGO` não tem `distanciaKm`
- **THEN** não há `LONGAO_DIVERGENTE_DA_TEMPORADA` e `LONGO_ACIMA_TETO` é avaliado como antes

---

### Requirement: Vínculo do plano semanal à semana da temporada

Com snapshot presente, o `PlanoSemanal` SHALL gravar `seasonWeekId` e `targetDeviationPct = round1((Σ
tssPlanejado dos treinos persistidos − targetTss) / targetTss × 100)`, calculado depois das transformações dos
treinos e antes da auto-aprovação; treino sem `tssPlanejado` conta 0. Com `targetTss` nulo ou ≤ 0,
`targetDeviationPct` SHALL ser nulo e `seasonWeekId` gravado mesmo assim. Sem snapshot, ambos SHALL ficar
nulos. A FK `tb_plano_semanal.season_week_id` SHALL usar `ON DELETE SET NULL`.

#### Scenario: Plano gerado com temporada
- **WHEN** um plano semanal é gerado para a semana 9 da temporada
- **THEN** o plano guarda `seasonWeekId` e `targetDeviationPct` pela fórmula

#### Scenario: Plano gerado sem temporada
- **WHEN** o atleta não tem temporada ativa
- **THEN** `seasonWeekId` e `targetDeviationPct` ficam nulos

---

### Requirement: Aprovação do plano semanal não altera a temporada

Editar, adicionar ou remover treinos de um `PlanoSemanal` SHALL NOT alterar nenhuma `SeasonWeek`.

Na primeira transição para `APROVADO` de um plano com `season_week_id` cuja semana tem `targetTss > 0`, o
sistema SHALL registrar `deltaPct = (TSS planejado aprovado − targetTss) / targetTss × 100` como
`season-plan.approved.deviation.abs.pct` (módulo do delta, tags `origem` = `COACH` | `AUTO_CONFIANCA_ALTA` e
`direcao` = `ACIMA` | `ABAIXO` | `NO_ALVO`) e no log `season-plan.week-approved` com o sinal, com qualquer
valor da flag de enforcement. Reaprovação SHALL NOT registrar outra amostra.

#### Scenario: Treinador aprova abaixo do alvo
- **WHEN** a semana tem `targetTss` 400 e o plano aprovado pelo treinador soma 360
- **THEN** a métrica registra 10 com `origem=COACH,direcao=ABAIXO`, o log traz −10 e a `SeasonWeek` não muda

#### Scenario: Auto-aprovação
- **WHEN** o plano é auto-aprovado na geração com semana da temporada
- **THEN** ele já tem `season_week_id` e a métrica registra com `origem=AUTO_CONFIANCA_ALTA`
