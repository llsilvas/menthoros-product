# Spec delta: weekly-close-jump-reason

> Capability: o atleta pode declarar que pulou um treino de dia passado, e o produto distingue pulo
> declarado de não executado.
>
> **Gap:** GAP-149. **Change:** `fix-weekly-close-jump-reason`.

## Requirement: Declaração de pulo para dia passado

O atleta DEVE poder declarar pulo para um treino de dia passado dentro da janela definida no DoR,
gravando o motivo.

#### Scenario: A1 — declaração retroativa
- **Given** um treino planejado `PENDENTE` de dia passado dentro da janela
- **When** o atleta declara que pulou, com motivo
- **Then** `motivo_pulo` é gravado e o treino é distinguível como pulo declarado

#### Scenario: N1 — fora da janela
- **Given** um treino fora da janela de declaração
- **When** o atleta tenta declarar pulo
- **Then** a operação é recusada com erro de negócio, sem gravar

#### Scenario: N2 — treino já realizado
- **Given** um treino `REALIZADO`
- **When** o atleta tenta declarar pulo
- **Then** o estado e o motivo não mudam

## Requirement: Pulo declarado é distinto de não executado

Depois do fechamento semanal, o produto DEVE distinguir treino com pulo declarado de treino não
executado sem declaração, na resposta e na leitura de aderência.

#### Scenario: A2 — distinção após fechamento
- **Given** dois treinos `PENDENTE` de dia passado, um com pulo declarado e outro sem
- **When** o fechamento semanal roda
- **Then** os dois são lidos de forma distinta pelo atleta e pela aderência

#### Scenario: A4 — fechamento preservado
- **Given** treinos pendentes elegíveis sem declaração
- **When** o fechamento semanal roda
- **Then** eles continuam marcados como `PERDIDO` como hoje

#### Scenario: N3 — declaração duplicada
- **Given** um treino que já recebeu declaração
- **When** o atleta declara de novo
- **Then** existe um único motivo e nenhum estado duplicado

#### Scenario: N5 — semana encerrada
- **Given** um plano com semana já encerrada
- **When** o atleta tenta declarar pulo tardio
- **Then** o plano não é reaberto
