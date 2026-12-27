# Proposal: fix-coach-partial-workout-state

**Tamanho:** XS · **Trilha:** Fast (só front; sem contrato nem schema)
**Iniciativa:** nenhuma — correção de exibição posterior à foto do G5
**Gaps:** nenhum
**Decisões:** fundador, 2026-12-27: sai como change separada, antes da proposta de parcial
**Evidências:** HND-importacao-propoe-parcial-20261227 (seção 3, resultado para o coach)
**Origem:** add-imported-activity-partial-proposal

## Why

O treinador vê "Pendente" num treino que o atleta declarou feito em parte. Lê como não cumprido o que
foi parcialmente cumprido, justamente na tela em que decide sobre a semana.

## What Changes

Os dois cards de treino do treinador mostram "Feito em parte", com texto e ícone próprios, para o
status `PARCIAL`:

- perfil do atleta, semana vigente: `treinoPlanejadoEstado.ts:16-22@c9cdb30`, usado por
  `CurrentWeekPlan.tsx:101`; o tipo `AtletaPerfilCoach.ts:45` não lista `PARCIAL`;
- Planos: `TreinoCard.tsx:74-105@c9cdb30`, que só distingue realizado e perdido.

O backend já envia o status (`CoachAthleteProfileServiceImpl.java:325@7ab7b6f`); as telas são de
TECNICO/ADMIN (`CoachAthleteProfileController.java:33`).

**Fora de escopo:** percentual feito (Q8 de `fix-athlete-partial-execution`); contagem e volume de
realizados do painel da semana (`planoSemanaUtils.ts:58-65`); cor ou regra nova de aderência; app do
atleta.

## Critérios de aceite

- **A1.** Given um treino `PARCIAL`, When o treinador abre o perfil do atleta, Then o card mostra "Feito
  em parte" com ícone, e não "Pendente".
- **A2.** Given o mesmo treino, When o treinador abre o plano em Planos, Then o card mostra o mesmo.
- **A3.** Os demais status continuam como hoje, e marcar como perdido continua disponível para um
  `PARCIAL` passado.

## Métrica de sucesso

Nenhum treino `PARCIAL` exibido como "Pendente" nas duas telas do treinador.

## Open Questions & Assumptions

- Premissa: o payload de Planos traz `statusTreino` com o valor `PARCIAL`, como os demais status.
- Cor do estado: neutra com ícone próprio; o texto carrega o sinal. Ajustável no QA visual.
