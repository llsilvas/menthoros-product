# CPO Weekly — 2026-12-07 — Retificação

**Data desta retificação:** 2026-12-07. **Autor:** Claude Code (dono técnico do R10, decisão
`R10-D18`). **Documento retificado:** [`2026-12-07.md`](2026-12-07.md), preservado sem alteração.

Este adendo não reavalia a semana nem substitui a auditoria. Ele registra que três números do
relatório original refletem um estado do repositório que já estava superado por commits locais
ainda não publicados, e informa os valores conferidos depois da reconciliação.

## Baseline do relatório original

O relatório foi gerado pelo Hermes sobre o `master` remoto do `menthoros-product` em `dd6e660c`
e publicado no commit `75f048a3` (2026-12-07 14:16 UTC). Naquele momento existiam quatro commits
só no clone local do workspace, feitos entre 2026-12-05 e 2026-12-07 e nunca empurrados:
`cf0c0c89`, `bca1270c`, `4fa86213` e `4beef6df`. O Hermes não tinha como vê-los. O relatório
está correto para a baseline que leu.

## Reconciliação posterior

Os dois lados foram integrados por merge, sem rebase, no commit
`f4a3213f4dfcf841c6acb8ab1a52b9e8b93cbc5f` (2026-12-07), publicado e conferido por
`git ls-remote`. Os cinco commits originais continuam no histórico. Não houve conflito: o lado
remoto só acrescentava o próprio relatório.

## O que muda

| Item do relatório original | Valor no original | Valor conferido em `f4a3213f` |
|---|---|---|
| Pastas ativas em `openspec/changes/` | 56 | 55 |
| `update-privacy-policy-injury-report` | ativa, 78% (7/9), "quase pronta" | arquivada em `changes/archive/2026-12/2026-12-05-update-privacy-policy-injury-report/`, 9/9, em produção desde 2026-12-05 |
| `update-privacy-policy-injury-report` na lista de órfãs | presente (0 menções no `SPRINTS.md`) | tem entrada própria em "Changes concluídas (fora de sprint)" |
| Órfãs | 20 | 19 (sai só a linha acima; as outras 19 não foram reconferidas) |
| `add-injury-clearance-flow` | 5% (1/19) | 2/19 — tasks 0.1 e 0.2 fechadas |
| "Novas (3)" no delta | inclui `update-privacy-policy-injury-report` | a change abriu e fechou na mesma janela |

Correções feitas junto com esta retificação (`R10-D17`): o cartão do Kanban de
`add-injury-clearance-flow` passou de 1/19 para 2/19, e a change ganhou linha própria no Radar do
`SPRINTS.md`, sem sprint nem prioridade atribuídos.

## O que não muda

O resumo executivo, a ação nº 1 (promoção do `gpt-6-luna`), os fantasmas, os zumbis e as
recomendações de governança não dependem dos números acima e não foram reavaliados.

## Limitações

- Só os itens da tabela foram conferidos. As demais linhas do relatório original (percentuais,
  datas de último commit, classificação de saúde das outras 53 changes) não foram reverificadas.
- A contagem de 19 órfãs é a do original menos uma; não é uma recontagem.
- Não foi pedida nova auditoria ao Hermes. A próxima rodada semanal já parte do `master`
  reconciliado.
