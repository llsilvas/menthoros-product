# Spec delta: athlete-zones-disclosure

> Capability: o atleta sabe quando a zona de FC que está lendo foi estimada. O valor exibido não muda.
>
> **Gap:** GAP-150. **Change:** `fix-zone-estimated-disclosure`. Refinada com
> HND-zone-estimada-20261220. "Zona estimada" segue a regra decidida na Q2 em 2026-12-21
> (HND-decisoes-onda-atleta-20261221): `fcLimiarEstimada` (`fc_limiar` nulo) **e**
> `modo_zonas_fc != MANUAL`. Modo MANUAL conta como medido.
> IDs de critério renumerados na revisão de produto de 2026-12-21 (mapa no `proposal.md`).

## Requirement: Zona estimada é declarada ao atleta

A tela do atleta que exibe zona de FC (`ZonesBlock`, na página de progresso) DEVE mostrar o aviso de
estimativa quando a zona do atleta for estimada, e NÃO DEVE mostrar aviso quando for medida.

#### Scenario: A1 — estimada
- **Given** um atleta com zona estimada e tempo em zona no período
- **When** a tela de progresso do atleta é renderizada
- **Then** o aviso de zona estimada aparece no bloco de zona

#### Scenario: A1 — medida
- **Given** um atleta com zona medida e tempo em zona no período
- **When** a tela é renderizada
- **Then** nenhum aviso é exibido

#### Scenario: R2 / A8 — FC máxima medida, limiar ausente
- **Given** um atleta com `fc_maxima` gravada e `fc_limiar` ausente, em modo LIMIAR
- **When** a tela é renderizada
- **Then** o aviso aparece (a zona é calculada sobre o limiar estimado, `0.85 × FC máxima`)

#### Scenario: A8 — limiar medido, FC máxima ausente
- **Given** um atleta com `fc_limiar` gravado e `fc_maxima` ausente, em modo LIMIAR
- **When** a tela é renderizada
- **Then** nenhum aviso é exibido (a âncora da zona é o limiar medido, mesmo com
  `fcMaxima.estimada = true`)

#### Scenario: A8 — modo MANUAL conta como medido (Q2)
- **Given** um atleta com `modo_zonas_fc = MANUAL` e `fc_limiar` ausente
- **When** a tela é renderizada
- **Then** nenhum aviso é exibido (as faixas são do treinador)

#### Scenario: N1 / A7 — resposta sem o campo
- **Given** uma resposta antiga sem o campo de estimativa
- **When** a tela é renderizada
- **Then** a tela funciona como hoje, sem aviso e sem erro

## Requirement: O sinal deriva da âncora que classificou o tempo em zona

O sinal de estimativa DEVE ser calculado sobre a mesma âncora que classificou o tempo em zona por
etapa (`identificarZonaFC(etapa.getFcMedia(), atleta)`, `AtletaProgressServiceImpl.java:124`). Com
limiar nulo essa âncora é `0.85 × FC máxima` (`AncorasZonas.java:83-85`, `fcLimiarEstimada`) e o
sinal é "estimada" (A8, R4).

#### Scenario: A8 — mesma âncora
- **Given** um atleta em cada combinação dos cenários acima (limiar ausente com FC máxima medida;
  limiar medido com FC máxima ausente; modo MANUAL com limiar ausente)
- **When** o serviço calcula a distribuição de zonas e o sinal
- **Then** a âncora de FC usada para classificar as etapas é a mesma que determinou o sinal

## Requirement: O sinal chega pelo endpoint do atleta

A estimativa DEVE estar na resposta que a tela do atleta consome, legível com token de `ATLETA`:
`GET /api/v1/atletas/me/metricas/zonas`, como campo aditivo da resposta (Q2, `design.md` D1 opção A). O endpoint do
treinador (`/api/v1/coach/atletas/{atletaId}/zonas`) não serve de fonte.

#### Scenario: A2 — ponta a ponta
- **Given** um atleta autenticado com zona estimada
- **When** chama o endpoint de zonas do atleta
- **Then** a resposta traz o sinal de estimativa (`zonesEstimated: boolean`, nome do `design.md` D1 (renomeado de `zonaEstimada` na implementação, 2026-12-21: identificador novo em inglês pela ADR-0007 do backend)
  opção A, o mesmo no DTO do backend e no tipo do front) junto de z1..z5 e `duracaoTotalSegundos`
- **And** a tela que consome essa resposta exibe o aviso

#### Scenario: N5 — autorização preservada
- **Given** um token sem `ATLETA`
- **When** chama o endpoint de zonas do atleta
- **Then** a resposta de autorização é a de hoje

## Requirement: Os valores de zona não são alterados

A propagação do sinalizador NÃO DEVE alterar os valores `z1`..`z5` nem `duracaoTotalSegundos`.

#### Scenario: A6 — valores preservados
- **Given** uma resposta com `z1`..`z5` e zona estimada
- **When** o adaptador converte para o modelo da tela
- **Then** os valores são idênticos aos de antes do sinalizador

#### Scenario: N2 / A3 — estado vazio
- **Given** `duracaoTotalSegundos = 0`
- **When** a tela é renderizada
- **Then** o estado vazio é preservado e o aviso não substitui o estado vazio

## Requirement: Texto e limites do aviso

O aviso DEVE ser na voz do treinador, texto base "seu treinador ainda não mediu seu limiar" (Q3,
HND-decisoes-onda-atleta-20261221, seção 5); a revisão de texto pode ajustar a redação sem trocar a
voz. O aviso NÃO depende de sinal ao treinador (Q5; o sinal na fila é a derivada D2, candidata a
Gate 3, fora desta change) (A4). Esta change NÃO cria superfície
de tempo em zona no treino do dia (A3), NÃO cria status de confiança nem recomendação de teste, e NÃO
fecha a segunda metade do GAP-150, "condicionar recomendação a limiar medido" (A5).

#### Scenario: A4 — texto revisado
- **Given** a zona estimada
- **When** o aviso é exibido
- **Then** o texto é na voz do treinador, a partir de "seu treinador ainda não mediu seu limiar", um
  aviso por bloco de zona (N3). Redação final (fundador, 2026-12-21, R8): "Seu treinador ainda não
  registrou seu limiar: estas zonas são uma estimativa." — o sinal prova registro, não medição
