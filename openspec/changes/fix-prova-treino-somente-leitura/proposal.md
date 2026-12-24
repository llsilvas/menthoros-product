# Proposal: fix-prova-treino-somente-leitura

**Tamanho:** M · **Trilha:** Full (backend + front; escrita recusada na API, contrato de editabilidade e reenvio ao relógio)
**Iniciativa:** nenhuma — correção de comportamento na área de Provas, sem INI do g5
**Gaps:** nenhum
**Decisões:** o treino `PROVA` é espelho do registro da Prova e só muda por ela (fundador, 2026-12-15) · opção A: o treinador edita a Prova abrindo o `ProvasDialog` existente, sem tela nem campo novo (2026-12-24) · o reenvio ao relógio entra nesta change (2026-12-24)
**Evidências:** `HND-prova-treino-leitura-20261224`; leitura do fluxo da prova durante a revisão da task 0.5 de `add-reopened-plan-derived-views`

## Status

- Proposta em 2026-12-15; refeita em 2026-12-24 depois de DoR NOT READY.
- **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** DoR da versão nova pendente; passada do Codex pendente.
- Premissas conferidas em `develop`: backend `a58f08a`, front `21a39dc`.

## Problema

O treino `PROVA` é gerado e mantido como espelho da Prova (`ProvaNoPlanoService.java:123-152,274-312`),
mas é editável e excluível como qualquer sessão:

- `editarTreino` (`TreinoPlanejadoServiceImpl.java:125-193`) não olha `PROVA`.
- `excluirTreino` (`:197-235`) só recusa plano `APROVADO` e reaberto; apaga o treino `PROVA` em
  `AGUARDANDO_REVISAO` sem tocar na Prova.
- O front oferece lápis e lixeira na tela de revisão (`PlanoDetalhePanel.tsx:614-627`) e lápis na
  semana vigente do perfil (`CurrentWeekPlan.tsx:295-297`).
- O treinador não tem, no shell dele, onde editar a Prova: o painel do perfil é leitura + "Ciente" e
  o `ProvasDialog` só abre por `/atletas` e `/inicio`, rotas de ADMIN (`App.tsx:105-118`). Editar o
  treino é hoje o único contorno.
- Alterar a Prova em plano aprovado sem trocar a data reescreve o treino e não reenvia ao relógio
  (`atualizarTreinoVinculado` não publica evento).

Resultado: o espelho diverge da Prova, a próxima alteração da Prova sobrescreve a edição sem aviso,
e o relógio pode ficar com a versão antiga.

## Escopo

1. **Backend, recusa:** PATCH e exclusão de treino `PROVA` vinculado são recusados (422) em qualquer
   status de plano, sem alteração parcial.
2. **Backend, contrato:** `EditRejection.PROVA_VINCULADA`. O perfil do atleta passa a informá-la
   também em revisão; a lista de planos, em plano aprovado.
3. **Backend, relógio:** alterar a Prova em plano aprovado atualiza o treino e reenvia ao relógio.
4. **Front:** na revisão do plano e na semana vigente do perfil, o treino da prova não oferece editar
   nem excluir; oferece "Editar prova", que abre o `ProvasDialog` do atleta e recarrega a tela ao
   fechar. No diálogo de planos, o cadeado ganha o rótulo novo.

## Fora de escopo

- Volume alvo e volume planejado no fluxo da prova (task 0.5 de `add-reopened-plan-derived-views`).
- Impedir treino manual do tipo `PROVA`; `PROVA` sem vínculo segue a regra comum.
- Reabertura de revisão já existente no fluxo da prova.
- Focar a prova específica dentro do diálogo.
- Corrigir treinos `PROVA` já editados à mão antes desta change.

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `P1` | **Given** treino `PROVA` vinculado em qualquer status de plano, **When** o coach faz PATCH (distância, ritmo, descrição, data, etapas ou observação), **Then** recebe 422 e treino e volume ficam inalterados | teste de service |
| `P2` | **Given** treino `PROVA` vinculado, **When** o coach exclui o treino, **Then** recebe 422 e a Prova e o treino permanecem | teste de service |
| `P3` | **Given** treino `PROVA` vinculado, **Then** o perfil do atleta o devolve com `editable=false`/`PROVA_VINCULADA` em revisão e em aprovado, e a lista de planos em aprovado; realizado, perdido ou pulado segue com `NOT_PENDING` em plano aprovado | teste de service |
| `P4` | **Given** o treino da prova na revisão do plano ou na semana vigente do perfil, **Then** não há editar, mover data nem excluir, e há "Editar prova" | teste de componente + E2E |
| `P5` | **Given** "Editar prova", **When** o treinador salva e fecha o diálogo, **Then** a tela mostra o treino atualizado sem sair da rota | teste de componente + E2E |
| `P6` | **Given** Prova com nome, distância ou tempo objetivo alterado (sem trocar a data) e plano aprovado, **Then** o treino pendente é atualizado e, com canal conectado, reenviado ao relógio | teste de service |
| `P7` | **Given** alteração que não muda o treino, plano não aprovado, treino de dia passado ou de hoje com relógio, **Then** não há reenvio nem registro de edição | teste de service |
| `P8` | **Given** envio do treino em andamento, **When** a Prova é alterada de modo a mudar o treino, **Then** a API responde 409 e Prova e treino ficam inalterados | teste de service |
| `P9` | **Given** treino comum ou `PROVA` sem vínculo, **Then** edição, movimentação e exclusão seguem como hoje | suítes verdes |

**Métrica de sucesso:** 0 treino `PROVA` vinculado alterado ou excluído pela API de treinos depois do
deploy; 0 divergência de nome, distância ou ritmo entre Prova e treino vinculado após salvar a Prova.

## Riscos

| Risco | Mitigação |
|---|---|
| Treino `PROVA` editado à mão antes desta change (data, etapas, observação) fica divergente e travado | Contorno: mudar a data da Prova e voltar recria o treino (reabre a revisão). Conferir existência em V2 |
| Alteração feita pelo atleta passa a chegar ao relógio sem aprovação do coach | O treino já muda hoje no app do atleta; a mudança segue sinalizada ao coach (`revisadaPeloCoach`). Ver Open Questions |
| Treino de hoje com relógio não é reenviado | Mesma regra da edição de treino; o relógio mantém a versão anterior no dia |
| Reenvio grava registro em `planned_workout_post_approval_edit` sem edição manual | Só o recorder escreve na tabela e nada no código a lê (`a58f08a`); o registro é a trilha do reenvio |

## Open Questions & Assumptions

- **Fundador:** reenviar também quando quem altera a Prova é o atleta? Premissa adotada: sim.

## Rollback

Reverter os dois PRs. Sem migration; o valor novo de `EditRejection` é aditivo. Treinos já reenviados
permanecem no relógio com o conteúdo da Prova, que é o correto.
