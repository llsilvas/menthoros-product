# ADR 0015 - Liberação de lesão é assimétrica: o reporte vale na hora, só o treinador libera

## Status
Aceito

## Data
2026-12-16

## Decisores
Founder (Leandro), no grilling da revisão Full de `add-injury-clearance-flow`

## Contexto

Hoje o atleta não tem como avisar que se lesionou, e o treinador descobre pela queda de aderência. A
change `add-injury-clearance-flow` dá ao atleta dois gestos: reportar dor ou lesão, e dizer que está sem
dor. Os dois têm risco diferente. Errar ao proteger custa uma semana mais leve. Errar ao liberar pode
devolver carga cheia a um atleta ainda lesionado, e o dado é de saúde.

## Opções consideradas

1. Simétrica, com o treinador decidindo os dois gestos: o reporte espera aprovação antes de proteger.
2. Simétrica, com o atleta decidindo os dois: "sem dor" libera a carga sozinho.
3. Assimétrica: o reporte do atleta aplica a proteção na hora; "sem dor" ou "liberado pelo médico" só
   vira um pedido, e a liberação é do treinador.

## Decisão

Opção 3. O reporte de lesão aplica a regra de recuperação direto, sem veto do treinador, e o avisa na fila
de atenção. O pedido de liberação nunca altera a carga: entra na fila como `LIBERACAO_SOLICITADA` e o
treinador confirma ou mantém. O treinador pode liberar também sem pedido. A liberação exige a ciência dos
reportes pendentes do atleta (`409 LESAO_REPORTADA_NAO_VISTA`), com uma ciência por atleta cobrindo todos
os reportes em aberto.

## Consequências

### Positivas
- O pior desfecho (carga cheia para atleta lesionado) exige uma decisão humana do treinador.
- O treinador permanece no circuito, em linha com a persona primária do produto.

### Negativas / Trade-offs
- Um reporte falso ou exagerado reduz a carga do atleta até o treinador reagir; a ciência agrupada limita
  o custo de reportes repetidos, e não há limite de frequência por ora.
- O treinador ganha uma tarefa de fila: o tempo de resposta entra como métrica de sucesso.

## Plano de revisão

Reavaliar se o piloto mostrar reportes falsos frequentes, ou treinadores com pedidos parados além de 48 h.

## Referências
- `openspec/changes/add-injury-clearance-flow/`.
- ADR-0016 (corrida entre reporte e liberação).
