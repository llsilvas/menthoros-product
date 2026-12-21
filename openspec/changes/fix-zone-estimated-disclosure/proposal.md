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
- 2026-12-21: revisão de produto. Critérios fundidos e renumerados A1-A8 (mapa em "Critérios de
  aceite"); A8 (sinal da mesma âncora da classificação) e R4 novos; cenários de modo MANUAL e de
  limiar medido com FC máxima ausente na spec; sinal de efeito na métrica; Q5 nova.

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
- Não cria superfície de tempo em zona no treino do dia (não existe hoje; ver A3).
- Não fecha a segunda metade do GAP-150 ("condicionar recomendação a limiar medido"; ver A5).
- Sinal de limiar não medido na fila de atenção do treinador (handoff, seção 8): candidata a Gate 3,
  fora desta change (Q4).

## Critérios de aceite

Numeração contínua desde a revisão de produto de 2026-12-21: os blocos A1-A4 (originais) e A7-A11
(do handoff) foram fundidos. A1 a A5 vêm do handoff HND-zone-estimada-20261220 (seção 4) e mantêm a
numeração de lá, marcada "(HND An)"; A6 a A8 são desta change. Mapa: antigos A1, A2 e A7 → A1;
A8 → A2; A9 → A3; A10 → A4; A11 → A5; antigo A3 → A6; antigo A4 → A7; A8 é novo.

- **A1** (HND A1). A tela do atleta que mostra zona (`ZonesBlock`) exibe o aviso de estimativa quando
  a âncora é estimada e não exibe nenhum aviso quando é medida. Verifica-se com um cenário com os dois
  dados.
- **A2** (HND A2). O aviso é alimentado por dado que o atleta consegue ler: um cenário atravessa
  `GET /api/v1/atletas/me/metricas/zonas` com token de `ATLETA` e comprova que a estimativa chega na
  resposta que a tela consome (ou no endpoint do atleta escolhido na Q2, nomeado na spec).
- **A3** (HND A3). Onde não há tempo em zona (`duracaoTotalSegundos = 0`), o aviso não ocupa o lugar do
  estado vazio (N2). "Treino do dia" não entra: a spec declara que esta change não cria superfície de
  zona nele.
- **A4** (HND A4). O aviso diz o que fazer (voz do treinador: "seu treinador ainda não mediu seu
  limiar") ou a spec declara que é só informativo; o texto final sai da Q3 (e da Q5) e passa por
  revisão de texto.
- **A5** (HND A5). A spec declara que a segunda metade do GAP-150 ("condicionar recomendação a
  limiar medido") não fecha nesta change.
- **A6.** O adaptador do atleta propaga o sinal sem alterar os valores de zona.
- **A7.** Teste cobre os dois casos (estimada e medida) e a ausência do campo (resposta antiga) não
  quebra a tela.
- **A8.** O sinal de estimativa deriva da **mesma âncora** que classificou o tempo em zona por etapa
  (`zonaTreinoService.identificarZonaFC(etapa.getFcMedia(), atleta)`, `AtletaProgressServiceImpl.java:124`):
  com limiar nulo, a âncora é `0.85 × FC máxima` (`AncorasZonas.java:83-85`, `fcLimiarEstimada`) e o
  sinal é "estimada". Um teste do serviço compara, para o mesmo atleta, a âncora usada na
  classificação e a que gerou o sinal (cenários na spec: FC máxima medida com limiar ausente; limiar
  medido com FC máxima ausente; modo MANUAL, se a Q2 escolher D2 opção 3). Ver R4.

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

*Acrescentado na revisão de produto de 2026-12-21:* "100% com aviso" vale por construção depois do
deploy (o aviso é derivado do mesmo dado que define "estimada"), então mede a entrega, não o efeito.
Sinal de efeito, lido junto: **testes de limiar registrados depois do deploy** — atletas com
`data_ultimo_teste_fc` posterior à data do deploy em `main`. Baseline: 1 de 10 atletas com
`data_ultimo_teste_fc` (2026-12-20). Sem alvo fixado nesta change: o aviso não cria fluxo de medição
(fora de escopo) e o efeito depende do treinador saber que o atleta viu o aviso (Q5); a leitura
registra a tendência.

## Open Questions & Assumptions

Do handoff, seção 7. Nenhuma vira critério de aceite. Todas são do fundador.

- **Q1. Zumbi `add-zone-confidence-management`:** absorver a fatia mínima aqui e arquivar a zumbi, ou
  reanimá-la? Recomendação do CPO: absorver e arquivar; a zumbi tem 0/12 há cinco meses e o design
  dela parte de um modelo de confiança que ninguém mediu. Se a recomendação de reavaliação for
  desejada depois, nasce como change nova com escopo menor.
- **Q2. Trilha:** sobe de Fast (front-only) para Full (backend + front), mantendo o tamanho S?
  Recomendação do CPO: sim; A2 não se cumpre sem backend. A resposta escolhe também a opção do
  `design.md` (D1: onde o sinal sai; D2: qual regra define "estimada").
- **Q3. Texto do aviso:** voz do treinador ("seu treinador ainda não mediu seu limiar") ou neutro
  ("zona estimada")? Recomendação do CPO: voz do treinador, é o único que pode resolver.
- **Q4. Fora do DoR.** A proposta derivada (handoff, seção 8: sinal de limiar não medido na fila de
  atenção do treinador) vira candidata a Gate 3? É decisão de roadmap, não entra nesta change em
  nenhum caso, e o DoR não espera por ela.
- **Q5. Aviso em voz do treinador sem sinal ao treinador** (acrescentada na revisão de produto de
  2026-12-21): o critério A4 aceita "voz do treinador" ou "informativo", mas o aviso fica sem dono —
  o treinador não sabe que o atleta viu o aviso, porque o sinal na fila de atenção é a seção 8 do
  handoff, fora desta change (Q4). Aviso em voz do treinador ("seu treinador ainda não mediu seu
  limiar") sem nenhum sinal ao treinador é aceitável, ou o texto fica neutro ("zona estimada") até o
  sinal ao treinador existir? Decide junto com a Q3.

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
- **R4.** (acrescentado na revisão de produto de 2026-12-21) Sinal e classificação divergem: a opção A
  do `design.md` calcula o sinal com `AncorasZonas.de(atleta, null)`, enquanto o tempo em zona é
  classificado por `identificarZonaFC(etapa.getFcMedia(), atleta)` (`AtletaProgressServiceImpl.java:124`),
  que lê as zonas do próprio `Atleta`. Se os dois caminhos resolverem limiar, FC máxima ou modo de
  forma diferente, o atleta vê aviso sobre uma âncora que não foi a usada no tempo em zona (ou não vê
  quando deveria). Mitigação: A8 e o teste do serviço que compara as duas âncoras para o mesmo atleta.

## Rollback

Reverter o(s) PR(s). Sem migration; o campo novo da resposta é aditivo.
