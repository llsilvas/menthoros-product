# Proposal: fix-zone-estimated-disclosure

**Tamanho:** S · **Trilha:** Fast (front-only; o dado já existe na API; sem contrato novo, sem
migration)
**Iniciativa:** INI-12
**Gaps:** GAP-150 (P1 · CONFIRMED · FRAGMENTED · HIGH · TWO_ROUTES)
**Evidências:** EV-20261205-292, EV-20261205-246, EV-20261205-291, EV-20261205-327, EV-20261205-328
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente.
- **Decisão pendente do fundador:** existe a change zumbi `add-zone-confidence-management` (0/12,
  parada desde 01/07) no mesmo tema. Esta proposta é a fatia mínima (exibir o que já existe).
  Absorver a fatia aqui e arquivar a zumbi, ou reanimar a zumbi? Sem decisão, esta change fica em
  rascunho.
- Front conferido em `develop` `8a5d89f6`.

## Problema

A zona de FC é estimada em 9 de 10 atletas: 10 de 10 em modo LIMIAR e apenas 1 com limiar medido. No
único atleta com limiar medido, a zona estimada erra 14 bpm (8,5%) e reclassifica 88% do tempo de
etapa, sempre para a zona mais alta.

O sinalizador existe e não chega ao atleta:

- A API o expõe: `AthleteTrainingZonesOutputDto.java:70` (`boolean estimada`), e o tipo do front o
  conhece: `src/types/AthleteTrainingZones.ts:58` (`fcMaxima: { bpm: number; estimada: boolean }`).
- A superfície do atleta não o consome: `AthleteZones` (`src/types/AthleteProgress.ts:11-18`) tem só
  `z1`..`z5` e `duracaoTotalSegundos`, e `ZonesBlock.tsx` e `zonesAdapter.ts` não mencionam estimativa.
- O atleta vê tempo em zona sem saber que a âncora é populacional.

O `ProfileHeader.tsx:82` já usa a linguagem "⚠ intensidade estimada" em outro contexto (perfil de
treino); o padrão visual existe e pode ser reusado.

## Escopo

- Propagar `estimada` do DTO até as telas do atleta onde a zona aparece (progresso/zonas e o treino do
  dia quando mostra tempo em zona).
- Exibir o aviso de zona estimada com o mesmo padrão de linguagem já usado no perfil.
- Quando a zona for medida (limiar medido), nada é exibido.

## Fora de escopo

- Não altera cálculo de zona nem de limiar.
- Não cria limiar medido nem fluxo de medição.
- Não mexe nas telas do treinador.
- Não revive a `add-zone-confidence-management` por conta própria.

## Critérios de aceite

- **A1.** Com `fcMaxima.estimada = true`, a tela do atleta que mostra zona exibe o aviso de estimativa.
- **A2.** Com `fcMaxima.estimada = false`, nenhum aviso é exibido.
- **A3.** O adaptador do atleta propaga o booleano sem alterar os valores de zona.
- **A4.** Teste cobre os dois casos e a ausência do campo (resposta antiga) não quebra a tela.

## Cenários negativos

- **N1.** Resposta sem o campo `estimada`: tela renderiza como hoje, sem aviso e sem erro.
- **N2.** Atleta sem treino com FC (duração total zero): estado vazio preservado.
- **N3.** Aviso repetido em várias superfícies na mesma tela: não polui (um aviso por bloco de zona).
- **N4.** Layout móvel: o aviso não quebra o bloco de barras.

## Riscos

- **R1.** O aviso pode ser lido como erro do produto. Mitigação: texto informativo, sem alarme, e
  alinhado ao já usado em `ProfileHeader`.

## Rollback

Reverter o PR. Front-only.
