# Proposal: add-reopened-plan-derived-views

**Tamanho:** M · **Trilha:** Full (schema — migration aditiva com backfill; contrato de API em dois DTOs;
dois repositórios; incerteza na narrativa da análise)
**Iniciativa:** INI-04
**Gaps:** GAP-141
**Decisões:** P-01 opção B (fundador, 2026-12-11); origem de treino movido, volume aprovado e análise sem comparação (fundador, 2026-12-13); divisão em três changes (fundador, 2026-12-13)
**Origem:** add-reopened-plan-workout-freeze

## Status

- Nascida da divisão de `add-reopened-plan-workout-freeze` (2026-12-13). As três decisões de produto já
  foram tomadas lá; os dois bloqueantes do Codex na segunda rodada (narrativa da análise e
  `volumeAlvoKm`) estão tratados aqui e não passaram pelo DoR. Aguardando DoR.
- **Depende de `add-reopened-plan-workout-freeze` mergeada em `develop`**: tudo aqui lê o marcador
  `revisao_pendente`.
- **Restrição de promoção:** o PR `develop → main` só sai com as três changes da divisão mergeadas.
  Isso também torna o backfill exato em produção (`D2`).
- **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** Nenhum gap é fechado por esta spec nem pelo merge.

## Why

A change-mãe esconde o treino em revisão das consultas de treino. Três superfícies derivadas continuam
revelando a edição ou apagando o que o atleta tinha sem aviso:

1. **Treino movido:** some do dia de origem sem selo; o selo vai só para o destino.
2. **Volume semanal:** `volumePlanejadoKm` e `volumeAlvoKm` mudam na hora com a edição de distância, e
   o atleta vê os totais no plano.
3. **Análise do realizado:** a comparação e a narrativa leem a prescrição vigente do treino vinculado,
   inclusive a ainda não aprovada.

## What Changes

1. **Origem do treino movido** (`D1`): coluna `data_origem_revisao`; `diasEmRevisao` inclui a origem.
2. **Volume aprovado** (`D2`): colunas `volume_aprovado_km` e `volume_alvo_aprovado_km`; o atleta vê os
   valores aprovados enquanto o plano está em revisão.
3. **Análise sem prescrição em revisão** (`D3`): comparação omitida e narrativa gerada sem o bloco de
   prescrição; aviso no front.

## Non-goals

- Guardar a prescrição aprovada anterior para comparar (snapshot por treino; descartado na mãe).
- Regenerar a narrativa depois da aprovação (questão aberta 1).
- Volume do treinador: inalterado.

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `N7c'` | **Given** treino aprovado movido durante a reabertura, **Then** origem e destino aparecem em revisão; um segundo movimento preserva a origem | teste de service |
| `N7m` | **Given** distância de treino alterada durante a reabertura, **Then** o atleta vê volume planejado e alvo da última aprovação; aprovado, vê os novos | teste de service |
| `N7m'` | **Given** plano aprovado editado (publica na hora) e depois reaberto, **Then** o volume exibido ao atleta durante a revisão inclui aquela edição; idem para a inserção do treino `PROVA` na reabertura | teste de service |
| `N7l` | **Given** treino executado vinculado a planejado em revisão, **Then** a análise vem sem comparação e com `prescricaoEmRevisao`; aprovado, a comparação volta | teste de service |
| `N7l'` | **Given** narrativa gerada enquanto o planejado está em revisão, **Then** o prompt não contém o bloco de prescrição | teste de service |
| `D2-bf` | Backfill da migration grava os volumes aprovados iguais aos atuais | teste de migration |
| — | Suítes verdes | `./mvnw clean verify`; `npm run lint && npm run build && npm run test:run` |

## Métrica de sucesso

Nenhuma superfície do atleta revela distância, volume ou prescrição em revisão, e nenhum dia com
treino aprovado some sem selo — medido por `N7c'`, `N7m`, `N7m'`, `N7l`, `N7l'`.

## Impact

- **Repositórios:** `menthoros-backend` e `menthoros-front` (aviso na análise).
- **Schema:** migration aditiva `V124`, sem `DROP`: `data_origem_revisao date null` em
  `tb_treino_planejado`; `volume_aprovado_km` e `volume_alvo_aprovado_km` em `tb_plano_semanal`, com
  backfill.
- **Contrato de API (aditivo):** `diasEmRevisao` passa a incluir a origem (mesmo campo);
  `volumePlanejadoKm` e `volumeAlvoKm` do `PlanoSemanalOutputDto` trazem os aprovados para `ATLETA` em
  revisão (mesmos campos); o DTO da análise
  (`GET /api/v1/atletas/me/realizados/{id}/analise`) ganha `prescricaoEmRevisao`.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Escrita nova que muda volume sem passar pelo ajuste do aprovado | Ajuste centralizado num método de `PlanoSemanal` (`D2`); teste por caminho |
| Backfill inexato em `develop`, onde a mãe pode já ter marcado treinos | Ambiente de testes; em produção as migrations entram juntas, sem marcador ligado (`D2`) |
| Narrativa sem prescrição fica pobre | Aceito; questão aberta 1 |

## Open Questions & Assumptions

1. **Narrativa gerada durante a revisão** fica sem a comparação com o plano para sempre, ou é
   regenerada na aprovação? A spec assume "fica", que é o mínimo coerente com a decisão de omitir a
   comparação. Regenerar exige gatilho na aprovação e custo de LLM. Decisão de produto antes do DoR.
