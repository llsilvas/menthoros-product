# Proposal: fix-push-resend-disconnected

**Tamanho:** S · **Trilha:** Full (backend; listener de push e scheduler de retry)
**Iniciativa:** INI-17
**Gaps:** GAP-147 (P1 · CONFIRMED · BROKEN · HIGH · SINGLE_ROUTE_JUSTIFIED)
**Evidências:** EV-20261205-273, EV-20261205-287, EV-20261205-340
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente (pre-mortem pela trilha Full).
- Backend conferido em `develop` `18a7ea65`.
- Gap **não** fecha no merge.

## Problema

Quando o atleta aprova o plano sem canal conectado, o envio é descartado e nunca reenviado.

- `IntervalsIcuPushListener.onPlanoAprovado` (`:70-82`): sem conexão ativa
  (`connectionService.conexaoDeCanal` vazio), registra log "Push intervals.icu ignorado: sem conexão
  ativa" e retorna, sem gravar estado de falha no treino.
- O scheduler de retry cobre apenas `AGUARDANDO_RETRY`, `ERRO_TEMPORARIO` e `ERRO_LIMITE_RATE`
  (`IntervalsIcuRetrySchedulerImpl.java:26`); o que nunca foi enviado não entra no retry.
- O reenvio manual exige `APROVADO`, então o predicado existe no envio e não no descarte.

Consequência (E5): o plano aparece aprovado no app e não chega ao relógio, sem aviso e sem recuperação
posterior nem quando o atleta conecta o dispositivo.

## Escopo

- Gravar estado persistido no treino quando o push é descartado por ausência de canal.
- Varrer esse estado no scheduler e reenviar quando o canal for conectado.

## Fora de escopo

- Não altera o fluxo de push bem-sucedido nem o retry existente dos três estados atuais.
- Não cria canal novo nem muda Garmin/Intervals.
- Não mexe no app do treinador.
- Sem backfill dos treinos nunca enviados.

## Critérios de aceite

- **A1.** Aprovação sem canal conectado grava estado persistido de não sincronizado, em vez de só log.
- **A2.** Ao conectar o canal, os treinos nesse estado são reenviados.
- **A3.** Os três estados de retry atuais seguem funcionando como hoje.
- **A4.** O reenvio é idempotente: não duplica treino no provedor.
- **A5.** Estado distinguível de erro temporário na leitura do treino.

## Cenários negativos

- **N1.** Sem canal e sem conectar depois: o treino não é marcado como sincronizado.
- **N2.** Canal conectado, mas push falha: o estado vai para retry existente, não para o novo estado.
- **N3.** Vários treinos pendentes ao conectar: cada um é reenviado uma única vez.
- **N4.** Plano não aprovado: não é enviado nem marcado (predicado de aprovação preservado).
- **N5.** Desconexão no meio do lote: nenhum treino fica marcado como enviado sem sucesso.

## Riscos

- **R1.** A varredura no scheduler pode reenviar em duplicidade. Mitigação: A4 e N3, com chave
  idempotente do provedor já existente no processor.

## Rollback

Reverter o PR. Backend; migration aditiva se algum estado novo for necessário.
