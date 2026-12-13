# Design: add-reopened-plan-derived-views

Referências de linha medidas em `develop` do backend em `8135f3d` (2026-12-13). Pressupõe o marcador
`revisao_pendente`, a limpeza na aprovação (`D3`) e o DTO com `emRevisao`/`diasEmRevisao` (`D5`) de
`add-reopened-plan-workout-freeze`.

## D1 — Origem do treino movido (decidido pelo fundador, 2026-12-13)

Sem a origem, o treino movido some do dia em que o atleta o esperava sem selo nenhum: o selo iria só
para o destino.

- Coluna `tb_treino_planejado.data_origem_revisao date null`.
- `moverTreinoParaData`, em plano reaberto, grava `data_origem_revisao = dataTreino` **só se ainda for
  nula** (a origem é a data aprovada; um segundo movimento não a sobrescreve).
- `diasEmRevisao` passa a ser a união de `dataTreino` e `data_origem_revisao` dos treinos omitidos.
  Treino movido de volta à origem continua em revisão (o marcador não desliga por edição) e a união dá
  um dia só.
- A aprovação zera a coluna, no mesmo laço da limpeza do marcador.
- Treino criado durante a reabertura não tem origem (não havia versão aprovada).

## D2 — Volume aprovado (decidido pelo fundador, 2026-12-13; bloqueante do Codex incorporado)

O plano expõe dois agregados ao atleta: `volumePlanejadoKm` e `volumeAlvoKm`
(`PlanoSemanalOutputDto:30,36`). Os dois mudam na hora com a edição de distância
(`TreinoPlanejadoServiceImpl.ajustarVolumePlano`, `:233-234`), e o fluxo da prova recalcula
`volumePlanejadoKm` a partir de todos os treinos (`ProvaNoPlanoService:190,250,308`), inclusive os
ocultos.

**Colunas:** `tb_plano_semanal.volume_aprovado_km` e `volume_alvo_aprovado_km`, mesmo tipo dos atuais.

**Quando mudam** — a regra é "o atleta vê o total do que está publicado":

- **Aprovação:** copia `volumePlanejadoKm → volumeAprovadoKm` e `volumeAlvoKm → volumeAlvoAprovadoKm`.
- **Escrita publicada na hora** muda os aprovados pelo **mesmo delta** que aplica nos atuais:
  - edição em plano `APROVADO` (`N7d` da mãe);
  - fluxo da prova (`aplicarProvaEmSemanaExistente`, `removerProvaDeSemanaExistente`,
    `atualizarTreinoVinculado`), que insere, remove ou atualiza o treino `PROVA`, visível;
  - edição do treinador em treino vinculado à prova (sem marcador, `D8` da mãe).
- **Escrita que liga ou incide sobre treino marcado** (edição/criação em plano reaberto fora da
  exceção da prova) muda só os atuais. É ela que fica oculta.

Delta, não cópia: copiar o atual numa escrita publicada levaria junto as edições ocultas anteriores.

**Implementação:** um método em `PlanoSemanal`, `aplicarDeltaVolume(deltaPlanejado, deltaAlvo,
publicado)`, chamado por `ajustarVolumePlano` e pelos três pontos de `ProvaNoPlanoService` (que passam
a calcular o delta entre o total novo e o anterior). Ponto único, testável sem banco.

**Leitura:** `buscarPlanoPorAtleta` para `ATLETA` com `emRevisao` devolve `volumePlanejadoKm =
volumeAprovadoKm` e `volumeAlvoKm = volumeAlvoAprovadoKm`; fora da revisão, os atuais. Os campos do
DTO não mudam; o front não sabe da troca. `volumeRealizadoKm` não muda (é execução).

**Backfill na `V124`:** `volume_aprovado_km = volume_planejado_km` e
`volume_alvo_aprovado_km = volume_alvo_km` para **todos** os planos. Em produção é exato: a restrição
de promoção faz `V123` (marcador) e `V124` entrarem no mesmo deploy, então nenhum treino está marcado
quando o backfill roda. Em `develop` pode haver plano reaberto com edição oculta já aplicada aos
atuais; o aprovado nasce com a edição — limitação aceita no ambiente de testes. Valor nulo cai nos
atuais (defesa).

## D3 — Análise do realizado sem prescrição em revisão (`PM-6` da mãe; bloqueante do Codex incorporado)

Duas leituras da prescrição vigente no fluxo de análise:

- `AtletaWorkoutAnalysisServiceImpl.planejado(TreinoRealizado)` (`:155-162`), usado na comparação e no
  veredito de `dtoPendente`/`dtoCompleto` (`:126-145`);
- `WorkoutAnalysisPromptDataBuilder.build` (`:49-58`), que monta o bloco `planned` do prompt da
  narrativa (tipo, distância, RPE, duração, etapas). A narrativa gerada é persistida e devolvida em
  `dtoCompleto` — revelaria os números em revisão em texto, mesmo com a comparação omitida.

Decisão do fundador (2026-12-13): **omitir a comparação enquanto o treino vinculado estiver em
revisão.** Estendida à narrativa, pelo mesmo princípio:

- `planejado(...)` devolve vazio quando `treinoPlanejado.isRevisaoPendente()`; o DTO ganha
  `prescricaoEmRevisao = true` e o veredito vem vazio.
- `WorkoutAnalysisPromptDataBuilder.build` omite o bloco `planned` quando o planejado está em revisão.
  A narrativa fala só do executado.
- Narrativa gerada **antes** da edição usou a prescrição aprovada e fica como está.
- Depois da re-aprovação o marcador cai e a comparação volta; a narrativa gerada durante a revisão não
  é regenerada (questão aberta 1 do proposal).
- O endpoint é só do atleta (`GET /api/v1/atletas/me/realizados/{id}/analise`, `ATLETA`/`ADMIN`,
  `AtletaTreinoController:143`): a omissão é incondicional ali.

## Plano de teste

| Nível | Cobre |
|---|---|
| Service (`TreinoPlanejadoServiceImplTest`) | origem gravada só no primeiro movimento em plano reaberto (`D1`, `N7c'`) |
| Service (`PlanoServiceImplTest`) | `diasEmRevisao` com origem e destino; volumes aprovados para `ATLETA` em revisão; `TECNICO` vê os atuais (`D1`, `D2`, `N7m`) |
| Unitário (`PlanoSemanalTest`) | `aplicarDeltaVolume` publicado × oculto (`D2`) |
| Service (`TreinoPlanejadoServiceImplTest`, `ProvaNoPlanoServiceTest`) | edição em plano aprovado e fluxo da prova movem os aprovados; edição marcada não (`D2`, `N7m'`) |
| Service (`PlanoReviewServiceImplTest`) | aprovação copia os volumes e zera a origem (`D1`, `D2`) |
| Migration (banco real) | backfill dos dois volumes aprovados (`D2`) |
| Service (`AtletaWorkoutAnalysisServiceImplTest`) | sem comparação e com `prescricaoEmRevisao` em revisão; normal sem marcador (`D3`, `N7l`) |
| Service (`WorkoutAnalysisPromptDataBuilderTest`) | sem bloco `planned` em revisão (`D3`, `N7l'`) |
| Front | aviso no `WorkoutAnalysisCard` com `prescricaoEmRevisao` |

## Rollback

Reverter os merges de backend e front. As colunas da `V124` podem ficar: são nulas, não são lidas pelo
código anterior e não bloqueiam escrita.
