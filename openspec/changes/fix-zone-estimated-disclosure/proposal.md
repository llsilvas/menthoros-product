# Proposal: fix-zone-estimated-disclosure

**Tamanho:** S · **Trilha:** pendente da Q2 (declarada Fast em 2026-12-14 como front-only, premissa
refutada no refine; recomendação do CPO: Full, backend + front, sem migration). Ver `design.md`.
**Iniciativa:** INI-12
**Gaps:** GAP-150
**Evidências:** EV-20261205-292, EV-20261205-246, EV-20261205-291, EV-20261205-327, EV-20261205-328,
HND-zone-estimada-20261220 (adendo do CPO de 2026-12-20,
`menthoros-brain/10-Product/Engineering Handoffs/INI-12/HND-zone-estimada-20261220.md`)
INI-12 = confiabilidade da inteligência esportiva. GAP-150 = P1 · CONFIRMED · FRAGMENTED · HIGH ·
TWO_ROUTES.
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente.
- **Decisão pendente do fundador:** existe a change zumbi `add-zone-confidence-management` (0/12,
  parada desde 01/07) no mesmo tema. Esta proposta é a fatia mínima. Absorver a fatia aqui e arquivar
  a zumbi, ou reanimar a zumbi? É a Q1; sem decisão, esta change fica em rascunho.
- Front conferido em `develop` `8a5d89f6`.
- 2026-12-20: refinada com o handoff HND-zone-estimada-20261220 (seções 2, 4 e 7); linhas
  reconferidas em backend develop `4596100` e front develop `afeb5d7`. O tamanho continua S; a trilha
  fica pendente da Q2 (ver "Problema" e `design.md`).

## Problema

A zona de FC é estimada em 9 de 10 atletas: 10 de 10 em modo LIMIAR e apenas 1 com limiar medido. No
único atleta com limiar medido, a zona estimada erra 14 bpm (8,5%) e reclassifica 88% do tempo de
etapa, sempre para a zona mais alta. Leitura de produção do CPO em 2026-12-20 confirma: 10 atletas;
1 com `fc_maxima`, 1 com `fc_limiar`, 1 com `data_ultimo_teste_fc`.

O sinalizador existe e não chega ao atleta:

- A API do **treinador** o expõe: `AthleteTrainingZonesOutputDto.java:70` (`FcMaxima.estimada`) e
  `:53` (`Ancoras.fcLimiarEstimada`), servidos só por `GET /api/v1/coach/atletas/{atletaId}/zonas`
  (`CoachAthleteZonesController.java:37`, `@PreAuthorize("hasAnyRole('TECNICO', 'ADMIN')")` em `:31`).
  O tipo do front os conhece (`src/types/AthleteTrainingZones.ts:50` e `:58`).
- O atleta lê as zonas em `GET /api/v1/atletas/me/metricas/zonas` (`AtletaProgressController.java:160`,
  `hasRole('ATLETA')` em `:161`), que devolve `ZonaDistribuicaoDto` (z1..z5 + `duracaoTotalSegundos`,
  `ZonaDistribuicaoDto.java:12-31`) **sem** campo de estimativa. A classificação é por etapa,
  `identificarZonaFC(etapa.getFcMedia(), atleta)` (`AtletaProgressServiceImpl.java:124`, no método
  `:112-133`). O front consome em `useAthleteZones.ts:6` → `AthleteZones`
  (`src/types/AthleteProgress.ts:11-18`) → `buildZonesReading` (`buildProgressReadings.ts:95`) →
  `ZonesBlock.tsx`; nem `ZonesBlock.tsx` nem `zonesAdapter.ts` mencionam estimativa.
- O atleta vê tempo em zona sem saber que a âncora é populacional.

*Correção do refine de 2026-12-20:* a versão anterior dizia "front-only; o dado já existe na API".
Vale só para a API do treinador, que o atleta não pode chamar. Para a superfície do atleta, o dado
precisa sair no endpoint do atleta (ou num endpoint novo de leitura do atleta): é backend.

*Correção do refine de 2026-12-20:* a versão anterior usava `fcMaxima.estimada` como o sinal de
"zona estimada". As zonas de FC são calculadas sobre o limiar (`ZonaTreinoService.calcularZonasFC`,
`ZonaTreinoService.java:156-168`: "usando fcLimiar (LTHR) como base"; a FC máxima não entra), e o
limiar ausente cai no fallback `0.85 × fcMaximaCalculada` (`AncorasZonas.java:92-94`). O sinal que
descreve a âncora da zona é `fcLimiarEstimada` (`AncorasZonas.java:83-85`), não `fcMaxima.estimada`
(`:87-89`): um atleta com FC máxima medida e limiar ausente tem zona estimada e `fcMaxima.estimada =
false`. Em modo MANUAL as faixas são do treinador. Qual regra define "estimada" está no `design.md`
(D2) e entra na Q2.

*Correção do refine de 2026-12-20:* a versão anterior incluía "o treino do dia quando mostra tempo em
zona". Essa superfície não existe: nenhum componente de `src/features/athlete` lê `tempoEmZonas`
(`TreinoRealizadoOutputDto.java:180`); ele só é renderizado no front do treinador
(`ExecucaoZonas.tsx`, usado por `ExecucaoTreinoDialog.tsx:62`). A única tela do atleta com zona é o
bloco de progresso (`AthleteProgressPage.tsx:147`).

O `ProfileHeader.tsx:82` já usa a linguagem "⚠ intensidade estimada" em outro contexto (perfil de
treino, front do treinador); o padrão visual existe e pode ser reusado.

## Escopo

- Levar ao atleta, pelo endpoint que a tela do atleta consome, a informação de que a âncora da zona é
  estimada (forma e regra no `design.md`, decisão na Q2).
- Exibir o aviso no `ZonesBlock` (bloco de progresso), única tela do atleta com zona.
- Quando a zona for medida (limiar medido, ou faixas manuais, conforme D2), nada é exibido.
- O texto do aviso segue a Q3 (voz do treinador ou neutro).

## Fora de escopo

- Não altera cálculo de zona nem de limiar.
- Não cria limiar medido nem fluxo de medição.
- Não cria status de confiança, vencimento nem recomendação de teste (escopo da zumbi; handoff,
  seção 6).
- Não mexe nas telas do treinador.
- Não revive a `add-zone-confidence-management` por conta própria (Q1).
- Não cria superfície de tempo em zona no treino do dia (não existe hoje; ver A9).
- Não fecha a segunda metade do GAP-150 ("condicionar recomendação a limiar medido"; ver A11).
- Sinal de limiar não medido na fila de atenção do treinador (handoff, seção 8): candidata a Gate 3,
  fora desta change (Q4).

## Critérios de aceite

- **A1.** Com a zona estimada, a tela do atleta que mostra zona exibe o aviso de estimativa.
- **A2.** Com a zona medida, nenhum aviso é exibido.
- **A3.** O adaptador do atleta propaga o sinal sem alterar os valores de zona.
- **A4.** Teste cobre os dois casos e a ausência do campo (resposta antiga) não quebra a tela.

Critérios de produto do handoff HND-zone-estimada-20261220 (seção 4; lá numerados A1 a A5,
renumerados aqui para não colidir):

- **A7** (HND A1). A tela do atleta que mostra zona (`ZonesBlock`) exibe o aviso quando a âncora é
  estimada e não exibe quando é medida. Verifica-se com um cenário com os dois dados.
- **A8** (HND A2). O aviso é alimentado por dado que o atleta consegue ler: um cenário atravessa
  `GET /api/v1/atletas/me/metricas/zonas` com token de `ATLETA` e comprova que a estimativa chega na
  resposta que a tela consome (ou no endpoint do atleta escolhido na Q2, nomeado na spec).
- **A9** (HND A3). Onde não há tempo em zona (`duracaoTotalSegundos = 0`), o aviso não ocupa o lugar do
  estado vazio (N2). "Treino do dia" não entra: a spec declara que esta change não cria superfície de
  zona nele.
- **A10** (HND A4). O aviso diz o que fazer (voz do treinador: "seu treinador ainda não mediu seu
  limiar") ou a spec declara que é só informativo; o texto final sai da Q3 e passa por revisão de texto.
- **A11** (HND A5). A spec declara que a segunda metade do GAP-150 ("condicionar recomendação a
  limiar medido") não fecha nesta change.

## Cenários negativos

- **N1.** Resposta sem o campo de estimativa: tela renderiza como hoje, sem aviso e sem erro.
- **N2.** Atleta sem treino com FC (duração total zero): estado vazio preservado.
- **N3.** Aviso repetido em várias superfícies na mesma tela: não polui (um aviso por bloco de zona).
- **N4.** Layout móvel: o aviso não quebra o bloco de barras.
- **N5.** Atleta de outro tenant ou token de treinador no endpoint do atleta: comportamento de
  autorização atual preservado.

## Métrica de sucesso

Do handoff (seção 3), medida depois do deploy: % de atletas em zona estimada com o aviso visível na
tela de progresso (alvo 100%); 0 tela do atleta exibindo zona estimada sem o aviso. Baseline: 9 de 10
atletas em zona estimada, nenhum aviso (2026-12-20). Leitura na `## Validação pós-deploy` do
`tasks.md`.

## Open Questions & Assumptions

Do handoff, seção 7. Nenhuma vira critério de aceite. Todas são do fundador.

- **Q1. Zumbi `add-zone-confidence-management`:** absorver a fatia mínima aqui e arquivar a zumbi, ou
  reanimá-la? Recomendação do CPO: absorver e arquivar; a zumbi tem 0/12 há cinco meses e o design
  dela parte de um modelo de confiança que ninguém mediu. Se a recomendação de reavaliação for
  desejada depois, nasce como change nova com escopo menor.
- **Q2. Trilha:** sobe de Fast (front-only) para Full (backend + front), mantendo o tamanho S?
  Recomendação do CPO: sim; A8 não se cumpre sem backend. A resposta escolhe também a opção do
  `design.md` (D1: onde o sinal sai; D2: qual regra define "estimada").
- **Q3. Texto do aviso:** voz do treinador ("seu treinador ainda não mediu seu limiar") ou neutro
  ("zona estimada")? Recomendação do CPO: voz do treinador, é o único que pode resolver.
- **Q4. Fora do DoR.** A proposta derivada (handoff, seção 8: sinal de limiar não medido na fila de
  atenção do treinador) vira candidata a Gate 3? É decisão de roadmap, não entra nesta change em
  nenhum caso, e o DoR não espera por ela.

Premissas:

- **P1:** ROI do handoff com a trilha corrigida ≈ 0,9 (impacto 3 × confiança 0,9 ÷ esforço 3); deixa
  de ser "o mais barato da onda", segue barato.
- **P2:** sem migration: o sinal deriva de colunas existentes (`fc_limiar`, `fc_maxima`,
  `modo_zonas_fc`).

## Riscos

- **R1.** O aviso pode ser lido como erro do produto. Mitigação: texto informativo, sem alarme, na voz
  do treinador se a Q3 confirmar.
- **R2.** Sinal errado: usar `fcMaxima.estimada` faz o atleta com FC máxima medida e limiar estimado
  não ver o aviso. Mitigação: D2 decidido na Q2 e cenário com esse caso.
- **R3.** Contrato do endpoint do atleta muda. Mitigação: campo aditivo; N1 cobre o front com resposta
  antiga.

## Rollback

Reverter o(s) PR(s). Sem migration; o campo novo da resposta é aditivo.
