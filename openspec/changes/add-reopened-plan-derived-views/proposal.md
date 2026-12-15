# Proposal: add-reopened-plan-derived-views

**Tamanho:** M · **Trilha:** Full (schema — migration aditiva sem backfill; contrato de API em dois DTOs;
dois repositórios; incerteza na narrativa da análise)
**Iniciativa:** INI-04
**Gaps:** GAP-141
**Decisões:** P-01 opção B (fundador, 2026-12-11); origem de treino movido, volume aprovado e análise sem comparação (fundador, 2026-12-13); divisão em três changes (fundador, 2026-12-13)
**Origem:** add-reopened-plan-workout-freeze

## Status

- Nascida da divisão de `add-reopened-plan-workout-freeze` (2026-12-13). As três decisões de produto já
  foram tomadas lá. DoR em andamento desde 2026-12-15: três rodadas NOT READY (Claude + Codex), com
  `D1` e `D2` reescritos a cada uma.
- **Depende de `add-reopened-plan-workout-freeze` mergeada em `develop`**: tudo aqui lê o marcador
  `revisao_pendente`. O `add-reopened-plan-push-gate` também está mergeado (2026-12-15).
- **Restrição de promoção:** o PR `develop → main` só sai com as três changes da divisão mergeadas.
  Isso também garante que, em produção, nenhum treino está marcado quando a `V124` roda (`D2`).
- **`IMPLEMENTATION_AUTHORIZATION = GRANTED` (2026-12-15).** Nenhum gap é fechado por esta spec nem pelo merge.

## Why

A change-mãe esconde o treino em revisão das consultas de treino. Três superfícies derivadas continuam
revelando a edição ou apagando o que o atleta tinha sem aviso:

1. **Treino movido:** some do dia de origem sem selo; o selo vai só para o destino.
2. **Volume semanal:** `volumePlanejadoKm` e `volumeAlvoKm` mudam na hora com a edição de distância, e
   o atleta vê os totais no plano.
3. **Análise do realizado:** a comparação e a narrativa leem a prescrição vigente do treino vinculado,
   inclusive a ainda não aprovada.

## What Changes

1. **Captura do aprovado e origem do treino movido** (`D1`): colunas `data_origem_revisao` e
   `distancia_aprovada_km` por treino, gravadas antes da edição; as origens ficam numa lista no plano
   (`dias_origem_revisao`), fora do alcance da remoção pela prova; `diasEmRevisao` inclui a origem.
2. **Volume aprovado** (`D2`): derivado dos treinos em revisão (sem delta nem backfill); o alvo do atleta é
   igual ao planejado derivado, e o fluxo da prova passa a gravar o alvo como o planejado. O atleta vê os valores aprovados enquanto o plano está em revisão.
3. **Análise sem prescrição em revisão** (`D3`): comparação omitida e narrativa gerada sem o bloco de
   prescrição; aviso no front.

## Non-goals

- Guardar a prescrição aprovada anterior para comparar (snapshot por treino; descartado na mãe).
- Regenerar a narrativa depois da aprovação (questão aberta 1).
- Volume do treinador: inalterado, exceto o alvo, que passa a acompanhar a prova (`D2`).

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `N7c'` | **Given** treino aprovado movido durante a reabertura, **Then** origem e destino aparecem em revisão; um segundo movimento preserva a origem | teste de service |
| `N7m` | **Given** distância de treino alterada durante a reabertura, **Then** o atleta vê volume planejado e alvo da última aprovação; aprovado, vê os novos | teste de service |
| `N7m'` | **Given** plano aprovado editado (publica na hora) e depois reaberto, **Then** os volumes planejado e alvo exibidos ao atleta durante a revisão incluem aquela edição; idem para a inserção do treino `PROVA` na reabertura (o alvo acompanha a prova, decisão do fundador de 2026-12-15) | teste de service |
| `N7l` | **Given** treino executado vinculado a planejado em revisão, **Then** a análise vem sem comparação e com `prescricaoEmRevisao`; aprovado, a comparação volta | teste de service |
| `N7l'` | **Given** narrativa gerada enquanto o planejado está em revisão, **Then** o prompt não contém o bloco de prescrição | teste de service |
| `N7c''` | **Given** treino aprovado movido do dia A para B e depois substituído por prova em B (e a prova cancelada ou movida), **Then** o dia A continua em revisão | teste de service |
| `N7m''` | **Given** edição oculta de distância e prova substituindo aquele treino, **Then** o atleta vê o total publicado (aprovado − treino removido + prova) | teste de service |
| `N7m3` | **Given** plano aprovado e prova inserida, removida ou com distância alterada, **Then** planejado e alvo gravados ficam iguais e o atleta em revisão vê o planejado derivado (sem edição oculta, inclusive a de treino removido pela prova); plano antigo com alvo diferente do planejado não aparece ao atleta | teste de service |
| `N7c3` | **Given** treino criado na reabertura e depois movido, **Then** nenhum dia de origem fica em revisão | teste de service |
| `D1-sel` | Dia com outro treino visível também mostra o selo quando é origem ou destino de treino em revisão | teste de front |
| `D2-mig` | `V124` é aditiva e não altera linhas existentes | teste de migration (critério técnico, sem cenário na spec delta) |
| — | Suítes verdes | `./mvnw clean verify`; `npm run lint && npm run build && npm run test:run && npm run test:e2e` |

## Métrica de sucesso

Nenhuma superfície do atleta revela distância, volume ou prescrição em revisão, e nenhum dia com
treino aprovado some sem selo — medido por `N7c'`, `N7m`, `N7m'`, `N7l`, `N7l'`.

## Impact

- **Repositórios:** `menthoros-backend` e `menthoros-front` (aviso na análise).
- **Schema:** migration aditiva `V124`, sem `DROP` e sem backfill: `data_origem_revisao date null` e
  `distancia_aprovada_km numeric(10,3) null` em `tb_treino_planejado`; `dias_origem_revisao varchar(100)
  null` em `tb_plano_semanal`.
- **Contrato de API (aditivo):** `diasEmRevisao` passa a incluir a origem (mesmo campo);
  `volumePlanejadoKm` e `volumeAlvoKm` do `PlanoSemanalOutputDto` trazem os aprovados para `ATLETA` em
  revisão (mesmos campos); o DTO da análise
  (`GET /api/v1/atletas/me/realizados/{id}/analise`) ganha `prescricaoEmRevisao`.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Escrita nova de volume sem passar pela regra | Volume do atleta é derivado dos treinos em revisão e o alvo é igual a ele; teste por caminho (`D2`) |
| Treino já marcado em `develop` antes da `V124` conta como criado na revisão | Ambiente de testes; em produção as migrations entram juntas, sem marcador ligado (`D2`) |
| Narrativa sem prescrição fica pobre | Aceito; questão aberta 1 |

## Open Questions & Assumptions

1. **Resolvida em 2026-12-15: fica.** A narrativa gerada durante a revisão fica sem a comparação com o
   plano e não é regenerada na aprovação (sem gatilho novo, sem custo de LLM). Pergunta original: a
   narrativa fica sem a comparação para sempre, ou é
   regenerada na aprovação? A spec assume "fica", que é o mínimo coerente com a decisão de omitir a
   comparação. Regenerar exige gatilho na aprovação e custo de LLM. Decisão de produto antes do DoR.
