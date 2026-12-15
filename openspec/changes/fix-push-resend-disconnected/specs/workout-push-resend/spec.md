# Spec delta: workout-push-resend

> Capability: o plano aprovado sem canal conectado não se perde — o envio fica pendente e é reenviado
> quando o canal for conectado.
>
> **Gap:** GAP-147. **Change:** `fix-push-resend-disconnected`.

## Requirement: Descarte por ausência de canal é persistido

Quando o push é descartado porque não há canal conectado, o sistema DEVE gravar estado persistido de
não sincronizado no treino, em vez de apenas registrar log.

#### Scenario: A1 — aprovação sem canal
- **Given** um plano aprovado e nenhuma conexão ativa do atleta
- **When** o evento de aprovação é processado
- **Then** o treino fica em estado persistido de não sincronizado

#### Scenario: N4 — plano não aprovado
- **Given** um plano não aprovado
- **When** o evento é processado
- **Then** nenhum treino é enviado nem marcado

## Requirement: Reenvio ao conectar o canal

Conectado o canal, o sistema DEVE reenviar os treinos em estado de não sincronizado, de forma
idempotente.

#### Scenario: A2 — reconexão reenvia
- **Given** treinos em estado de não sincronizado
- **When** o canal do atleta é conectado
- **Then** cada treino é reenviado uma única vez e atualiza de estado

#### Scenario: N2 — falha no reenvio
- **Given** um treino em estado de não sincronizado e canal conectado
- **When** o push falha
- **Then** o treino vai para o retry existente, não permanece no estado novo

#### Scenario: N5 — lote interrompido
- **Given** vários treinos a reenviar
- **When** a conexão cai no meio do lote
- **Then** nenhum treino é marcado como enviado sem sucesso

## Requirement: Retry existente preservado

Os estados `AGUARDANDO_RETRY`, `ERRO_TEMPORARIO` e `ERRO_LIMITE_RATE` DEVEM continuar com o
comportamento atual.

#### Scenario: A3 — retry atual
- **Given** um treino em `ERRO_TEMPORARIO`
- **When** o scheduler roda
- **Then** o retry ocorre como hoje
