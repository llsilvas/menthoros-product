# Spec delta: athlete-workout-execution

> Capability: o atleta conclui ou conclui parcialmente o treino planejado dentro do app, e o estado
> gravado representa o que ele fez. O vínculo segue a regra de visibilidade vigente
> (`athlete-plan-visibility`).
>
> **Gap:** GAP-148. **Change:** `fix-athlete-partial-execution`.

## Requirement: Concluir o treino fecha o planejado

Com o treino planejado de hoje aprovado, o botão "Concluí o treino" DEVE gravar `REALIZADO` no
treino planejado e criar o vínculo ao `TreinoRealizado` da conclusão, em vez de navegar ao registro
manual.

#### Scenario: A1 — conclusão grava estado e vínculo
- **Given** um treino planejado de hoje em `APROVADO`
- **When** o atleta toca "Concluí o treino"
- **Then** o planejado fica `REALIZADO` e o realizado tem `treino_planejado_id` apontando para ele

#### Scenario: N1 — plano não aprovado não vincula
- **Given** um treino planejado em `AGUARDANDO_REVISAO` ou `REJEITADO` na data
- **When** o atleta registra a execução
- **Then** nenhum vínculo é criado e o plano não muda de estado

## Requirement: Execução parcial é representável

O sistema DEVE gravar `PARCIAL` quando o atleta conclui parte do treino, na representação definida no
DoR.

#### Scenario: A3 — parcial gravado
- **Given** um treino planejado aprovado
- **When** o atleta registra conclusão parcial
- **Then** o estado é `PARCIAL` e a tela mostra o estado parcial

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
