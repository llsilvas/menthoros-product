# Spec delta: athlete-workout-execution

> Capability: o atleta conclui ou conclui parcialmente o treino planejado dentro do app, e o estado
> gravado representa o que ele fez. O vínculo segue a regra de visibilidade vigente
> (`athlete-plan-visibility`).
>
> **Gap:** GAP-148. **Change:** `fix-athlete-partial-execution`. Critérios A7 a A9 vêm do handoff
> HND-parcial-execucao-20261220 (lá A1 a A3). O A10 (lá A4) é leitura pós-deploy e vive na
> `## Validação pós-deploy` do `tasks.md`, não aqui. Os trechos marcados "conforme Q<n>" dependem das
> perguntas abertas do `proposal.md` e são reescritos quando o fundador responder.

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

O sistema DEVE gravar `PARCIAL` quando o atleta conclui parte do treino, na representação decidida
na Q1.

#### Scenario: A3 — parcial gravado
- **Given** um treino planejado aprovado
- **When** o atleta registra conclusão parcial
- **Then** o estado é `PARCIAL` e a tela mostra o estado parcial

#### Scenario: A7 — aderência e fila não se contradizem no parcial
- **Given** um treino planejado aprovado registrado como `PARCIAL`
- **When** a aderência diária e a fila de atenção do treinador são lidas para o atleta
- **Then** as duas dão a mesma leitura do treino, e a spec diz qual leitor manda e quanto o parcial
  vale (conforme Q2 e Q1); um parcial de 50% resulta em um valor fixado na aderência do dia e em uma
  classificação fixada na fila

## Requirement: Importação declara o que faz com o parcial

A importação do relógio DEVE ter critério de parcial declarado, ou a spec DEVE declarar que a
importação não grava `PARCIAL` e só vincula (conforme Q3).

#### Scenario: A8 — atividade importada em dia de treino planejado
- **Given** um treino planejado aprovado e uma atividade importada do relógio na mesma data
- **When** a importação processa a atividade
- **Then** o resultado segue a regra declarada: só vínculo, com o estado de hoje (`REALIZADO`), ou
  `PARCIAL` pelo critério declarado; nunca um estado que a spec não declare

#### Scenario: A8b — caminho "só vínculo" (se a Q3 for cortar)
- **Given** um treino planejado aprovado e uma atividade importada na mesma data, casando com ele
- **When** a importação processa a atividade
- **Then** o realizado importado fica `REALIZADO` com `treino_planejado_id` apontando para o planejado,
  e reprocessar a mesma atividade não cria segundo realizado nem segundo vínculo

## Requirement: Conclusão direta preserva o relato do atleta

A conclusão em um toque DEVE manter um passo para o atleta informar RPE e dor, fadiga, sono e
recuperação; um realizado criado por conclusão direta NÃO DEVE ficar sem chance de receber RPE
(se o passo fica na mesma tela ou vem em seguida é a Q4).

#### Scenario: A9 — conclusão direta com relato
- **Given** um treino planejado aprovado de hoje
- **When** o atleta toca "Concluí o treino"
- **Then** o fluxo oferece o passo de relato; com o RPE informado, o readiness do dia seguinte lê esse
  RPE; sem ele, o realizado continua aceitando o relato depois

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
