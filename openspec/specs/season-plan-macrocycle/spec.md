# season-plan-macrocycle

> Promovida do épico `add-season-plan-macrocycle` (2026-11-30), ajustada ao que as fatias
> `add-season-plan-*` (arquivadas em `changes/archive/2026-11/`), `season-plan-start-volume` e
> `add-season-recalculate-from-week` entregaram. Vocabulário do código (ADR-0007): temporada =
> `PlanoTreino` com `seasonStatus` (`PROPOSED`, `ACTIVE`, `ARCHIVED`, `COMPLETED`); semana =
> `SeasonWeek` (`weekIndex`, `weekStart`, `phase`, `targetTss`, `targetVolumeKm`, `longRunKm`, `deload`,
> `keySessions`, `milestoneRaceId`, `valueSource`). Rotas sob `/api/v1/atletas/{atletaId}/season-plans`.

## Requirements

### Requirement: Flag e autorização dos endpoints da temporada

Os endpoints do treinador (`/api/v1/atletas/{atletaId}/season-plans/**`) SHALL ser restritos aos papéis
`TECNICO` e `ADMIN` e ao atleta da assessoria do usuário (`@RequireTenant`). A autorização SHALL rodar antes
da flag.

Com `season-plan.enabled = false` (default), esses endpoints SHALL responder 404 com `code:
SEASON_PLAN_DISABLED` no corpo, e o endpoint do atleta (`GET /api/v1/atletas/me/season-plan`) SHALL
responder 204.

#### Scenario: Atleta chama endpoint do treinador
- **WHEN** um usuário `ATLETA` chama a geração, a leitura, a aprovação ou qualquer rota de ajuste
- **THEN** a resposta é 403, com a flag ligada ou desligada

#### Scenario: Atleta de outra assessoria
- **WHEN** um treinador da assessoria B chama qualquer rota com o `atletaId` de um atleta da assessoria A
- **THEN** a resposta é 403 e nada é gravado

#### Scenario: Flag desligada
- **WHEN** `season-plan.enabled = false` e um treinador chama qualquer endpoint da temporada
- **THEN** a resposta é 404 com `code: SEASON_PLAN_DISABLED`

---

### Requirement: Geração determinística da proposta de temporada

Quando o treinador aciona `POST /api/v1/atletas/{atletaId}/season-plans`, o sistema SHALL gerar, para a
prova-alvo do atleta, um `PlanoTreino` `PROPOSED` (versão 1) com uma `SeasonWeek` por semana de segunda a
domingo, da segunda-feira da semana corrente até a semana da prova, inclusive, contando "hoje" no fuso
`America/Sao_Paulo`. A resposta SHALL ser 201 com a temporada.

O `PlanoTreino` gerado SHALL ter `nome`, `descricao` e `objetivo` preenchidos a partir da prova. Cada semana
SHALL ter `phase` entre BASE, BUILD, PEAK, TAPER e RACE_WEEK e `valueSource = ENGINE`; o `targetTss` de cada
semana SHALL ser o alvo final, com descarga e taper embutidos.

A geração SHALL ser determinística (mesma prova, baseline e `Clock` produzem os mesmos valores) e SHALL NOT
chamar LLM. O cadastro de prova, pelo treinador ou pelo atleta, SHALL NOT gerar temporada.

A geração SHALL responder:

- 200 com a proposta existente, sem rodar o motor, quando já há `PROPOSED` para a mesma prova;
- 409 quando o atleta já tem temporada `ACTIVE` (gerar sobre a ativa é replanejamento) ou `PROPOSED` de
  outra prova;
- 422, sem gravar nada, quando o atleta não tem prova-alvo, a prova está `CANCELADA`, não tem data, já
  passou ou está a menos de 2 semanas, ou quando falta uma base de partida (CTL ou volume).

#### Scenario: Prova-alvo com janela suficiente
- **WHEN** hoje é segunda 2026-11-16 e a prova-alvo é no domingo 2027-04-04
- **THEN** nasce uma temporada `PROPOSED` com 20 semanas, a 20ª começando em 2027-03-29, cada uma com
  fase, `targetVolumeKm`, `targetTss`, `longRunKm` e `deload`, todas com `valueSource = ENGINE`

#### Scenario: Geração reprodutível
- **WHEN** a geração roda duas vezes com a mesma prova, baseline e `Clock`
- **THEN** os valores de todas as semanas são idênticos

#### Scenario: Proposta já existente
- **WHEN** existe `PROPOSED` para a prova-alvo e o treinador gera de novo
- **THEN** a resposta é 200 com a mesma temporada e nenhuma outra é criada

#### Scenario: Temporada ativa existente
- **WHEN** o atleta já tem temporada `ACTIVE` e o treinador gera
- **THEN** a resposta é 409

#### Scenario: Prova a menos de 2 semanas
- **WHEN** a prova-alvo cai na semana seguinte à corrente
- **THEN** a resposta é 422 e nada é gravado

#### Scenario: Prova cadastrada pelo atleta
- **WHEN** o atleta cadastra uma prova-alvo
- **THEN** nenhuma temporada é criada

---

### Requirement: Template de fases default constante

A distribuição de fases SHALL vir de um template default único, constante no `SeasonPlanner` (sem tabela nem
template por assessoria), com as semanas por fase na duração mínima de `RacePreparationRule`:

| Mínimo | Base | Construção | Pico | Polimento | Semana da prova |
|---|---|---|---|---|---|
| 8 (5 km) | 3 | 2 | 2 | 0 | 1 |
| 10 (10 km) | 4 | 3 | 2 | 0 | 1 |
| 12 (21 km) | 4 | 3 | 3 | 1 | 1 |
| 16 (42 km) | 6 | 4 | 3 | 2 | 1 |

Distância `CUSTOMIZADA` SHALL usar a linha da faixa de `RacePreparationRule`. Semanas além do mínimo SHALL
ir para a Base.

Com menos semanas que o mínimo, a temporada SHALL nascer com `shortPreparation = true` e as fases SHALL ser
cortadas em ordem, não proporcionalmente: CTL de partida ≥ 40 corta Base → Construção → Pico; abaixo de 40,
Construção → Pico → Base. O Polimento SHALL ser cortado só quando o resto acabou; a Semana da prova SHALL
NOT ser cortada.

#### Scenario: Meia-maratona curta com base
- **WHEN** a prova-alvo é KM_21 a 6 semanas e o CTL de partida é ≥ 40
- **THEN** nascem 6 semanas com `shortPreparation = true`: Construção 1, Pico 3, Polimento 1, Semana da
  prova 1

#### Scenario: Meia-maratona curta sem base
- **WHEN** a prova-alvo é KM_21 a 6 semanas e o CTL de partida é < 40
- **THEN** nascem 6 semanas: Base 4, Polimento 1, Semana da prova 1

#### Scenario: Maratona com semanas além do mínimo
- **WHEN** a prova-alvo é KM_42 a 20 semanas
- **THEN** as fases são Base 10, Construção 4, Pico 3, Polimento 2, Semana da prova 1

---

### Requirement: Bases de partida da temporada

O CTL de partida SHALL ser o último `MetricasDiarias` projetado até hoje por `CTL × e^(−dias/42)`, quando o
primeiro registro tem ao menos 42 dias e o valor projetado é > 0; senão, o `ctlEstimado` do
`AthleteBaselineState` limitado a 40, se > 0. O TSS de partida SHALL ser `CTL × 7`.

O volume de partida SHALL ser a mediana dos km das 8 semanas completas antes da corrente, contando só
treinos que contam na carga (`contaNaCarga`) e semana sem treino como 0. Mediana zero SHALL cair no
`volumeSemanalMax` do onboarding, se > 0.

O longão de partida (`initialLongRunKm`) SHALL ser a maior distância de treino que conta na carga, fora do
tipo `PROVA`, nas 6 semanas completas antes da corrente; sem treino elegível, SHALL ser nulo.

Faltando o CTL ou o volume, a geração SHALL responder 422 dizendo qual base falta.

A temporada SHALL persistir a evidência da partida: `initialVolumeKm`, `proposedVolumeKm`,
`initialVolumeSource` (`MEDIAN`, `ONBOARDING` ou `COACH`), `initialLongRunKm` e as 8 somas semanais
(`volumeHistory`), expostas na resposta.

#### Scenario: Semana atípica não derruba a partida
- **WHEN** as 8 semanas têm 20 km em sete delas e 60 km em uma
- **THEN** o volume de partida é 20 km, com origem `MEDIAN`

#### Scenario: Pouco histórico
- **WHEN** há treino em só 2 das 8 semanas
- **THEN** a mediana é 0 e a partida é o `volumeSemanalMax` do onboarding, com origem `ONBOARDING`; sem ele,
  a resposta é 422

#### Scenario: Só provas na janela do longão
- **WHEN** os únicos treinos das 6 semanas são do tipo `PROVA`
- **THEN** o longão de partida é nulo

#### Scenario: Último PMC defasado
- **WHEN** o último `MetricasDiarias` tem 10 dias
- **THEN** o CTL usado é o projetado com `e^(−10/42)`

---

### Requirement: Curva de carga, descargas, longão e taper

Sendo `S` o TSS de partida, o pico SHALL ser `P = S × 1,30`. Nas `n` semanas de Base+Construção+Pico, a
semana `i` SHALL ter `TSS = S + min((P − S) × i / n, 56 × i)`. O volume de cada semana SHALL ser
`volume de partida × TSS da semana / S`, com 1 casa; o TSS SHALL ser inteiro.

Descarga 3:1: a 4ª, 8ª, … semana contada dentro de BASE+BUILD SHALL ter TSS e volume × 0,80 sobre o valor da
rampa, e a seguinte SHALL voltar ao valor da rampa. Descarga SHALL NOT cair em PEAK, TAPER ou RACE_WEEK; se a
semana devida tem marco, a descarga SHALL passar para a semana seguinte de BASE/BUILD, ou ser pulada.

Cada semana TAPER e RACE_WEEK SHALL ter `TSS = pico × (1 − TaperStrategy.resolverReducaoPercentual(dias))`,
com `dias` = data da prova − segunda-feira da semana e pico = TSS da última semana de subida antes da
descarga.

O longão SHALL ser `min(max(28% × volume, L0 × volume / partida), 50% × volume, teto da distância)`, com 1
casa, onde `L0` é o longão de partida (sem `L0`, vale 28%). O teto por distância SHALL ser 12 km (até 5,5
km), 16 (até 10,5), 21 (até 21,5) e 32 acima. Na descarga, o longão SHALL ser × 0,75. A RACE_WEEK SHALL ter
`longRunKm` nulo.

#### Scenario: Rampa da maratona
- **WHEN** o CTL de partida é 40 e a prova é KM_42 a 20 semanas
- **THEN** o `targetTss` da semana 1 é 285 e o da última semana de Pico é 364

#### Scenario: Descargas
- **WHEN** a proposta é de maratona a 16 semanas com CTL 40
- **THEN** as semanas 4 e 8 de BASE+BUILD têm `deload = true` com TSS e volume 20% abaixo da rampa, e a
  semana seguinte a cada uma volta ao valor da rampa

#### Scenario: Longão escalado abaixo do mínimo
- **WHEN** a partida é 20 km, `L0` é 4 km e a semana tem 26 km
- **THEN** o longão escalado (5,2 km) fica abaixo de 28% e o longão é 7,3 km

#### Scenario: Semana da prova
- **WHEN** a proposta é gerada
- **THEN** a RACE_WEEK tem `longRunKm` nulo e TSS reduzido pela `TaperStrategy` uma única vez

---

### Requirement: Provas preparatórias como marcos

Uma prova do atleta, na mesma assessoria, com `provaAlvo = false`, não `CANCELADA`, dentro do horizonte e ao
menos 7 dias antes da prova-alvo SHALL virar marco (`milestoneRaceId`) da semana que contém a data. Duas
provas na mesma semana SHALL deixar só a de maior distância (empate: a mais cedo). O marco SHALL NOT alterar
TSS nem volume.

A resposta SHALL trazer `milestones[]` (`weekIndex`, `provaId`, `name`, `date`, `distance`), ordenado por
`weekIndex`, sem a prova depois cancelada, excluída ou de outra assessoria.

#### Scenario: Preparatória na janela
- **WHEN** há uma prova não alvo, não cancelada, 7+ dias antes da alvo
- **THEN** ela aparece em `milestones[]` e em `milestoneRaceId` da semana que contém a data

#### Scenario: Duas preparatórias na mesma semana
- **WHEN** duas provas preparatórias caem na mesma semana
- **THEN** só a mais longa vira marco

---

### Requirement: Gate de calibração

Com `planner-engine.shadow = true`, gerar e aprovar uma temporada SHALL responder 422 com o motivo, sem gravar
nem ativar nada, enquanto o atleta estiver em calibração (`AthleteBaselineState.calibracaoIniciadaEm`
preenchida). Na geração, o gate SHALL vir antes do retorno idempotente da proposta existente.

Com o shadow desligado, o gate SHALL NOT se aplicar, porque sem ele nenhum atleta gradua.

#### Scenario: Atleta em calibração gera
- **WHEN** o atleta está em calibração e o shadow está ligado
- **THEN** a geração responde 422 e nenhuma linha é gravada em `tb_plano_treino` nem em `tb_season_week`

#### Scenario: Proposta anterior à calibração
- **WHEN** existe `PROPOSED` e o atleta entrou em calibração depois
- **THEN** aprovar responde 422 e a proposta continua `PROPOSED`

#### Scenario: Shadow desligado
- **WHEN** o atleta está em calibração e `planner-engine.shadow = false`
- **THEN** a geração segue o fluxo normal

---

### Requirement: Aprovação e unicidade da temporada ativa

`POST .../season-plans/{seasonPlanId}/approve` SHALL levar uma `PROPOSED` a `ACTIVE`, gravando `approvedBy`
(o `Usuario.id` do treinador, não o `sub` do Keycloak) e `approvedAt`. A aprovação SHALL travar a prova-alvo
antes de reler a temporada.

O sistema SHALL permitir no máximo uma `ACTIVE` e uma `PROPOSED` por atleta, garantidas também por índices
únicos parciais no banco.

A aprovação SHALL responder:

- 200 sem alterar nada quando a temporada já é `ACTIVE`;
- 409 quando a temporada está `ARCHIVED` ou `COMPLETED`, quando a v1 encontra outra `ACTIVE`, ou quando o
  ajuste perdeu a base;
- 422 quando a prova deixou de ser alvo ou foi cancelada, quando o atleta está em calibração (gate acima), ou
  quando falta o motivo de um ajuste.

Validações brandas SHALL NOT bloquear a aprovação.

#### Scenario: Aprovação da proposta
- **WHEN** o treinador aprova uma `PROPOSED`
- **THEN** a resposta é 200 com `seasonStatus = ACTIVE` e `approvedAt`, e `approved_by` é o `Usuario.id` dele

#### Scenario: Aprovar de novo
- **WHEN** o treinador aprova uma temporada já `ACTIVE`
- **THEN** a resposta é 200 e `approvedBy`/`approvedAt` não mudam

#### Scenario: Temporada arquivada
- **WHEN** o treinador aprova uma temporada `ARCHIVED`
- **THEN** a resposta é 409

#### Scenario: Aprovar e cancelar a prova ao mesmo tempo
- **WHEN** a aprovação e o cancelamento da prova-alvo concorrem
- **THEN** a temporada termina `ARCHIVED` ou a prova termina não cancelada; nunca `ACTIVE` com prova
  `CANCELADA`

---

### Requirement: Visão do atleta só da temporada ativa

`GET /api/v1/atletas/me/season-plan` SHALL ser restrito ao papel `ATLETA` e resolver o atleta pelo JWT. SHALL
responder 200 com `raceName`, `raceDate`, `distance`, `daysToRace`, `currentPhase` (nulo fora do horizonte)
e `upcomingMilestones[]` (só data ≥ hoje) quando há temporada `ACTIVE` e a prova ainda não passou; e 204 em
todos os outros casos (só `PROPOSED`, `ARCHIVED`, nenhuma, prova passada, flag desligada).

A resposta SHALL NOT levar validações, CTL, TSS, `valueSource`, ids de usuário nem dados do treinador.

#### Scenario: Só proposta
- **WHEN** o atleta tem só temporada `PROPOSED` e chama o endpoint
- **THEN** a resposta é 204

#### Scenario: Temporada de outro atleta
- **WHEN** o atleta A chama o endpoint e o atleta B tem temporada `ACTIVE`
- **THEN** A recebe a própria temporada ou 204, nunca a de B

---

### Requirement: Ajuste da temporada ativa como nova versão

`POST .../season-plans/{seasonPlanId}/draft` sobre a `ACTIVE` SHALL criar um rascunho: um `PlanoTreino`
`PROPOSED` com `version = ativa.version + 1`, `baseSeasonPlanId` = id da ativa e cópia de todas as semanas
(com `valueSource`, `initialLongRunKm` e a evidência da partida). Com rascunho já aberto da mesma base, SHALL
devolver 200 com ele; com outra `PROPOSED` aberta, 409.

`GET .../current` SHALL devolver a `ACTIVE` (ou, sem ela, a `PROPOSED`), com `openDraftId` quando há
rascunho. `GET .../{seasonPlanId}` SHALL devolver qualquer versão, com `locked` e `lockReason` por semana.

Aprovar um rascunho SHALL, na mesma transação e sob o lock da prova: exigir que a base ainda seja a `ACTIVE`
(senão 409); exigir `reason` não vazio de até 255 caracteres (senão 422, sem nenhuma versão criada);
recopiar da ativa as semanas travadas na data da aprovação; recalcular `peakVolumeKm` e `maxLongRunKm`;
arquivar a ativa e ativar o rascunho com `versionReason`.

`DELETE .../season-plans/{seasonPlanId}` sobre um rascunho SHALL levá-lo a `ARCHIVED` com `versionReason =
"rascunho descartado"`, sem apagar linhas, e responder 204; fora de rascunho, 409.

Planos semanais já gerados com a versão anterior SHALL continuar apontando para ela.

#### Scenario: Segunda versão
- **WHEN** a temporada ativa v1 está na semana 7 de 18 e o treinador aprova o rascunho v2 com motivo
- **THEN** as semanas 1 a 7 e a da prova ficam idênticas às da v1, a v1 fica `ARCHIVED` e a v2 `ACTIVE` com
  `versionReason`

#### Scenario: Aprovação sem motivo
- **WHEN** o treinador aprova um rascunho v2 sem motivo ou com motivo em branco
- **THEN** a resposta é 422 e nenhuma versão muda

#### Scenario: Ativa mudou depois do rascunho
- **WHEN** outra versão foi aprovada depois de o rascunho nascer e o treinador aprova o rascunho antigo
- **THEN** a resposta é 409

#### Scenario: Ajuste concorrente
- **WHEN** duas chamadas de ajuste da mesma ativa chegam juntas
- **THEN** a primeira recebe 201 e a segunda 200 com o mesmo rascunho

#### Scenario: Planos semanais da versão anterior
- **WHEN** a v2 é aprovada
- **THEN** os planos semanais gerados com a v1 mantêm `plano_treino_id` e `season_week_id`

---

### Requirement: Edição de semana pelo treinador

`PATCH .../season-plans/{seasonPlanId}/weeks/{weekIndex}` SHALL editar uma semana de temporada `PROPOSED`
(proposta v1 ou rascunho), com campos opcionais `phase` (BASE, BUILD, PEAK ou TAPER), `targetTss`,
`targetVolumeKm`, `longRunKm`, `deload` e `keySessions` (até 500 caracteres; vazia limpa). Campo ausente
SHALL NOT mudar. A semana editada SHALL passar a `valueSource = COACH`, e `peakVolumeKm`/`maxLongRunKm` SHALL
ser recalculados. A resposta SHALL ser a temporada inteira, com as validações recalculadas.

Semanas travadas SHALL responder 422 com o motivo, contando "hoje" em `America/Sao_Paulo`:

- no rascunho de ajuste: concluída (`weekStart + 7 ≤ hoje`), em andamento e a que contém a data da prova;
- na proposta v1: só a concluída.

Marcos SHALL NOT travar semana. Fase `RACE_WEEK`, valor negativo, volume acima de 500 km, longão acima de
200 km, TSS acima de 3000 ou sessões-chave acima de 500 caracteres SHALL responder 422. Temporada que não é
`PROPOSED` SHALL responder 409; `weekIndex` inexistente, 404.

#### Scenario: Edição de semana futura
- **WHEN** o treinador muda o volume e as sessões-chave de uma semana futura do rascunho
- **THEN** a semana fica com `valueSource = COACH`, as demais não mudam e `peakVolumeKm` reflete o novo máximo

#### Scenario: Semana travada no ajuste
- **WHEN** o treinador edita a semana em andamento de um rascunho de ajuste
- **THEN** a resposta é 422 e nada muda

#### Scenario: Semana corrente na proposta v1
- **WHEN** o treinador edita a semana corrente de uma proposta v1
- **THEN** a edição é aceita

#### Scenario: Edição sobre ativa
- **WHEN** o treinador edita uma semana de temporada `ACTIVE`
- **THEN** a resposta é 409

---

### Requirement: Recálculo por fases e partida

`POST .../season-plans/{seasonPlanId}/recalculate` com `{phaseWeeks: {BASE, BUILD, PEAK, TAPER},
startVolumeKm, startLongRunKm?}` SHALL regenerar pelo motor, a partir da segunda-feira da semana 1, as
semanas livres da proposta v1 ou do rascunho de ajuste, com o `initialCtl` da temporada e os marcos já
gravados. Semanas travadas (mesma regra da edição) e semanas `COACH` SHALL NOT mudar; as livres SHALL receber
fase, volume, TSS, longão, descarga e marco do motor, com `valueSource = ENGINE` e `keySessions` preservado.
`startLongRunKm` ausente SHALL usar o `initialLongRunKm` gravado.

O recálculo SHALL gravar `initialVolumeKm`, `initialLongRunKm` e `initialVolumeSource = COACH`, sem mudar
`proposedVolumeKm` nem o histórico, e manter o status e a versão.

SHALL responder 422, sem mudar nada, quando: a soma de `phaseWeeks` + 1 difere do total de semanas; uma fase
é negativa ou acima de 104; não há semana de Base, Construção ou Pico; `startVolumeKm` é ausente, ≤ 0, acima
de 500 ou com mais de uma casa; `startLongRunKm` é ≤ 0, acima de 42,2 ou com mais de uma casa; o
`initialCtl` é nulo ou ≤ 0; o motor daria a uma semana travada fase diferente da gravada; ou a prova mudou de
data e o número de semanas não bate. SHALL responder 409 sobre temporada `ACTIVE`, `ARCHIVED` ou `COMPLETED`.

#### Scenario: Recálculo preserva passado e edição manual
- **WHEN** o rascunho de 12 semanas tem a semana 1 concluída, a 2 em andamento e a 6 `COACH`, e o treinador
  recalcula com Base 3, Construção 4, Pico 2, Polimento 2 e partida 40 km
- **THEN** as semanas 1, 2, 6 e 12 ficam iguais e as semanas 3–5 e 7–11 vêm do motor com `valueSource =
  ENGINE`

#### Scenario: Soma de fases divergente
- **WHEN** as fases somam 10 num ciclo de 12
- **THEN** a resposta é 422 com a soma e o total, e nada muda

#### Scenario: Fase do passado
- **WHEN** o recálculo daria Construção à semana 1, concluída como Base
- **THEN** a resposta é 422 e nada muda

#### Scenario: Recálculo da proposta v1
- **WHEN** o treinador recalcula uma v1 gerada hoje com `startVolumeKm = 30` e `startLongRunKm = 10`
- **THEN** todas as semanas não concluídas e não `COACH` são refeitas, inclusive a semana 1, a origem vira
  `COACH`, `proposedVolumeKm` não muda e a temporada continua `PROPOSED` v1

#### Scenario: Recálculo sobre ativa
- **WHEN** o treinador recalcula uma temporada `ACTIVE`
- **THEN** a resposta é 409

---

### Requirement: Recálculo das semanas seguintes a partir da semana editada

Com `followingPeakVolumeKm` no `PATCH` de semana, o sistema SHALL gravar a semana editada (a âncora) e, na
mesma transação, regenerar as semanas livres depois dela: a rampa SHALL partir do volume e do TSS da âncora e
chegar a `followingPeakVolumeKm` (arredondado a 1 casa) na última semana de Base, Construção ou Pico. O TSS
SHALL subir na razão TSS/km da âncora, limitado a 56 TSS por semana depois da âncora; o longão SHALL seguir a
regra do motor com a âncora no papel da partida. Polimento e semana da prova livres SHALL ser reduzidos pela
`TaperStrategy` a partir da última semana de subida (o TSS antes da descarga, se livre; o gravado, se
preservada).

Fase, descarga, data e marco das semanas seguintes SHALL NOT mudar. Semanas travadas e semanas `COACH` SHALL
NOT mudar, mas contam na posição da rampa. As regeneradas SHALL ficar com `valueSource = ENGINE`.

SHALL responder 422, sem mudar nenhuma semana nem a âncora, quando: a âncora não é Base, Construção ou Pico;
a âncora é descarga; a âncora fica com volume ou TSS zero; o pico é menor que o volume da âncora ou maior que
500; alguma semana calculada passa de 500 km, TSS 3000 ou longão 200 km; ou a prova mudou de data e o número
de semanas não bate.

Sem `followingPeakVolumeKm`, a edição SHALL mudar só a semana editada.

#### Scenario: Subida a partir da semana 2
- **WHEN** a semana 2 de 15 (Base, descargas nas semanas 4 e 8, subida até a 13) é editada para 20,0 km e TSS
  188 com `followingPeakVolumeKm = 30`
- **THEN** a semana 3 tem TSS 197 e 21,0 km, a semana 4 (descarga) TSS 164 e 17,4 km, e a semana 13 TSS 282
  e 30,0 km
- **THEN** a semana 1 e a âncora não mudam, e a semana 14 tem o TSS 282 reduzido pela fração de Polimento

#### Scenario: Longão segue a proporção da âncora
- **WHEN** a âncora tem longão de 8,0 km em 20 km e o pico pedido é 30 km
- **THEN** a semana 13 tem longão de 12,0 km

#### Scenario: Semana editada preservada
- **WHEN** a semana 13 tem origem `COACH` em 20,0 km e TSS 188
- **THEN** ela não muda e o Polimento parte de 188

#### Scenario: Pico acima do teto de rampa
- **WHEN** o pico pedido exige mais que 56 TSS por semana
- **THEN** a curva segue o teto e a última semana de subida fica abaixo do pedido

#### Scenario: Âncora inválida
- **WHEN** a âncora é de Polimento, é descarga ou tem TSS zero
- **THEN** a resposta é 422 e nenhuma semana muda, nem a âncora

#### Scenario: Pico menor que a âncora
- **WHEN** `followingPeakVolumeKm` é menor que o volume da âncora
- **THEN** a resposta é 422 e nenhuma semana muda

---

### Requirement: Validações brandas da temporada

O `SeasonPlanValidator` SHALL avaliar as semanas gravadas a cada leitura (sem persistir) e devolver
`validations[]` (`rule`, `severity = WARN`, `weekIndex`, `measured`, `limit`, `message`), lista vazia sem
alerta:

- `RAMP`: volume da semana > 1,10 × o da anterior; não avalia a semana que volta de descarga nem a anterior
  com volume zero;
- `LONG_RUN_SHARE`: `longRunKm` > 0,30 × volume da semana;
- `DELOAD_CADENCE`: mais de 4 semanas seguidas de BASE/BUILD sem descarga, alerta na 5ª;
- `TAPER_DEPTH`: em TAPER/RACE_WEEK, a redução sobre o pico difere em mais de 10 p.p. da que a
  `TaperStrategy` dá para a segunda-feira da semana, ou uma semana TAPER começa antes da janela da distância.

Igualdade no limite SHALL NOT disparar. As validações SHALL NOT bloquear geração, edição nem aprovação.
Distribuição de intensidade por fase fica fora: `SeasonWeek` não tem campo que a represente.

#### Scenario: Longão concentrado
- **WHEN** uma semana tem 72 km de volume e 34 km de longão
- **THEN** há alerta `LONG_RUN_SHARE` para ela e a aprovação continua permitida

#### Scenario: Rampa no limite
- **WHEN** uma semana tem exatamente 1,10 × o volume da anterior
- **THEN** não há alerta `RAMP`

#### Scenario: Temporada sem alerta
- **WHEN** as semanas atendem a todas as regras
- **THEN** `validations[]` vem vazia

---

### Requirement: Diff do ajuste contra a versão ativa

`GET .../season-plans/{seasonPlanId}/diff` SHALL comparar o rascunho com a `ACTIVE` de que ele foi copiado,
alinhando por `weekIndex`, e listar, por semana e por campo que mudou (`phase`, `targetVolumeKm`,
`targetTss`, `longRunKm`, `deload`, `keySessions`), `weekIndex`, `field`, `before`, `after` e `source` (o
`valueSource` da semana do rascunho). Sem mudança, SHALL devolver lista vazia. Fora de rascunho, SHALL
responder 409. Não há diff entre versões arquivadas.

#### Scenario: Longão editado
- **WHEN** a semana 5 tem `longRunKm` 18 na ativa e 20 no rascunho, editada pelo treinador
- **THEN** o diff inclui `{weekIndex: 5, field: longRunKm, before: 18, after: 20, source: COACH}`

#### Scenario: Rascunho igual à ativa
- **WHEN** nada mudou no rascunho
- **THEN** o diff vem vazio

#### Scenario: Diff da ativa
- **WHEN** o treinador pede o diff de uma temporada `ACTIVE`
- **THEN** a resposta é 409

---

### Requirement: Exclusão e cancelamento da prova-alvo preservam a temporada

Excluir uma `Prova` referenciada por qualquer `PlanoTreino` (por `prova_id` ou `prova_alvo_id`) SHALL ser
recusado com 422, orientando a cancelar a prova. No banco, `tb_plano_treino.prova_id` SHALL usar `ON DELETE
RESTRICT` e `tb_plano_semanal.plano_treino_id` `ON DELETE SET NULL`.

As temporadas `ACTIVE` e `PROPOSED` da prova SHALL ir a `ARCHIVED`, sem apagar semanas nem planos semanais,
com `versionReason`:

- "prova cancelada" — ao cancelar a prova (DELETE do treinador/atleta ou edição para `CANCELADA`);
- "prova deixou de ser alvo" — ao desmarcar a prova-alvo sem substituta;
- "prova-alvo substituída" — ao marcar outra prova como alvo.

Repetir o cancelamento SHALL NOT alterar nada. Geração e aprovação SHALL travar a linha da prova antes de
qualquer leitura, como os caminhos que cancelam, desmarcam ou trocam a alvo, para que nenhuma temporada fique
aberta sobre prova que deixou de ser alvo.

#### Scenario: Exclusão de prova com temporada
- **WHEN** o ADMIN exclui uma prova-alvo com temporada e planos semanais aprovados
- **THEN** a resposta é 422 e nenhuma linha de `tb_plano_treino`, `tb_season_week` ou `tb_plano_semanal` é
  apagada

#### Scenario: Cancelamento da prova-alvo
- **WHEN** o treinador cancela a prova-alvo de um atleta com temporada `ACTIVE` e outra `PROPOSED`
- **THEN** as duas ficam `ARCHIVED` com "prova cancelada", semanas e planos semanais permanecem, e o atleta
  passa a receber 204

#### Scenario: Gerar e desmarcar a alvo ao mesmo tempo
- **WHEN** a geração e a desmarcação da prova-alvo concorrem
- **THEN** não sobra temporada aberta para a prova que deixou de ser alvo
