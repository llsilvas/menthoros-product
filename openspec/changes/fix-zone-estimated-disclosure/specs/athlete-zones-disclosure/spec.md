# Spec delta: athlete-zones-disclosure

> Capability: o atleta sabe quando a zona de FC que está lendo foi estimada. O valor exibido não muda.
>
> **Gap:** GAP-150. **Change:** `fix-zone-estimated-disclosure`. Refinada com
> HND-zone-estimada-20261220. "Zona estimada" segue a regra escolhida na Q2 (`design.md`, D2).

## Requirement: Zona estimada é declarada ao atleta

A tela do atleta que exibe zona de FC (`ZonesBlock`, na página de progresso) DEVE mostrar o aviso de
estimativa quando a zona do atleta for estimada, e NÃO DEVE mostrar aviso quando for medida.

#### Scenario: A1 / A7 — estimada
- **Given** um atleta com zona estimada e tempo em zona no período
- **When** a tela de progresso do atleta é renderizada
- **Then** o aviso de zona estimada aparece no bloco de zona

#### Scenario: A2 / A7 — medida
- **Given** um atleta com zona medida e tempo em zona no período
- **When** a tela é renderizada
- **Then** nenhum aviso é exibido

#### Scenario: R2 — FC máxima medida, limiar ausente
- **Given** um atleta com `fc_maxima` gravada e `fc_limiar` ausente, em modo LIMIAR
- **When** a tela é renderizada
- **Then** o aviso aparece (a zona é calculada sobre o limiar estimado)

#### Scenario: N1 — resposta sem o campo
- **Given** uma resposta antiga sem o campo de estimativa
- **When** a tela é renderizada
- **Then** a tela funciona como hoje, sem aviso e sem erro

## Requirement: O sinal chega pelo endpoint do atleta

A estimativa DEVE estar na resposta que a tela do atleta consome, legível com token de `ATLETA`:
`GET /api/v1/atletas/me/metricas/zonas` (ou o endpoint do atleta escolhido na Q2). O endpoint do
treinador (`/api/v1/coach/atletas/{atletaId}/zonas`) não serve de fonte.

#### Scenario: A8 — ponta a ponta
- **Given** um atleta autenticado com zona estimada
- **When** chama o endpoint de zonas do atleta
- **Then** a resposta traz o sinal de estimativa junto de z1..z5 e `duracaoTotalSegundos`
- **And** a tela que consome essa resposta exibe o aviso

#### Scenario: N5 — autorização preservada
- **Given** um token sem `ATLETA`
- **When** chama o endpoint de zonas do atleta
- **Then** a resposta de autorização é a de hoje

## Requirement: Os valores de zona não são alterados

A propagação do sinalizador NÃO DEVE alterar os valores `z1`..`z5` nem `duracaoTotalSegundos`.

#### Scenario: A3 — valores preservados
- **Given** uma resposta com `z1`..`z5` e zona estimada
- **When** o adaptador converte para o modelo da tela
- **Then** os valores são idênticos aos de antes do sinalizador

#### Scenario: N2 / A9 — estado vazio
- **Given** `duracaoTotalSegundos = 0`
- **When** a tela é renderizada
- **Then** o estado vazio é preservado e o aviso não substitui o estado vazio

## Requirement: Texto e limites do aviso

O aviso DEVE dizer o que fazer, na voz do treinador ("seu treinador ainda não mediu seu limiar"), ou
ser declarado só informativo; o texto final segue a Q3 (A10). Esta change NÃO cria superfície de tempo
em zona no treino do dia (A9), NÃO cria status de confiança nem recomendação de teste, e NÃO fecha a
segunda metade do GAP-150, "condicionar recomendação a limiar medido" (A11).

#### Scenario: A10 — texto revisado
- **Given** a zona estimada
- **When** o aviso é exibido
- **Then** o texto é o aprovado na Q3, um aviso por bloco de zona (N3)
