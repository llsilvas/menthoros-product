# Proposal: add-reopened-plan-attention-highlight

**Tamanho:** S · **Trilha:** Full (dois repositórios: sinal novo no backend e card no front)
**Iniciativa:** INI-04
**Gaps:** nenhum — complemento de produto de `GAP-141`, que é coberto (em parte) pela change de origem
**Decisões:** Q3 de `add-reopened-plan-workout-freeze` = destaque na fila, sem publicação automática (fundador, 2026-12-12); split da change de origem (fundador, 2026-12-12)
**Origem:** add-reopened-plan-workout-freeze

## Status

- Proposta inicial (2026-12-12), nascida do split de `add-reopened-plan-workout-freeze` (`design.md`
  `D10` de lá). Sem design, sem revisão de produto, sem pre-mortem, sem DoR.
- **Depende de `add-reopened-plan-workout-freeze` mergeada**: o sinal lê o marcador
  `revisao_pendente` que ela cria.
- **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.**

## Why

Com o congelamento, treino editado em plano reaberto some do atleta até a re-aprovação. Se o
treinador reabre, edita e esquece de aprovar, o atleta fica com o dia vazio. A fila de atenção já
lista plano aguardando revisão, mas não distingue o caso urgente: treino em revisão para hoje ou
amanhã. O fundador decidiu destacar esse caso e **nunca** publicar sozinho por prazo — publicar é
ato do treinador.

## What Changes

1. **Motivo novo** em `MotivoAtencao` (ex.: `PLANO_REABERTO_EM_REVISAO`), com peso e ação sugerida
   ("Aprove a semana: o atleta está sem o treino de hoje/amanhã até a aprovação").
2. **Avaliação na hora** em `CoachAttentionSignalEvaluator`, no padrão de `avaliarProvaPendente`:
   sinal quando o atleta tem plano reaberto com treino `revisao_pendente` em hoje ou amanhã.
   Severidade a definir (proposta: CRITICA para hoje, ALTA para amanhã).
3. **Fora das sugestões automáticas**: entra em `SugestaoCoachGeneratorJob.MOTIVOS_IGNORADOS`, como
   `PROVA_ATLETA` — a ação é do treinador aprovar.
4. **Front**: card do motivo na fila de atenção, levando à revisão do plano.

O sinal some sozinho na re-aprovação, porque o marcador é limpo.

## Non-goals

- Publicação automática por prazo (decisão do fundador).
- Lembrete por e-mail ou notificação push ao treinador.
- Qualquer mudança no gate de visibilidade do atleta.

## Critérios de aceite (rascunho)

| # | Critério |
|---|---|
| `H1` | **Given** plano reaberto com treino em revisão hoje, **Then** o atleta aparece na fila com o motivo novo, severidade CRITICA |
| `H2` | **Given** treino em revisão só amanhã, **Then** motivo novo com severidade ALTA |
| `H3` | **Given** treino em revisão depois de amanhã, ou plano reaberto sem treino em revisão, **Then** sem sinal |
| `H4` | **Given** o plano de `H1` aprovado, **Then** o sinal some |
| `H5` | O motivo não gera sugestão automática |
| `H6` | Isolamento por tenant preservado |

## Open Questions & Assumptions

1. Severidade e peso do motivo frente a `DOR_RECORRENTE` (55) e `FADIGA` (50).
2. "Hoje" e "amanhã" no fuso de quem: assessoria ou atleta? (seguir o que a fila já usa).
3. Texto da ação sugerida e do card — skill de copy.
