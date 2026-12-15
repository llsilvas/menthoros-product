# Proposal: fix-prova-treino-somente-leitura

**Tamanho:** S · **Trilha:** Full (backend + front; escrita recusada na API e affordance no card)
**Iniciativa:** Provas
**Decisões:** o treino `PROVA` é espelho do registro da Prova e só muda por ela (fundador, 2026-12-15)
**Origem:** leitura do fluxo da prova durante a revisão da task 0.5 de `add-reopened-plan-derived-views`

## Status

- Proposta em 2026-12-15. **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** DoR pendente.
- Backend e front conferidos em `develop` (backend `e98328ea`, front `8a5d89f`).
- Independe de `add-reopened-plan-derived-views`; não corrige a task 0.5 (volume alvo no fluxo da
  prova), que é outra regra.

## Problema

O treino `PROVA` é gerado e mantido como **espelho** do registro da Prova: `construirTreinoProva`
copia nome, distância, zona, ritmo e duração (`ProvaNoPlanoService.java:123-152`) e
`atualizarTreinoVinculado` reescreve esses campos a partir da Prova (`:274-319`). Mas o treino
planejado continua editável como qualquer sessão comum:

- `ApprovedWorkoutEditPolicy.avaliar` (`:43-55`) só olha status e data; não recusa `PROVA`.
- `TreinoPlanejadoServiceImpl.editarTreino` (`:125-198`) aceita PATCH de distância, ritmo, duração,
  descrição e data no treino `PROVA`, em plano `AGUARDANDO_REVISAO` e `APROVADO`.
- `excluirTreino` (`:211-...)` apaga o treino `PROVA` sem tocar no registro da Prova; em plano
  reaberto a exclusão é recusada, mas em `AGUARDANDO_REVISAO` não.
- No front, o card em plano `AGUARDANDO_REVISAO` oferece lápis para todo treino
  (`CurrentWeekPlan.tsx:295-297`) e o `TreinoCard` só consulta `editable` (`:151`); o DTO já traz
  `provaId`.

Resultado: o treinador edita o treino da prova, o espelho diverge da Prova, e a próxima alteração
da Prova sobrescreve a edição sem aviso. A data do treino também pode ser movida sem mover a Prova.

## Escopo

1. **Backend:** PATCH de treino e exclusão de treino recusam `PROVA` vinculado em qualquer status
   de plano (422), com mensagem que aponta o cadastro da Prova. Nada é alterado parcialmente.
2. **Backend:** `EditRejection` ganha `PROVA_VINCULADA`, para `editable=false` no plano aprovado
   (mesma autoridade para o lápis do front).
3. **Front:** card de treino `PROVA` não oferece lápis, edição de data nem exclusão; mostra o
   motivo e o caminho para a tela de Provas do atleta.
4. **Garantia do espelho:** toda mudança de data, distância, nome ou ritmo passa por
   `ProvaServiceImpl.atualizarProva` / remoção e reinserção da prova; os testes cobrem o espelho
   após cada uma.

## Fora de escopo

- Volume alvo (`volumeAlvoKm`) no fluxo da prova — task 0.5 de `add-reopened-plan-derived-views`.
- Editar a Prova pelo perfil do atleta ou pelo plano; a tela canônica continua a de Provas.
- Impedir o treinador de criar treino manual com tipo `PROVA`.
- Reabertura de revisão já existente no fluxo da prova.

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `P1` | **Given** treino `PROVA` vinculado em qualquer status de plano, **When** o coach faz PATCH de distância, ritmo, descrição ou data, **Then** recebe 422 e o treino e o volume ficam inalterados | teste de service |
| `P2` | **Given** treino `PROVA` vinculado em plano `AGUARDANDO_REVISAO`, **When** o coach exclui o treino, **Then** recebe 422 e a Prova e o treino permanecem | teste de service |
| `P3` | **Given** plano `APROVADO` com treino `PROVA`, **When** o coach lista o plano, **Then** o treino vem com `editable=false` e `editRejection=PROVA_VINCULADA` | teste de service |
| `P4` | **Given** o card do treino `PROVA` em `AGUARDANDO_REVISAO` ou `APROVADO`, **Then** não há lápis, edição de data nem exclusão, e aparece o caminho para a Prova | teste de componente |
| `P5` | **Given** Prova com data, distância, nome ou ritmo alterados, **When** a alteração é salva, **Then** o treino vinculado reflete exatamente a Prova e o volume planejado é recalculado | teste de service |
| `P6` | **Given** tentativa de PATCH ou exclusão de treino comum, **Then** o comportamento atual permanece | suítes verdes |

## Riscos

| Risco | Mitigação |
|---|---|
| Treinador precisa corrigir a prova no dia e não acha o caminho | Card aponta a tela de Provas; mensagem do 422 nomeia a ação |
| Teste existente que edita `PROVA` em plano em revisão quebra | Revisar casos; a regra nova é intencional e o teste deve afirmar a recusa |
| Outro caminho escreve `PROVA` (criação manual, importação) | Guarda no service cobre PATCH e exclusão; criação manual fica fora de escopo e documentada |

## Rollback

Reverter o PR. Nenhuma migration; o valor novo de `EditRejection` é aditivo no contrato.
