# Design: fix-athlete-activity-link-visibility

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-vinculo-atividade-20261220. Mostra as
> opções e onde cada uma toca o código. Q1 a Q6 decididas pelo fundador em 2026-12-21
> (HND-decisoes-onda-atleta-20261221; ver `proposal.md`): D2, D3 e D5 registram a escolha. Linhas conferidas em backend `develop` `4596100` e front `develop`
> `afeb5d7`.

## D1. De onde vem o vínculo na leitura do atleta

| Opção | Onde toca | Limite |
|---|---|---|
| Backend: campos novos no DTO da atividade | `TreinoRealizadoOutputDto` + `TreinoMapper.java:271`, servido por `GET /me/treinos` (`AtletaTreinoController.java:182`) | campo aditivo no contrato; precisa da data e do tipo do planejado (A5) e do "dia com plano visível" nos dois níveis — `PlanoSemanalRepository.VISIVEL_AO_ATLETA` e `TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA` (A6, N5, N6) — sem levar o enum de conciliação (A7) |
| Front: caminho inverso pelo plano | `GET /api/v1/planos/{id}` (`PlanoTreinoController.java:79-80`) → `TreinoPlanejadoOutputDto.treinoRealizadoId` (`:102`); padrão já usado em `useShareWorkout.ts:75-86` | só o plano atual aprovado: atividade de semana anterior (a lista aceita até 30 dias) fica sem planejado e sem como saber se havia plano no dia |

O caminho do front também não aplica o segundo nível: `treinoRealizadoId` vem por treino do plano,
e o recorte por `revisaoPendente` teria de ser refeito no front. O caminho do front não cobre a
janela da lista; a opção de backend é a que cumpre A5/A6 para toda
atividade listada. A escolha final é do `/implement` (a Q1 já está decidida).

## D2. O estado "não vinculada" (Q1)

| Opção | O que o atleta vê | Custo |
|---|---|---|
| A | planejado quando vinculado; "não vinculada" em toda atividade sem vínculo (A2) | base |
| **A com corte — decidida (Q1, 2026-12-21)** | planejado quando vinculado; "não vinculada" só em dia com treino planejado visível nos dois níveis (A2, A6); dia sem plano não mostra estado | igual a A: o dado do dia já é necessário para A5 |
| B | A + contestação | endpoint de escrita + fila do treinador; outra change |

Medido: sem o corte, 59 de 63 estados "não vinculada" cairiam em dia sem plano.

## D3. Saída do estado (Q2)

- **Orientação:** uma linha de texto no estado "não vinculada" sugerindo falar com o treinador; sem
  endpoint, sem botão de escrita.
- **Informativo:** sem orientação, e a spec declara o estado como informativo (A8).

**Decidida (Q2, 2026-12-21): orientação**, uma linha no estado "não vinculada"; sem endpoint novo.

## D4. Superfície do atleta (revisão de 2026-12-21)

Conferido em front `develop` `afeb5d7`: **não existe tela de detalhe da atividade do atleta.**

- A única leitura das próprias atividades é `RecentTrainingsList`
  (`src/features/athlete/components/RecentTrainingsList.tsx`), renderizada em
  `ManualTrainingFormPage.tsx:181` (rota `/athlete/training/log`, `App.tsx:154`), com
  `useManualTraining(7)` → `ManualTrainingService.listarRecentes` → `GET /me/treinos`. O item não tem
  `onClick`.
- `AthleteHomePage.tsx:68` também lê `GET /me/treinos`, mas só para streak e visão da semana; não lista
  atividades.
- `WorkoutDetailDrawer` (`/athlete/plan`, `AthletePlanPage.tsx:121`) parte do **planejado** do plano
  atual e já usa `treinoRealizadoId` para a análise; não é leitura da atividade.

**Decisão:** o planejado correspondente (data e tipo) e o estado "não vinculada" aparecem como uma
linha no item da `RecentTrainingsList`. Criar tela de detalhe fica fora desta change. Consequência: a
janela visível ao atleta é de 7 dias, menor que os 30 que o endpoint aceita; a regra do backend vale
para a janela inteira.

## D5. Atividade em dia cujo planejado já tem outra atividade (Q6)

O vínculo é 1:1 (`tp.treinoRealizado`). A regra do "dia com plano" de A2 considera só planejado
visível **ainda sem atividade vinculada**; a atividade extra num dia já cumprido cai em N7. **Decidida (Q6, 2026-12-21): nada a mostrar** — nem
planejado, nem "não vinculada".

## Fora deste design

Alerta antes do fechamento semanal (handoff, seção 8; Q3: derivada D4, candidata a Gate 3, sem change
aberta) e o limiar do gap (Q4, só validação pós-deploy).
