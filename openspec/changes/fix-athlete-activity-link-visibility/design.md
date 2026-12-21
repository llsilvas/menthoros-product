# Design: fix-athlete-activity-link-visibility

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-vinculo-atividade-20261220. Mostra as
> opções e onde cada uma toca o código. **Nenhuma decisão está tomada aqui:** Q1, Q2 e Q4 são do
> fundador (ver `proposal.md`). Linhas conferidas em backend `develop` `4596100` e front `develop`
> `afeb5d7`.

## D1. De onde vem o vínculo na leitura do atleta

| Opção | Onde toca | Limite |
|---|---|---|
| Backend: campos novos no DTO da atividade | `TreinoRealizadoOutputDto` + `TreinoMapper.java:271`, servido por `GET /me/treinos` (`AtletaTreinoController.java:182`) | campo aditivo no contrato; precisa da data e do tipo do planejado (A5) e do "dia com plano visível" (A6, N5) sem levar o enum de conciliação (A7) |
| Front: caminho inverso pelo plano | `GET /api/v1/planos/{id}` (`PlanoTreinoController.java:79-80`) → `TreinoPlanejadoOutputDto.treinoRealizadoId` (`:102`); padrão já usado em `useShareWorkout.ts:75-86` | só o plano atual aprovado: atividade de semana anterior (a lista aceita até 30 dias) fica sem planejado e sem como saber se havia plano no dia |

O caminho do front não cobre a janela da lista; a opção de backend é a que cumpre A5/A6 para toda
atividade listada. A escolha final é do `/implement`, depois da Q1.

## D2. O estado "não vinculada" (Q1)

| Opção | O que o atleta vê | Custo |
|---|---|---|
| A | planejado quando vinculado; "não vinculada" em toda atividade sem vínculo (A2) | base |
| A com corte (recomendação do CPO) | planejado quando vinculado; "não vinculada" só em dia com treino planejado visível (A6); dia sem plano não mostra estado | igual a A: o dado do dia já é necessário para A5 |
| B | A + contestação | endpoint de escrita + fila do treinador; outra change |

Medido: sem o corte, 59 de 63 estados "não vinculada" cairiam em dia sem plano.

## D3. Saída do estado (Q2)

- **Orientação:** uma linha de texto no estado "não vinculada" sugerindo falar com o treinador; sem
  endpoint, sem botão de escrita.
- **Informativo:** sem orientação, e a spec declara o estado como informativo (A8).

## Fora deste design

Alerta antes do fechamento semanal (handoff, seção 8; Q3) e o limiar do gap (Q4, só validação
pós-deploy).
