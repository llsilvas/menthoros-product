# Design: fix-push-resend-disconnected

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-push-sem-canal-20261220. Mostra as
> opções de cada pergunta aberta e onde cada uma toca o código. **Nenhuma decisão está tomada aqui:**
> Q1 a Q3 são do fundador (ver `proposal.md`). Linhas conferidas em backend `develop` `4596100` e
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

Em qualquer opção, decidir a janela (R3): só planos vigentes/futuros, ou todos os aprovados.

## D3. Quem vê (Q3)

Treinador: chip existente (`SyncStatusChip.tsx:29-35`, `:53-57`), sem mudança com a opção A. Atleta:
nenhum DTO expõe o estado hoje; mostrar exige campo novo no DTO do atleta e texto definido —
recomendação do CPO é não fazer nesta change.

## Fora deste design

Convite para conectar o canal na aprovação (handoff, seção 8; candidata a Gate 3, Q4).
