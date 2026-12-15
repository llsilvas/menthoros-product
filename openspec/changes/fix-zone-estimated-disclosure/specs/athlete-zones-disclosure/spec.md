# Spec delta: athlete-zones-disclosure

> Capability: o atleta sabe quando a zona de FC que está lendo foi estimada. O valor exibido não muda.
>
> **Gap:** GAP-150. **Change:** `fix-zone-estimated-disclosure`.

## Requirement: Zona estimada é declarada ao atleta

As telas do atleta que exibem zona de FC DEVEM mostrar o aviso de estimativa quando
`fcMaxima.estimada = true`, e NÃO DEVEM mostrar aviso quando for `false`.

#### Scenario: A1 — estimada
- **Given** a resposta de zonas com `fcMaxima.estimada = true`
- **When** a tela do atleta é renderizada
- **Then** o aviso de zona estimada aparece com o bloco de zona

#### Scenario: A2 — medida
- **Given** a resposta de zonas com `fcMaxima.estimada = false`
- **When** a tela é renderizada
- **Then** nenhum aviso é exibido

#### Scenario: N1 — resposta sem o campo
- **Given** uma resposta antiga sem `estimada`
- **When** a tela é renderizada
- **Then** a tela funciona como hoje, sem aviso e sem erro

## Requirement: Os valores de zona não são alterados

A propagação do sinalizador NÃO DEVE alterar os valores `z1`..`z5` nem `duracaoTotalSegundos`.

#### Scenario: A3 — valores preservados
- **Given** uma resposta com `z1`..`z5` e `estimada = true`
- **When** o adaptador converte para o modelo da tela
- **Then** os valores são idênticos aos de antes do sinalizador

#### Scenario: N2 — estado vazio
- **Given** `duracaoTotalSegundos = 0`
- **When** a tela é renderizada
- **Then** o estado vazio é preservado e o aviso não substitui o estado vazio
