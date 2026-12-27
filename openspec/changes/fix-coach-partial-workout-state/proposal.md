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

As telas do treinador passam a chamar o status `PARCIAL` de "Feito em parte":

- perfil do atleta, card da semana vigente, com texto e ícone próprios: `treinoPlanejadoEstado.ts:16-22@c9cdb30`,
  usado por `CurrentWeekPlan.tsx:101`, ícone escolhido em `TreinoPlanejadoCard.tsx:115-119`; o tipo
  `AtletaPerfilCoach.ts:45` não lista `PARCIAL`;
- Planos, card do treino, com texto e ícone próprios: `TreinoCard.tsx:74-105@c9cdb30`, que só distingue
  realizado e perdido;
- Planos, diálogo de detalhe: `DetalheTreinoDialog.tsx:189-190@c9cdb30` mostra o rótulo do backend
  ("Parcial");
- cadeado de plano aprovado, nos dois cards: `watchChannel.ts:27-40@c9cdb30` não tem `PARCIAL` e cai em
  "Treino não editável".

O backend já envia o status (`CoachAthleteProfileServiceImpl.java:325@7ab7b6f`); as telas são de
TECNICO/ADMIN (`CoachAthleteProfileController.java:33`).

O payload de Planos entrega `statusTreino` como objeto `{value,label,...}` (`TreinoExecucaoStatus.java:6`);
o do perfil, como string.

**Fora de escopo:** percentual feito (Q8 de `fix-athlete-partial-execution`); contagem e volume de
realizados do painel da semana (`planoSemanaUtils.ts:58-65`); cor ou regra nova de aderência; app do
atleta.

## Critérios de aceite

- **A1.** Given um treino `PARCIAL`, When o treinador abre o perfil do atleta, Then o card mostra "Feito
  em parte" com ícone diferente do de "Pendente".
- **A2.** Given o mesmo treino, When o treinador abre o plano em Planos, Then o card mostra o mesmo, e o
  diálogo de detalhe também diz "Feito em parte".
- **A3.** Given um treino `PARCIAL` em plano aprovado e travado, When o treinador vê o cadeado em qualquer
  dos dois cards, Then o rótulo é "Treino feito em parte — não editável".
- **A4.** Os demais status continuam como hoje nas duas telas. Em Planos, um `PARCIAL` mantém os botões
  que tem hoje: "Realizado" e, quando a data do treino é até hoje (regra atual de `TreinoCard.tsx:79-81`,
  que não muda), "Perdido". O card do perfil não ganha ação nova.

## Métrica de sucesso

Nenhum treino `PARCIAL` exibido como "Pendente" ou "Parcial" nas telas do treinador.

## Testes e rollback

- **Sem E2E novo:** a change só altera texto e ícone de telas existentes, sem escrita, rota ou contrato
  novo; não toca os fluxos críticos do `CLAUDE.md` do front (`:285-299`). Cobertura em testes de
  componente.
- **Rollback:** reverter o PR; não há dado nem contrato envolvido.

## Open Questions & Assumptions

- Cor do estado: neutra, com ícone próprio; o texto carrega o sinal. Ajustável no QA visual.
