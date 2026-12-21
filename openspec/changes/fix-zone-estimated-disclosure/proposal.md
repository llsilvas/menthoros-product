# Proposal: fix-zone-estimated-disclosure

**Tamanho:** S · **Trilha:** Full (Q2 decidida em 2026-12-21: backend + front, sem migration;
declarada Fast em 2026-12-14 como front-only, premissa refutada no refine). Ver `design.md`.
**Iniciativa:** INI-12
**Gaps:** GAP-150
**Decisões:** 2026-12-21, fundador: dispensada a passada cruzada do Codex no DoR desta change (conta sem cota); o DoR vale pelo `spec-reviewer` (READY).
**Evidências:** EV-20261205-292, EV-20261205-246, EV-20261205-291, EV-20261205-327, EV-20261205-328,
HND-zone-estimada-20261220 (adendo do CPO de 2026-12-20,
`menthoros-brain/10-Product/Engineering Handoffs/INI-12/HND-zone-estimada-20261220.md`),
HND-decisoes-onda-atleta-20261221
INI-12 = confiabilidade da inteligência esportiva. GAP-150 = P1 · CONFIRMED · FRAGMENTED · HIGH ·
TWO_ROUTES.
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR READY em 2026-12-21 (spec-reviewer; Codex dispensado pelo fundador); init em 2026-12-21.
- Zumbi `add-zone-confidence-management` (0/12, parada desde 01/07) no mesmo tema: Q1 decidida em
  2026-12-21 — esta change absorve a fatia mínima (task 2.1 da zumbi, "detectar zonas estimadas por
  fallback", restrita ao limiar ausente e levada ao atleta) e a zumbi é arquivada (task 0.5).
- Front conferido em `develop` `8a5d89f6`.
- 2026-12-20: refinada com o handoff HND-zone-estimada-20261220 (seções 2, 4 e 7); linhas
  reconferidas em backend develop `4596100` e front develop `afeb5d7`. O tamanho continua S; a trilha
  fica pendente da Q2 (ver "Problema" e `design.md`).
- 2026-12-21: revisão de produto. Critérios fundidos e renumerados A1-A8 (mapa em "Critérios de
  aceite"); A8 (sinal da mesma âncora da classificação) e R4 novos; cenários de modo MANUAL e de
  limiar medido com FC máxima ausente na spec; sinal de efeito na métrica; Q5 nova.
- 2026-12-21: Open Questions do fundador decididas (Q1 a Q5, HND-decisoes-onda-atleta-20261221,
  seção 5) e levadas aos critérios, à spec e às tasks. Trilha Full · S. Pre-mortem da trilha Full
  rodado (Codex, 2026-12-21; ver "Riscos"). Aguarda o DoR (`/menthoros-workflow:implement init`);
  `IMPLEMENTATION_AUTHORIZATION` continua `NOT_GRANTED`.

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
false`. Em modo MANUAL as faixas são do treinador. Regra decidida na Q2 (2026-12-21; `design.md`,
D2 opção 3): zona estimada = `fcLimiarEstimada` **e** `modo_zonas_fc != MANUAL`.

*Correção do refine de 2026-12-20:* a versão anterior incluía "o treino do dia quando mostra tempo em
zona". Essa superfície não existe: nenhum componente de `src/features/athlete` lê `tempoEmZonas`
(`TreinoRealizadoOutputDto.java:180`); ele só é renderizado no front do treinador
(`ExecucaoZonas.tsx`, usado por `ExecucaoTreinoDialog.tsx:62`). A única tela do atleta com zona é o
bloco de progresso (`AthleteProgressPage.tsx:147`).

O `ProfileHeader.tsx:82` já usa a linguagem "⚠ intensidade estimada" em outro contexto (perfil de
treino, front do treinador); o padrão visual existe e pode ser reusado.

## Escopo

- Levar ao atleta, por campo aditivo em `GET /api/v1/atletas/me/metricas/zonas` (`design.md`, D1
  opção A), a informação de que a âncora da zona é estimada: `fcLimiarEstimada` (limiar nulo ⇒
  `0.85 × FC máxima`) e `modo_zonas_fc != MANUAL` (Q2).
- Exibir o aviso no `ZonesBlock` (bloco de progresso), única tela do atleta com zona.
- Quando a zona for medida (limiar gravado, ou modo MANUAL, que conta como medido), nada é exibido.
- O texto do aviso é na voz do treinador, texto base "seu treinador ainda não mediu seu limiar"
  (Q3; HND-decisoes-onda-atleta-20261221, seção 5).

## Fora de escopo

- Não altera cálculo de zona nem de limiar.
- Não cria limiar medido nem fluxo de medição.
- Não cria status de confiança, vencimento nem recomendação de teste (escopo da zumbi; handoff,
  seção 6).
- Não mexe nas telas do treinador.
- Não revive a `add-zone-confidence-management` (Q1: absorvida a fatia mínima, zumbi arquivada).
  Status de confiança, vencimento, incoerência com histórico e recomendação de reteste (tasks 1.x,
  2.2-2.4 e 3.x da zumbi) não são absorvidos: se voltarem, nascem como change nova e menor.
- Não cria superfície de tempo em zona no treino do dia (não existe hoje; ver A3).
- Não fecha a segunda metade do GAP-150 ("condicionar recomendação a limiar medido"; ver A5).
- Sinal de limiar não medido na fila de atenção do treinador (handoff, seção 8): derivada **D2** do
  HND-decisoes-onda-atleta-20261221 (seção 10, T2), candidata a Gate 3, sem change aberta (Q4).

## Critérios de aceite

Numeração contínua desde a revisão de produto de 2026-12-21: os blocos A1-A4 (originais) e A7-A11
(do handoff) foram fundidos. A1 a A5 vêm do handoff HND-zone-estimada-20261220 (seção 4) e mantêm a
numeração de lá, marcada "(HND An)"; A6 a A8 são desta change. Mapa: antigos A1, A2 e A7 → A1;
A8 → A2; A9 → A3; A10 → A4; A11 → A5; antigo A3 → A6; antigo A4 → A7; A8 é novo.

- **A1** (HND A1). A tela do atleta que mostra zona (`ZonesBlock`) exibe o aviso de estimativa quando
  a âncora é estimada e não exibe nenhum aviso quando é medida. Estimada = `fcLimiarEstimada`
  (`AncorasZonas.java:83-85`, `fcLimiar == null`) **e** `modo_zonas_fc != MANUAL`; medida = limiar
  gravado ou modo MANUAL (Q2). `fcLimiarEstimada()` sozinho não olha o modo: o cálculo do sinal
  combina os dois, como já fazem `ZonaTreinoService.java:113` e `:133`. Verifica-se com um cenário
  com os dois dados.
- **A2** (HND A2). O aviso é alimentado por dado que o atleta consegue ler: um cenário atravessa
  `GET /api/v1/atletas/me/metricas/zonas` com token de `ATLETA` e comprova que a estimativa chega na
  resposta que a tela consome, como campo aditivo de `ZonaDistribuicaoDto` (`design.md`, D1 opção A).
- **A3** (HND A3). Onde não há tempo em zona (`duracaoTotalSegundos = 0`), o aviso não ocupa o lugar do
  estado vazio (N2). "Treino do dia" não entra: a spec declara que esta change não cria superfície de
  zona nele.
- **A4** (HND A4). O aviso é na voz do treinador (Q3), texto base "seu treinador ainda não mediu seu
  limiar" (HND-decisoes-onda-atleta-20261221, seção 5); a revisão de texto pode ajustar a redação sem
  trocar a voz. O aviso vai ao ar sem sinal correspondente ao treinador (Q5: aceitável; o sinal na
  fila é a derivada D2, fora desta change).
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
  medido com FC máxima ausente; modo MANUAL com limiar ausente, sem aviso). Ver R4.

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

Do handoff, seção 7. Todas são do fundador; decididas em 2026-12-21 (HND-decisoes-onda-atleta-20261221,
seção 5) e levadas aos critérios A1, A2, A4, A8, à spec e às tasks.

- **Q1. Zumbi `add-zone-confidence-management`:** absorver a fatia mínima aqui e arquivar a zumbi, ou
  reanimá-la? Recomendação do CPO: absorver e arquivar; a zumbi tem 0/12 há cinco meses e o design
  dela parte de um modelo de confiança que ninguém mediu. Se a recomendação de reavaliação for
  desejada depois, nasce como change nova com escopo menor.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** absorver a fatia mínima e
  arquivar a zumbi `add-zone-confidence-management`. Fatia absorvida: a task 2.1 da zumbi ("detectar
  zonas estimadas por fallback"), restrita ao fallback do limiar de FC e exposta ao atleta. O
  arquivamento da zumbi é a task 0.5 do `tasks.md`.
- **Q2. Trilha:** sobe de Fast (front-only) para Full (backend + front), mantendo o tamanho S?
  Recomendação do CPO: sim; A2 não se cumpre sem backend. A resposta escolhe também a opção do
  `design.md` (D1: onde o sinal sai; D2: qual regra define "estimada").
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** trilha Full · S, sinal =
  `fcLimiarEstimada`, modo MANUAL conta como medido. No código, `AncorasZonas.fcLimiarEstimada()`
  (`:83-85`) é só `fcLimiar == null` e não olha o modo; o aviso exige `fcLimiarEstimada` **e**
  `modo_zonas_fc != MANUAL` (mesma leitura de modo de `ZonaTreinoService.java:113` e `:133`; a
  constraint `ck_atleta_zonas_manuais_fc` de `V108` garante faixas quando o modo é MANUAL). Equivale à
  D2 opção 3 do `design.md`. D1: opção A (campo aditivo no endpoint do atleta), a recomendação do CPO
  no `design.md` confirmada com as demais e a única compatível com o tamanho S.
- **Q3. Texto do aviso:** voz do treinador ("seu treinador ainda não mediu seu limiar") ou neutro
  ("zona estimada")? Recomendação do CPO: voz do treinador, é o único que pode resolver.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** texto na voz do
  treinador; texto base "seu treinador ainda não mediu seu limiar" (handoff, seção 5).
- **Q4. Fora do DoR.** A proposta derivada (handoff, seção 8: sinal de limiar não medido na fila de
  atenção do treinador) vira candidata a Gate 3? É decisão de roadmap, não entra nesta change em
  nenhum caso, e o DoR não espera por ela.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** derivada D2 (seção 10,
  T2) registrada como candidata a Gate 3, sem change aberta.
- **Q5. Aviso em voz do treinador sem sinal ao treinador** (acrescentada na revisão de produto de
  2026-12-21): o critério A4 aceita "voz do treinador" ou "informativo", mas o aviso fica sem dono —
  o treinador não sabe que o atleta viu o aviso, porque o sinal na fila de atenção é a seção 8 do
  handoff, fora desta change (Q4). Aviso em voz do treinador ("seu treinador ainda não mediu seu
  limiar") sem nenhum sinal ao treinador é aceitável, ou o texto fica neutro ("zona estimada") até o
  sinal ao treinador existir? Decide junto com a Q3.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** aceitável o aviso sem
  sinal ao treinador; o aviso não espera a derivada D2.

Premissas:

- **P1:** ROI do handoff com a trilha corrigida ≈ 0,9 (impacto 3 × confiança 0,9 ÷ esforço 3); deixa
  de ser "o mais barato da onda", segue barato.
- **P2:** sem migration: o sinal deriva de colunas existentes (`fc_limiar`, `fc_maxima`,
  `modo_zonas_fc`).

## Riscos

- **R1.** O aviso pode ser lido como erro do produto. Mitigação: texto informativo, sem alarme, na voz
  do treinador (Q3 decidida).
- **R2.** Sinal errado: usar `fcMaxima.estimada` faz o atleta com FC máxima medida e limiar estimado
  não ver o aviso. Mitigação: regra decidida na Q2 (`fcLimiarEstimada` e modo != MANUAL) e cenário
  com esse caso.
- **R3.** Contrato do endpoint do atleta muda. Mitigação: campo aditivo; N1 cobre o front com resposta
  antiga.
- **R4.** (acrescentado na revisão de produto de 2026-12-21) Sinal e classificação divergem: a opção A
  do `design.md` calcula o sinal com `AncorasZonas.de(atleta, null)`, enquanto o tempo em zona é
  classificado por `identificarZonaFC(etapa.getFcMedia(), atleta)` (`AtletaProgressServiceImpl.java:124`),
  que lê as zonas do próprio `Atleta`. Se os dois caminhos resolverem limiar, FC máxima ou modo de
  forma diferente, o atleta vê aviso sobre uma âncora que não foi a usada no tempo em zona (ou não vê
  quando deveria). Mitigação: A8 e o teste do serviço que compara as duas âncoras para o mesmo atleta.

Pre-mortem da trilha Full (fonte: pre-mortem Codex 2026-12-21). Os cinco achados foram conferidos no
código; o Codex confirmou que hoje os dois caminhos de âncora (`AncorasZonas` e `AthleteZones.de`)
são equivalentes, então R4 é risco de deriva futura, não divergência atual.

- **R5.** A8 verde sem testar a classificação real: o teste atual do serviço mocka
  `zonaTreinoService.identificarZonaFC` (`AtletaProgressServiceImplTest.java:195-196`), o que
  comprovaria só o booleano. Mitigação: o teste de A8 (task 1.1) usa o `ZonaTreinoService` real,
  incluindo limiar e FC máxima ausentes ao mesmo tempo.
- **R6.** Contrato divergente escondido por mocks: o teste da página mocka o hook
  (`AthleteProgressPage.test.tsx:14`) e o E2E serve JSON sem o sinal (`tests/e2e/athlete/progress.spec.ts:38`);
  backend e front podem concordar só com os próprios mocks. Mitigação: o nome do campo é fixado na
  spec delta pelo DTO do backend, o E2E ganha a variante com o sinal, e a task 5.0 confere endpoint
  real → tela no ambiente de testes antes da promoção a `main`.
- **R7.** Deploy parcial ou rollback do backend retira o aviso em silêncio: N1 faz a tela sem o campo
  renderizar sem aviso, o que também mascara backend antigo com front novo. Mitigação: backend
  publicado antes do front; a leitura 5.1 confere o campo na resposta de produção.
- **R8.** O texto afirma mais do que o dado prova: `fcLimiarEstimada()` (`AncorasZonas.java:83-85`) só
  diz que o limiar não está gravado, não que o treinador não mediu. Mitigação: a revisão de texto de
  A4 pode trocar "mediu" por "registrou" mantendo a voz do treinador (ajuste de redação, não de voz).
- **R9.** Denominador da métrica: com `duracaoTotalSegundos = 0` a leitura vira `null`
  (`zonesAdapter.ts:17`) e o aviso não aparece, por A3; um atleta estimado sem tempo em zona contaria
  como "sem aviso". Mitigação: a leitura 5.1 restringe o denominador a atletas estimados com tempo em
  zona no período e separa a contagem (cobertura) das capturas de tela (amostra).

## Rollback

Reverter o(s) PR(s). Sem migration; o campo novo da resposta é aditivo.
