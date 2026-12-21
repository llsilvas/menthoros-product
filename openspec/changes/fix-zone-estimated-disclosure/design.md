# Design: fix-zone-estimated-disclosure

> Rascunho de 2026-12-20, escrito no refine com o handoff HND-zone-estimada-20261220. Mostra as
> opções e onde cada uma toca o código. **Nenhuma decisão está tomada aqui:** Q1 a Q3 são do fundador
> (ver `proposal.md`). Linhas conferidas em backend `develop` `4596100` e front `develop` `afeb5d7`.
>
> **Decidido em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221, seção 5):** trilha Full · S;
> D1 = opção A (campo aditivo em `ZonaDistribuicaoDto`); D2 = opção 3: estimada = `fcLimiarEstimada`
> **e** `modo_zonas_fc != MANUAL` (MANUAL conta como medido; `fcLimiarEstimada()` sozinho não olha o
> modo, então o cálculo combina os dois); D3 com texto na voz do treinador, base "seu treinador ainda
> não mediu seu limiar"; aviso sem sinal ao treinador. A zumbi é arquivada (Q1).

## D1. Onde o sinal chega ao atleta (Q2)

Hoje o atleta só tem `GET /api/v1/atletas/me/metricas/zonas` (`AtletaProgressController.java:160`),
que devolve `ZonaDistribuicaoDto` (`ZonaDistribuicaoDto.java:12-31`). O sinal vive no DTO do treinador
(`AthleteTrainingZonesOutputDto`, montado em `CoachAthleteZonesServiceImpl.java:185` a partir de
`AncorasZonas`).

| Opção | O que muda | Toca | Trilha |
|---|---|---|---|
| A. Campo aditivo no endpoint do atleta (recomendação do CPO, implícita em A2) | `ZonaDistribuicaoDto` ganha `boolean zonesEstimated`, calculado em `AtletaProgressServiceImpl.getDistribuicaoZonas` (`:112-133`) com `AncorasZonas.de(atleta, null)` | backend: DTO, service, IT do controller; front: `AthleteZones` (`AthleteProgress.ts:11-18`), `buildZonesReading` (`buildProgressReadings.ts:95`), `ZonesBlock.tsx` | Full |
| B. Endpoint novo de leitura das âncoras para o atleta (`/atletas/me/zonas`) | novo controller `hasRole('ATLETA')` reusando `AncorasZonas` | backend maior (controller, autorização, teste de tenant); front: hook novo | Full |
| C. Front-only | o atleta não pode chamar o endpoint do treinador (`CoachAthleteZonesController.java:31`); não há dado legível | — | **Não cumpre A2** |

A não pede migration (P2): o sinal deriva de `fc_limiar`, `fc_maxima` e `modo_zonas_fc`.

**Risco R4 (revisão de produto de 2026-12-21).** Na opção A, o sinal sai de
`AncorasZonas.de(atleta, null)`, mas o tempo em zona é classificado por
`identificarZonaFC(etapa.getFcMedia(), atleta)` (`AtletaProgressServiceImpl.java:124`), que resolve as
zonas a partir do `Atleta` por outro caminho. A8 exige que os dois usem a mesma âncora (limiar nulo ⇒
`0.85 × FC máxima`, `AncorasZonas.java:83-85`); o teste do serviço compara as duas para o mesmo atleta.
Qualquer opção escolhida na Q2 herda essa exigência.

## D2. O que é "zona estimada"

As zonas de FC são calculadas sobre o limiar (`ZonaTreinoService.java:156-168`); sem limiar, ele vem
de `0.85 × fcMaximaCalculada` (`AncorasZonas.java:92-94`). Regras candidatas:

1. **`fcLimiarEstimada`** (`AncorasZonas.java:83-85`): limiar ausente. Descreve a âncora real da zona.
2. **`fcMaxima.estimada`** (`AncorasZonas.java:87-89`), o que a proposal original citava: erra o atleta
   com FC máxima medida e limiar ausente (sem aviso com zona estimada).
3. **(1) e modo LIMIAR**: em `modo_zonas_fc = MANUAL` as faixas são do treinador e não há aviso.

A opção 3 é a mais fiel ao que a tela mostra; a escolha entra na resposta da Q2. Em todas, um atleta
com limiar medido e FC máxima ausente tem zona medida e não vê aviso (cenário na spec).

## D3. Onde o aviso aparece

Só no `ZonesBlock` (`AthleteProgressPage.tsx:147`). O estado vazio já é tratado antes: com
`duracaoTotalSegundos = 0`, `buildZonesReading` devolve `null` e o bloco não renderiza
(`AthleteProgressPage.tsx:145`), então o aviso dentro do bloco não substitui o vazio (A3/N2). Texto e
voz: Q3 e Q5. Padrão visual reusável: `ProfileHeader.tsx:82`.

## Riscos do pre-mortem (Codex, 2026-12-21)

R5 a R9 do `proposal.md`: teste de A8 com o classificador real (R5), contrato conferido ponta a ponta
e no E2E (R6), backend publicado antes do front (R7), redação "registrou" admissível na revisão de
texto (R8), denominador da métrica restrito a quem tem tempo em zona (R9).

## Fora deste design

O destino da zumbi (Q1) não muda as opções acima: se for absorvida, esta change continua sem status
de confiança nem recomendação de teste. O sinal na fila do treinador (handoff, seção 8) é Gate 3.
