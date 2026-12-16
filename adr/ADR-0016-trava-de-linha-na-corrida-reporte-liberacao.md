# ADR 0016 - Trava de linha na corrida entre reporte e liberação, e sem texto livre em historicoLesoes

## Status
Aceito

## Data
2026-12-16

## Decisores
Founder (Leandro), no grilling da revisão Full de `add-injury-clearance-flow`

## Contexto

O reporte do atleta e a liberação do treinador escrevem o mesmo atleta. O `AtletaServiceImpl` lê, altera e
salva sem `@Version`, então um reporte gravado no mesmo instante de uma liberação pode ser sobrescrito, e o
atleta fica liberado sem o treinador saber. O design chegou a aceitar a corrida como atalho a revisar no
piloto. Como é dado de saúde, o custo de errar não compensa esperar o piloto.

Na mesma revisão apareceu uma segunda cópia do texto da lesão: `AtletaServiceImpl` copia a descrição para
`historicoLesoes`, e o `deleteAtleta` só inativa o atleta, então o texto identificável sobrevive à
anonimização de `tb_injury_event`.

## Opções consideradas

Para a corrida:
1. Aceitar o atalho e revisar no piloto.
2. `@Version` em `tb_atleta`, com repetição em conflito.
3. Trava de linha (`SELECT ... FOR UPDATE`) só nos caminhos de reporte e de liberação.

Para a retenção do texto:
1. Anonimizar também `historicoLesoes`.
2. Parar de copiar o texto livre para `historicoLesoes`.
3. Manter e registrar como dívida de LGPD.

## Decisão

Corrida: opção 3. Os dois caminhos são novos e escrevem numa janela curta; a trava não afeta os outros
escritores de `tb_atleta`, o que o `@Version` faria. Um teste de concorrência cobre o caso.

Retenção: opção 2. `historicoLesoes` guarda só tipo e data. O texto livre fica em `tb_injury_event`, que
tem retenção e anonimização definidas.

## Consequências

### Positivas
- Um reporte não se perde sob liberação concorrente.
- Há uma única cópia do texto livre, com uma única regra de retenção.

### Negativas / Trade-offs
- A trava serializa reporte e liberação do mesmo atleta; o volume previsto é baixo.
- O histórico do atleta perde o texto livre; o treinador lê o texto no evento.

## Plano de revisão

Reavaliar se surgir outro escritor de `tb_atleta` que precise da mesma garantia, caso em que `@Version`
passa a valer a pena.

## Referências
- `openspec/changes/add-injury-clearance-flow/design.md`.
- ADR-0015 (liberação assimétrica).
