# Spec delta: design-system

## ADDED Requirements

### Requirement: Tokens do mapa de consistência

O sistema SHALL expor os tokens `consistency.done` (quatro degraus), `consistency.skip` e `consistency.rest`, e
o mapa SHALL consumi-los sem hex no componente. O uso de lime para treino feito é exceção restrita a este mapa.

#### Scenario: Contraste
- **WHEN** qualquer marca do mapa é desenhada sobre `elevation.card`
- **THEN** o contraste é de pelo menos 3:1

#### Scenario: Estado sem depender só da cor
- **WHEN** os seis estados são vistos em tons de cinza
- **THEN** Feito, Parcial, Não feito e Planejado se distinguem pela forma ou borda
- **AND** Pulo declarado e Descanso são identificados pelo nome no detalhe do dia ou no texto da semana

#### Scenario: Mesmos cortes em todas as telas
- **WHEN** um treino de 54 min e um de 55 min são mostrados
- **THEN** ficam em degraus diferentes, e os mesmos, nas três telas
