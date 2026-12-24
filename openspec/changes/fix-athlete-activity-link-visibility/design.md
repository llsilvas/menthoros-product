# Design: fix-athlete-activity-link-visibility

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-vinculo-atividade-20261220. Mostra as
> opções e onde cada uma toca o código. Q1 a Q6 decididas pelo fundador em 2026-12-21
> (HND-decisoes-onda-atleta-20261221; ver `proposal.md`): D2, D3 e D5 registram a escolha. D1 fechada e
> D6/D7 acrescentadas no DoR de 2026-12-24 (Q7–Q11). Linhas reconferidas em backend `develop` `47c5bce`
> e front `develop` `e104b11`.

## D1. De onde vem o vínculo na leitura do atleta

| Opção | Onde toca | Limite |
|---|---|---|
| Backend: campos novos no DTO da atividade | `TreinoRealizadoOutputDto` + `TreinoMapper.java:271`, servido por `GET /me/treinos` (`AtletaTreinoController.java:253`) | campo aditivo no contrato; precisa da data e do tipo do planejado (A5) e do "dia com plano visível" nos dois níveis — `PlanoSemanalRepository.VISIVEL_AO_ATLETA` e `TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA` (A6, N5, N6) — sem levar o enum de conciliação (A7) |
| Front: caminho inverso pelo plano | `GET /api/v1/planos/{id}` (`PlanoTreinoController.java:79-80`) → `TreinoPlanejadoOutputDto.treinoRealizadoId` (`:102`); padrão já usado em `useShareWorkout.ts:75-86` | só o plano atual aprovado: atividade de semana anterior (a lista aceita até 30 dias) fica sem planejado e sem como saber se havia plano no dia |

O caminho do front também não aplica o segundo nível: `treinoRealizadoId` vem por treino do plano,
e o recorte por `revisaoPendente` teria de ser refeito no front. O caminho do front não cobre a
janela da lista; a opção de backend é a que cumpre A5/A6 para toda
atividade listada.

**Decidida (DoR, 2026-12-24): backend.** O caminho do front não cumpre A5/A6 fora do plano atual nem
aplica o segundo nível. Forma do contrato em D6.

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
  `ManualTrainingFormPage.tsx:205` (rota `/athlete/training/log`, `App.tsx:154`), com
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

**Limite (Q10, 2026-12-24):** a página só abre pela Home, pelo Plano ou pelo modo treino quando o dia
ainda pede registro; a navegação fixa não chega nela. Entrada permanente fica fora desta change (R4).

## D5. Atividade em dia cujo planejado já tem outra atividade (Q6)

O vínculo é 1:1 (`tp.treinoRealizado`). A regra do "dia com plano" de A2 considera só planejado
visível **ainda sem atividade vinculada** (atividade `CANCELADO` vinculada também ocupa, Q12); a atividade extra num dia já cumprido cai em N7. **Decidida (Q6, 2026-12-21): nada a mostrar** — nem
planejado, nem "não vinculada".

## D6. Contrato e cálculo (DoR, 2026-12-24)

`TreinoRealizadoOutputDto` é compartilhado (treinador, importação, prompt do plano; ver `proposal.md`).

- **Campo:** `planLink` (nome em inglês, ADR-0007), record aninhado `PlanLink(state, plannedDate,
  plannedType)`, com `state` num enum novo `PlanLinkState { LINKED, UNLINKED }`. Três estados para o
  atleta: `LINKED` com data e tipo; `UNLINKED` sem data nem tipo; campo ausente = não mostrar nada.
  O backend nunca emite `LINKED` sem `plannedDate` e `plannedType` (o planejado tem os dois); o teste
  do front para esse caso é só defesa.
  `ReconciliationStatus` não entra (A7).
- **Quem preenche:** só `TreinoServiceImpl.listarTreinosRecentes` (`GET /me/treinos`). `TreinoMapper`
  continua sem repositório e devolve `planLink = null`; os construtores posicionais legados
  (`TreinoRealizadoOutputDto.java:186`, `:242`) passam `null`. Com `@JsonInclude(NON_NULL)` (`:19`) o
  campo some das outras respostas (A10).
- **Consultas em lote:** duas a mais por requisição, fixas, independentes do número de atividades. As
  duas concatenam `PlanoSemanalRepository.VISIVEL_AO_ATLETA` e
  `TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA` em JPQL; a regra não é refeita em memória
  (`PlanoSemanalRepository.java:24-26`; `TreinoPlanejado.planoSemanal` é `LAZY`, `:55`).
  - (a) **Visíveis vinculados:** ids dos planejados vinculados às atividades da lista que passam nos
    dois níveis, qualquer que seja a data deles (passo 2 de D7; M1 do DoR, 2026-12-24). Pulada quando
    nenhuma atividade da lista tem vínculo.
  - (b) **Planejados do dia:** planejados do atleta e tenant na janela da lista, nos dois níveis, de
    tipo diferente de `DESCANSO`, com a indicação de ter ou não realizado vinculado (passo 4 de D7).
  O estado de cada atividade sai em memória a partir das duas.
- **Janela:** a da lista, sem mudança (`hoje.minusDays(dias)..hoje`, inclusiva). Mesma data = mesmo
  `data_treino` (`LocalDate` gravado), sem conversão de fuso.

## D7. Regra do estado (DoR, 2026-12-24)

Para cada atividade da lista, em ordem:

1. `status_sincronizacao = CANCELADO` → ausente (N10).
2. Vinculada a planejado que passa nos dois níveis → `LINKED` com data e tipo (A1, A5, N4), mesmo com o
   planejado fora da janela da lista. Vinculada a planejado que falha um nível → ausente (N5, N6).
3. Sem vínculo e triada pelo treinador (`NAO_PLANEJADO` com `reconciled_by` diferente de `SYSTEM`) →
   ausente (N8).
4. Sem vínculo, com planejado no mesmo dia que passa nos dois níveis, de tipo diferente de `DESCANSO`
   e sem realizado vinculado → `UNLINKED` (A2, N9, N7, N11). Qualquer realizado vinculado ocupa o
   planejado, `CANCELADO` inclusive (Q12, N12), como `TreinoPlanejadoRepository.java:184`.
5. Senão → ausente (A6, N2).

## Fora deste design

Alerta antes do fechamento semanal (handoff, seção 8; Q3: derivada D4, candidata a Gate 3, sem change
aberta) e o limiar do gap (Q4, só validação pós-deploy).
