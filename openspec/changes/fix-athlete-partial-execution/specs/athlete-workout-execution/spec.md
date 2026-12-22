# Spec delta: athlete-workout-execution

> Capability: o atleta conclui ou conclui parcialmente o treino planejado dentro do app, e o estado
> gravado representa o que ele fez. O vínculo segue a regra de visibilidade vigente
> (`athlete-plan-visibility`).
>
> **Gap:** GAP-148. **Change:** `fix-athlete-partial-execution`. Critérios A7 a A9 vêm do handoff
> HND-parcial-execucao-20261220 (lá A1 a A3). O A10 (lá A4) é leitura pós-deploy e vive na
> `## Validação pós-deploy` do `tasks.md`, não aqui. As perguntas Q1 a Q8 foram decididas pelo
> fundador em 2026-12-21 (HND-decisoes-onda-atleta-20261221) e os cenários abaixo já trazem os valores.
> Os pendentes do DoR foram decididos em 2026-12-22 (pacote (a)-(f) aceito pelo fundador; design D7 a
> D12) e os cenários abaixo já trazem as regras. A task 0.2c foi decidida no mesmo dia (design D13 a
> D15): contagens de feitos decimais (mudança de contrato), `AderenciaJanela` com a fração e dia com
> `PARCIAL` valendo a fração mesmo com avulso (A7c, A7d, A7e).

## Requirement: Concluir o treino fecha o planejado

Com o treino planejado de hoje aprovado, o botão "Concluí o treino" DEVE gravar `REALIZADO` no
treino planejado e criar o vínculo ao `TreinoRealizado` da conclusão, em vez de navegar ao registro
manual.

#### Scenario: A1 — conclusão grava estado e vínculo
- **Given** um treino planejado de hoje em `APROVADO`
- **When** o atleta toca "Concluí o treino"
- **Then** o planejado fica `REALIZADO` e o realizado tem `treino_planejado_id` apontando para ele

#### Scenario: N1 — plano fora da visibilidade não vincula
- **Given** um treino planejado cujo plano está fora de `VISIVEL_AO_ATLETA` na data (nunca aprovado,
  `REJEITADO`, ou `AGUARDANDO_REVISAO` sem reabertura), ou um treino com `revisaoPendente = true` em
  plano visível
- **When** o atleta registra a execução
- **Then** nenhum vínculo é criado e o plano não muda de estado

## Requirement: Execução parcial é representável

O sistema DEVE gravar `PARCIAL` + fração quando o atleta declara na tela que concluiu parte do
treino. O sistema NÃO DEVE inferir o parcial. Fração = etapas concluídas ÷ etapas planejadas; sem
etapas no planejado, duração feita ÷ duração prescrita; ausente quando o prescrito é zero. Nenhum
valor novo em `TreinoExecucaoStatus`. A fração vive em `tb_treino_planejado.fracao_execucao`
(nula). Declarar parcial NÃO DEVE criar `TreinoRealizado`, vinculado ou não.

#### Scenario: A3 — parcial gravado
- **Given** um treino planejado aprovado
- **When** o atleta declara na tela conclusão parcial (2 de 4 etapas)
- **Then** o estado é `PARCIAL`, a fração gravada é 0,5 e a tela mostra o estado parcial
- **And** nenhum `TreinoRealizado` é criado para o atleta na data

#### Scenario: A3b — parcial sem etapas usa a duração
- **Given** um treino planejado aprovado sem etapas, com 60 min prescritos
- **When** o atleta declara parcial com 30 min feitos
- **Then** o estado é `PARCIAL` e a fração é 0,5

#### Scenario: N10 — prescrito zero
- **Given** um treino planejado aprovado sem etapas e com duração `Duration.ZERO` (não prescrita)
- **When** o atleta declara parcial
- **Then** o estado é `PARCIAL` e a fração fica ausente (nula, não zero)
- **And** a aderência diária e o `AdherenceCalculator` contam esse treino como 0,5 cumprido

#### Scenario: A7 — aderência e fila não se contradizem no parcial
- **Given** um treino planejado aprovado registrado como `PARCIAL`
- **When** a aderência diária e a fila de atenção do treinador são lidas para o atleta
- **Then** as duas dão a mesma leitura do treino: com fração 0,5 e um único planejado no dia, a
  aderência do dia é 50%, o `AdherenceCalculator` (quatro semanas, semanal, progressão) conta 0,5
  cumprido nesse treino, e a fila lista o treino como parcial, separado de `PERDIDO` na mesma razão e
  fora do "não cumprido"

> Exceção declarada ao "não altera fórmula de aderência": `MetricasAdesaoService` (aderência diária) e
> `AdherenceCalculator` leem a fração.

#### Scenario: A7b — `PARCIAL` sozinho não dispara o sinal de aderência
- **Given** um atleta com treinos `PARCIAL` nos últimos 14 dias e nenhum `PERDIDO`
- **When** a fila de atenção do treinador avalia o atleta
- **Then** nenhum sinal `ADERENCIA` é gerado
- **And** com 1 `PERDIDO` e 2 `PARCIAL` na janela, o sinal sai com severidade `MEDIA` (só `PERDIDO`
  conta) e a razão lista os dois separados

#### Scenario: A7c — percentual com fração continua inteiro
- **Given** uma semana com 4 treinos planejados: 1 cumprido, 1 `PARCIAL` com fração 0,5 e 2 `PERDIDO`
- **When** a aderência de quatro semanas e a semanal são lidas
- **Then** o percentual é `Math.round(1,5 × 100 ÷ 4)` = 38 (37,5 arredonda para cima), e o campo
  `percentual` do JSON continua número inteiro

#### Scenario: A7d — contagem de feitos com decimal (mudança de contrato)
- **Given** a mesma semana do A7c (1 cumprido, 1 `PARCIAL` 0,5, 2 `PERDIDO`)
- **When** `GET` da aderência semanal e o perfil do atleta (aderência de quatro semanas) são lidos
- **Then** o JSON traz `"totalRealizado": 1.5` e `"realizado": 1.5`, com `"totalPlanejado": 4`,
  `"planejado": 4` e `"percentual": 38`
- **And** numa semana sem parcial, com 2 cumpridos, a contagem sai `2.0`
- **And** o app do atleta mostra "1,5 de 4" e, sem parcial, "2 de 4" (inteiro sem casa decimal)

> Mudança de contrato declarada no proposal ("Impacto de contrato"): `Aderencia4SemanasDto.realizado`,
> `AderenciasSemanalDto.totalRealizado` e `DiaAdesaoDto.treinosRealizados` passam de inteiro a decimal
> (`BigDecimal` escala 1). `AderenciaJanela` é interno: a fração entra na razão `aderencia` sem
> arredondamento (design D14).

#### Scenario: A7e — dia com parcial e avulso vale a fração
- **Given** um único treino planejado no dia em `PARCIAL` com fração 0,5
- **And** um registro manual avulso no mesmo dia (pelo N9, não casa com o planejado)
- **When** a aderência diária do atleta é lida
- **Then** o dia vale 0,5: `treinosRealizados` = 0.5 e `percentual` = 50
- **And** a fila lista o mesmo treino como parcial, fora do "não cumprido": divergência aderência ×
  fila = 0

## Requirement: Importação declara o que faz com o parcial

A importação do relógio NÃO DEVE gravar `PARCIAL`: continua `REALIZADO` e só vincula ao planejado
visível da data.

#### Scenario: A8 — atividade importada em dia de treino planejado
- **Given** um treino planejado aprovado e uma atividade importada do relógio na mesma data
- **When** a importação processa a atividade
- **Then** o realizado importado fica `REALIZADO` e nunca `PARCIAL`

#### Scenario: A8b — só vínculo
- **Given** um treino planejado aprovado e uma atividade importada na mesma data, casando com ele
- **When** a importação processa a atividade
- **Then** o realizado importado fica `REALIZADO` com `treino_planejado_id` apontando para o planejado,
  e reprocessar a mesma atividade não cria segundo realizado nem segundo vínculo

## Requirement: Conclusão direta preserva o relato do atleta

A conclusão em um toque DEVE manter, na mesma tela, um passo opcional para o atleta informar RPE e
dor, fadiga, sono e recuperação, que NÃO DEVE bloquear a conclusão. O "Como foi?" existente DEVE
aceitar os cinco sinais (RPE, dor, fadiga, sono, recuperação), então um realizado criado por conclusão
direta NÃO DEVE ficar sem chance de receber RPE.

#### Scenario: A9 — conclusão direta com relato
- **Given** um treino planejado aprovado de hoje
- **When** o atleta toca "Concluí o treino"
- **Then** a mesma tela oferece o passo de relato, pulável; com o RPE informado, o readiness do dia
  seguinte lê esse RPE; pulando, a conclusão fica gravada e o realizado continua aceitando os cinco
  sinais pelo "Como foi?"

#### Scenario: A9b — conclusão sem RPE
- **Given** um realizado criado por conclusão direta, sem RPE
- **When** o readiness do dia seguinte é calculado
- **Then** o fator RPE aparece como ausente, não como zero

## Requirement: Registro manual avulso preservado

O registro manual DEVE continuar funcionando para treino sem planejado correspondente.

#### Scenario: A4 — treino avulso
- **Given** nenhum treino planejado na data
- **When** o atleta registra o treino manualmente
- **Then** o realizado é criado como hoje, sem vínculo

#### Scenario: N2 — clique duplo
- **Given** a tela de conclusão
- **When** o atleta toca o botão duas vezes
- **Then** existe um único `TreinoRealizado` e um único vínculo

#### Scenario: N4 — atividade importada no mesmo dia
- **Given** uma atividade importada do relógio no mesmo dia do planejado
- **When** o atleta registra a conclusão
- **Then** não há duplicação de realizado nem de vínculo

#### Scenario: A5b — plano reaberto aceita a conclusão
- **Given** um treino planejado de plano em `AGUARDANDO_REVISAO` com `motivoReabertura`, visível ao
  atleta
- **When** o atleta toca "Concluí o treino"
- **Then** a conclusão grava estado e vínculo como num plano aprovado, desde que o treino não esteja
  com revisão pendente

#### Scenario: N8 — pulo não apaga o parcial
- **Given** um treino planejado de hoje em `PARCIAL`
- **When** o atleta tenta marcar "Não vou conseguir hoje"
- **Then** o pulo é recusado e o estado continua `PARCIAL`

#### Scenario: N9 — re-match manual não trata `PARCIAL` como perdido
- **Given** um treino planejado de hoje em `PARCIAL`
- **When** o atleta registra manualmente um treino na mesma data e tipo
- **Then** o re-match (`findFirstForManualMatch`) não casa com o planejado: `PARCIAL` não está entre os
  status elegíveis
- **And** o planejado continua `PARCIAL` com a mesma fração, e o realizado manual é gravado sem
  `treino_planejado_id`

#### Scenario: N3 — treino já pulado
- **Given** um treino planejado de hoje marcado como pulado (`PERDIDO` com motivo)
- **When** o atleta abre a tela do treino
- **Then** "Concluí o treino" não é oferecido

#### Scenario: N5 — falha no meio da escrita
- **Given** uma conclusão em andamento
- **When** a escrita do realizado ou do vínculo falha
- **Then** nem o estado do planejado nem o realizado ficam persistidos

#### Scenario: N7 — treino de prova
- **Given** um treino planejado de prova aprovado
- **When** o atleta conclui
- **Then** os campos de prova seguem o comportamento atual
