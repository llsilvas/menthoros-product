# Spec delta: workout-push-resend

> Capability: o plano aprovado sem canal conectado não se perde — o envio fica pendente e é reenviado
> quando o canal (Garmin ou intervals.icu) for conectado.
>
> **Gap:** GAP-147. **Change:** `fix-push-resend-disconnected`. Critérios A6 a A9 vêm do handoff
> HND-push-sem-canal-20261220 (lá A1 a A4). O A10 (lá A5) é leitura pós-deploy e vive na
> `## Validação pós-deploy` do `tasks.md`, não aqui. Q1, Q2, Q3 e Q5 decididas em 2026-12-21
> (fundador, HND-decisoes-onda-atleta-20261221) e levadas ao texto abaixo. DoR de 2026-12-22
> (fundador, pacote do push): predicado de "vigente", forma da seleção (S1/R6), chave do Garmin (S2),
> limites R8/R9/R11 e correção do R12 levados ao texto abaixo.

## Requirement: Descarte por ausência de canal é persistido

Quando o push é descartado porque não há canal conectado, o treino DEVE ficar em estado persistido
`NAO_SINCRONIZADO` (reusado, Q1; sem valor novo no enum), distinguível de
`ERRO_TEMPORARIO`, `AGUARDANDO_RETRY` e `ERRO_LIMITE_RATE`.

Com o reuso, este requisito já vale hoje pelo default do treino
(`TreinoPlanejado.java:162` e `:204`): o cenário A1/A6 é proteção contra regressão, não entrega. A
entrega da change é o requisito "Reenvio ao conectar o canal".

#### Scenario: A1/A6 — aprovação sem canal
- **Given** um plano aprovado e nenhuma conexão ativa do atleta, nem Garmin nem intervals.icu
- **When** o evento de aprovação é processado
- **Then** o treino fica, em banco, em `NAO_SINCRONIZADO`, e não em nenhum dos três estados de retry

#### Scenario: N1 — sem canal e sem conexão posterior
- **Given** um treino descartado por ausência de canal
- **When** nenhuma conexão acontece
- **Then** o treino nunca é marcado como sincronizado

#### Scenario: N4 — plano não aprovado
- **Given** um plano não aprovado
- **When** o evento é processado
- **Then** nenhum treino é enviado nem marcado

## Requirement: Reenvio ao conectar o canal

Conectado o canal, o sistema DEVE reenviar uma única vez os treinos `NAO_SINCRONIZADO` de plano
aprovado vigente ou futuro (Q5), pelo caminho de push existente, nos dois canais. Treino de plano
passado não é reenviado. A seleção é por plano (A11, DoR 2026-12-22): entra o plano do
atleta (tenant + atleta) com `reviewStatus = APROVADO`, `semanaFim >= hoje` e ao menos um treino
`NAO_SINCRONIZADO` exportável (`tipoTreino <> DESCANSO`, critério de
`IntervalsIcuWorkoutConverter.converter`; treino não exportável não seleciona o plano). Cada plano selecionado é reenviado inteiro pelo `reprocessarPlano` existente, sem
alteração: o treino pendente é criado e o já `SINCRONIZADO` sai como update pelo id armazenado, sem
segunda criação e sem ser removido pela reconciliação de órfãos. O disparador é o evento de conexão
do canal (Q2), publicado dentro da transação de ativação de cada canal; a varredura do scheduler sobre
`PENDENTE`/`NAO_SINCRONIZADO` continua proibida. Limites declarados: duplicata por resposta perdida
(id não gravado); queda entre a conexão e o envio (reenvia na próxima conexão ou aprovação);
treino `NAO_SINCRONIZADO` exportável já `PERDIDO`/`REALIZADO` ou em revisão também seleciona o plano
(efeito idempotente); cópias deixadas pelo canal anterior no provedor antigo não são removidas na
troca de canal. "Hoje" é o dia no fuso do atleta (padrão `America/Sao_Paulo`).

#### Scenario: A2/A7 — conexão Garmin reenvia
- **Given** treinos de plano aprovado em estado de não sincronizado e o atleta sem canal
- **When** o atleta conecta o Garmin
- **Then** cada treino é enviado uma única vez pelo canal Garmin e passa a `SINCRONIZADO`

#### Scenario: A2/A7 — conexão intervals.icu reenvia
- **Given** treinos de plano aprovado em estado de não sincronizado e o atleta sem canal
- **When** o atleta conecta o intervals.icu
- **Then** cada treino é enviado uma única vez pelo canal intervals.icu e passa a `SINCRONIZADO`

#### Scenario: A4/N3 — vários treinos, sem duplicata no provedor
- **Given** vários treinos em estado de não sincronizado
- **When** o canal é conectado
- **Then** cada treino gera um único envio, com o `externalId` determinístico de hoje

#### Scenario: A11/N8/R6 — plano com treinos mistos
- **Given** um plano aprovado vigente com um treino `SINCRONIZADO` (id gravado) e outro
  `NAO_SINCRONIZADO` exportável
- **When** o atleta conecta o canal
- **Then** o treino pendente gera uma criação no provedor, o `SINCRONIZADO` gera um update pelo id
  armazenado, e nenhum dos dois é removido pela reconciliação de órfãos

#### Scenario: N9 — treino de plano passado
- **Given** um treino `NAO_SINCRONIZADO` de plano aprovado de semana passada (fora da janela
  vigente/futuro da Q5)
- **When** o atleta conecta o canal
- **Then** o treino não é reenviado

#### Scenario: A12 — idempotência no intervals.icu
- **Given** um treino já enviado ao intervals.icu, com `eventId` gravado
- **When** o mesmo treino é reenviado
- **Then** o envio atualiza pelo `eventId`, com o mesmo `externalId` determinístico, e o provedor não
  ganha segundo evento

#### Scenario: A12 — idempotência no Garmin
- **Given** um treino já enviado ao Garmin, com o workout id gravado
- **When** o mesmo treino é reenviado
- **Then** o envio atualiza pelo workout id armazenado e o dispositivo não ganha segundo workout (S2,
  confirmada no DoR de 2026-12-22)

#### Scenario: R13 — treino sincronizado pelo outro canal
- **Given** um plano aprovado vigente selecionado, com um treino `SINCRONIZADO` cujo id gravado é do
  canal anterior (intervals.icu, e o atleta conecta o Garmin; ou o inverso)
- **When** o canal novo recusa o id armazenado com 404 ou 403, ou (no Garmin) o workout com esse id
  não é do Menthoros
- **Then** o treino é criado no canal novo e passa a `SINCRONIZADO` com o id novo, sem `PUT` sobre
  item alheio e sem ficar em `ERRO_AUTENTICACAO` por causa do id; se a criação também for recusada
  com 403, o treino fica em `ERRO_AUTENTICACAO`, como hoje

#### Scenario: N7 — segunda conexão
- **Given** um plano sem treino `NAO_SINCRONIZADO`, com os treinos já `SINCRONIZADO` depois de uma
  conexão
- **When** o canal é conectado de novo
- **Then** nenhum deles é reenviado

#### Scenario: N7/R10 — plano só com DESCANSO não sincronizado não é selecionado
- **Given** um plano aprovado vigente cujos treinos exportáveis estão `SINCRONIZADO` e cujo único
  treino `NAO_SINCRONIZADO` é DESCANSO
- **When** o canal é conectado
- **Then** o plano não é selecionado e nenhum treino dele é reenviado

#### Scenario: N2 — falha no reenvio
- **Given** um treino em estado de não sincronizado e canal conectado
- **When** o push falha com erro temporário
- **Then** o treino vai para o retry existente, não permanece no estado de não sincronizado

#### Scenario: N5 — lote interrompido
- **Given** vários treinos a reenviar
- **When** a conexão cai (é revogada) no meio do lote
- **Then** nenhum treino é marcado como enviado sem sucesso, e a conexão continua revogada depois do
  lote: o fim do lote só atualiza `ultima_sincronizacao`/`last_sync_error` de conexão ainda ativa,
  também no caminho da aprovação (A13, R12)

## Requirement: Retry existente e invariante do listener preservados

Os estados `AGUARDANDO_RETRY`, `ERRO_TEMPORARIO` e `ERRO_LIMITE_RATE` DEVEM continuar com o
comportamento atual, e treino em `SINCRONIZANDO` NÃO DEVE ser reenviado por nenhum caminho novo.

#### Scenario: A3/A8 — retry atual
- **Given** um treino em `ERRO_TEMPORARIO`
- **When** o scheduler roda
- **Then** o retry ocorre como hoje, e a consulta do scheduler continua sem `PENDENTE`,
  `NAO_SINCRONIZADO` e `SINCRONIZANDO`

#### Scenario: A8/N6 — conexão concorrente com o listener
- **Given** um plano recém-aprovado cujo treino o listener já reclamou (`SINCRONIZANDO`)
- **When** o canal é conectado ao mesmo tempo
- **Then** o treino é empurrado uma única vez e não fica preso em `SINCRONIZANDO`

## Requirement: Quem vê o estado

O treinador DEVE continuar vendo o estado pelo chip de envio existente ("Não conectado" sem canal;
"Envio pendente" com canal e treino não sincronizado), sem mudança de tela. O atleta NÃO DEVE ver o
estado nesta change (Q3).

#### Scenario: A9 — leitura do estado
- **Given** um treino em estado de não sincronizado
- **When** o treinador abre o perfil do atleta
- **Then** o chip mostra "Não conectado" (atleta sem canal) ou "Envio pendente" (com canal), e nenhum
  DTO do atleta expõe `statusSincronizacao`
