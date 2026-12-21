# Design: fix-push-resend-disconnected

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-push-sem-canal-20261220. Mostra as
> opções de cada pergunta aberta e onde cada uma toca o código. **Nenhuma decisão está tomada aqui:**
> Q1, Q3 e Q5 são do fundador; Q2 é do DoR (engenharia), com ciência do fundador (ver `proposal.md`). Linhas conferidas em backend `develop` `4596100` e
> front `develop` `afeb5d7`.

## D1. Estado do descarte (Q1)

| Opção | O que grava | Custo | Efeito |
|---|---|---|---|
| A. Reusar `NAO_SINCRONIZADO` (recomendação do CPO) | nada novo: já é o default (`TreinoPlanejado.java:162`, `:204`) | sem migration; o descarte em `IntervalsIcuPushListener.java:89-91` só precisa não mexer no estado | não separa "nunca tentado" de "tentado sem canal"; o chip já mostra "Envio pendente"/"Não conectado" |
| B. Estado novo (ex.: aguardando canal) | valor novo no enum, gravado no descarte | migration aditiva (coluna é enum string); chip e `syncReason` ganham o valor | separa os dois casos na leitura |

## D2. Disparador do reenvio (Q2)

- **Evento de conexão (recomendação do CPO).** Publicar um evento ao ativar o canal
  (`GarminConnectionServiceImpl.java:61`, via `GarminOAuthServiceImpl.java:167`;
  `IntervalsIcuOAuthServiceImpl.java:174`) e, depois do commit, chamar `reprocessarPlano`
  (`IntervalsIcuPushListener.java:87`) para os planos aprovados do atleta com treino não
  sincronizado. O claim do processor (`IntervalsIcuPushProcessor.java:164-174`) resolve a corrida com
  o listener da aprovação (N6). Não toca a invariante do scheduler.
- **Varredura no scheduler.** Exige reabrir a invariante (`TreinoPlanejadoRepository.java:223-230`,
  `IntervalsIcuRetrySchedulerImpl.java:32-37`) com critério novo (ex.: só treino de atleta com canal
  e aprovação anterior a X minutos). Maior risco de duplicar o trabalho do listener; latência de até
  15 min (`:75`).

Em qualquer opção, a janela é a Q5 (fundador): só planos vigentes/futuros, ou todos os aprovados.

*Revisão de 2026-12-21 (S1, SUPOSIÇÃO a verificar no DoR):* `reprocessarPlano` carrega **todos** os
treinos do plano (`findAllByPlanoSemanalIdAndTenantId`) e o claim só impede envio simultâneo; chamá-lo
como está, no evento de conexão, pode reenviar treino já sincronizado. A seleção (estado pendente +
janela, A11) precisa acontecer antes do envio — filtro no caminho do reenvio ou variante que receba
os ids dos treinos. Escolha do DoR.

## D2b. Idempotência por canal (A12)

*SUPOSIÇÃO a verificar no DoR (S2):* o intervals.icu faz upsert pelo `externalId` determinístico
(`IntervalsIcuPushListener.java:58-60`); o Garmin não usaria o `externalId` como chave. O DoR confere
em `GarminTrainingAdapter` qual chave evita o segundo workout (ex.: id de workout armazenado no
treino) e, se não houver, o reenvio pelo Garmin só envia treino sem id armazenado (R4).

## D3. Quem vê (Q3)

Treinador: chip existente (`SyncStatusChip.tsx:29-35`, `:53-57`), sem mudança com a opção A. Atleta:
nenhum DTO expõe o estado hoje; mostrar exige campo novo no DTO do atleta e texto definido —
recomendação do CPO é não fazer nesta change.

## Fora deste design

Convite para conectar o canal na aprovação (handoff, seção 8; candidata a Gate 3, Q4).
