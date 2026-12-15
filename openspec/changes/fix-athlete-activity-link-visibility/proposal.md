# Proposal: fix-athlete-activity-link-visibility

**Tamanho:** S · **Trilha:** Full (backend + front; leitura do vínculo atividade↔planejado para o
atleta)
**Iniciativa:** INI-04 — predicado único de visibilidade e publicação ao atleta
**Gaps:** GAP-159 (P2 · CONFIRMED · FRAGMENTED · HIGH · TWO_ROUTES)
**Evidências:** EV-20261205-256, EV-20261205-257, EV-20261205-342
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente.
- **Decisão pendente do fundador (P-01):** o atleta apenas **vê** o vínculo (opção A, recomendada,
  escopo desta proposta) ou vê e **contesta** (opção B, que exige endpoint de escrita e fila do coach —
  outra classe de change). Sem a decisão, a change fica em rascunho.
- Backend conferido em `develop` `18a7ea65`.

## Problema

O atleta não vê o vínculo entre a atividade importada e o treino planejado, e não tem como corrigi-lo.

- Nenhum DTO de leitura do atleta expõe o vínculo atividade↔planejado.
- Os endpoints de `/api/v1/reconciliation` são restritos a `hasAnyRole('TECNICO', 'ADMIN')` (ex.:
  `ManualReconciliationController.java:63,86,120,151`) e não aceitam `ATLETA`.
- Medido: **46 de 48** treinos realizados sem `treino_planejado_id`.

Consequência (E8): a aderência errada aparece sem explicação e sem remédio para quem executou o
treino.

## Escopo (opção A)

- Exibir na tela da atividade do atleta o estado do vínculo (vinculado / não vinculado) e o treino
  planejado correspondente quando houver.
- Leitura apenas: nenhum endpoint novo de escrita, nenhuma mudança de papel.

## Fora de escopo

- Contestação/correção pelo atleta (opção B).
- Alterar os endpoints de conciliação existentes ou afrouxar `hasAnyRole`.
- Alterar a regra de conciliação ou fazer backfill dos 46.

## Critérios de aceite

- **A1.** Atividade vinculada mostra o estado e o planejado correspondente.
- **A2.** Atividade sem vínculo mostra o estado "não vinculada" de forma explícita.
- **A3.** Nenhum endpoint novo de escrita; os endpoints existentes mantêm `hasAnyRole` atual.
- **A4.** A resposta do atleta não expõe dado de outro atleta (tenant e atleta do principal).

## Cenários negativos

- **N1.** Atividade importada com vínculo apontando para planejado de outro atleta: nada é exposto.
- **N2.** Planejado removido: a atividade mostra "não vinculada", sem erro.
- **N3.** Atleta sem nenhuma atividade: tela vazia preservada.
- **N4.** Vínculo por decisão manual do coach: o atleta vê o vínculo manual como vinculado.

## Riscos

- **R1.** Exibir o vínculo pode gerar expectativa de correção que a opção A não entrega. Mitigação:
  texto sem promessa de edição; opção B é outra change.

## Rollback

Reverter o PR. Leitura somente.
