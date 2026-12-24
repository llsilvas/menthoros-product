# Proposal: fix-prova-treino-somente-leitura

**Tamanho:** M · **Trilha:** Full (backend + front; escrita recusada na API, contrato de editabilidade e reenvio ao relógio)
**Iniciativa:** nenhuma — correção de comportamento na área de Provas, sem INI do g5
**Gaps:** nenhum
**Decisões:** o treino `PROVA` é espelho do registro da Prova e só muda por ela (fundador, 2026-12-15) · opção A: o treinador edita a Prova abrindo o `ProvasDialog` existente, sem tela nem campo novo (2026-12-24) · o reenvio ao relógio entra nesta change (2026-12-24) · o reenvio vale também para edição do atleta, e a mudança de tempo objetivo por ele passa a ser sinalizada ao treinador (fundador, 2026-12-24) · o tempo objetivo não vai ao relógio nesta change; o reenvio acontece só quando muda o que o relógio recebe (fundador, 2026-12-24) · passada cross-model do Codex dispensada para esta change (fundador, 2026-12-24) · uma change só: a guarda sem o caminho para a Prova e sem o reenvio tiraria o único contorno do treinador
**Evidências:** `HND-prova-treino-leitura-20261224`; leitura do fluxo da prova durante a revisão da task 0.5 de `add-reopened-plan-derived-views`

## Status

- Proposta em 2026-12-15; refeita em 2026-12-24 depois de DoR NOT READY.
- **`IMPLEMENTATION_AUTHORIZATION = GRANTED`** (fundador, 2026-12-24). DoR **READY** em 2026-12-24 sobre `333420f1` (quatro Minor com destino no `tasks.md`); Codex dispensado.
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
3. **Backend, relógio:** alterar a Prova em plano aprovado atualiza o treino e reenvia ao relógio. A
   atualização passa a restaurar data, etapas e observação do espelho.
3b. **Fila de atenção:** tempo objetivo alterado pelo atleta deixa a prova pendente de ciência.
4. **Front:** na revisão do plano e na semana vigente do perfil, o treino da prova não oferece editar
   nem excluir; oferece "Editar prova", que abre o `ProvasDialog` do atleta e recarrega a tela ao
   fechar. O card "Provas" do perfil ganha a mesma entrada, que não depende do plano exibido. No diálogo de planos, o cadeado ganha o rótulo novo.

## Fora de escopo

- Volume alvo e volume planejado no fluxo da prova (task 0.5 de `add-reopened-plan-derived-views`).
- Impedir treino manual do tipo `PROVA`; `PROVA` sem vínculo segue a regra comum.
- Reabertura de revisão já existente no fluxo da prova.
- Focar a prova específica dentro do diálogo.
- Ao restaurar a data de um treino movido à mão, remover o descanso ou o treino pendente que ocupe o
  dia da prova.
- Orientar a estratégia de prova no treino (observação e etapas ficam bloqueadas, sem campo
  equivalente na Prova).
- Mostrar antes e depois na fila de atenção.
- Enviar o ritmo ou o tempo objetivo da prova ao relógio: o treino sem etapas envia só distância,
  nome, descrição e zona (`IntervalsIcuWorkoutConverter.java:182-194,494-498`).

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `P1` | **Given** treino `PROVA` vinculado em qualquer status de plano, **When** o coach faz PATCH (distância, ritmo, descrição, data, etapas ou observação), **Then** recebe 422 e treino e volume ficam inalterados | teste de service |
| `P2` | **Given** treino `PROVA` vinculado, **When** o coach exclui o treino, **Then** recebe 422 e a Prova e o treino permanecem | teste de service |
| `P3` | **Given** treino `PROVA` vinculado, **Then** o perfil do atleta o devolve com `editable=false`/`PROVA_VINCULADA` em revisão e em aprovado, e a lista de planos em aprovado; realizado, perdido ou pulado segue com `NOT_PENDING` em plano aprovado | teste de service |
| `P4` | **Given** o treino da prova na revisão do plano ou na semana vigente do perfil, **Then** não há editar, mover data nem excluir, e há "Editar prova" | teste de componente + E2E |
| `P5a` | **Given** o perfil do atleta, com ou sem o treino da prova no plano exibido, **Then** o card "Provas" abre o `ProvasDialog` | teste de componente + E2E |
| `P5` | **Given** "Editar prova", **When** o treinador salva e fecha o diálogo, **Then** a tela mostra o treino atualizado sem sair da rota | teste de componente + E2E |
| `P6` | **Given** Prova com nome ou distância alterados (sem trocar a data) e plano aprovado, **Then** o treino pendente é atualizado e, com canal conectado, reenviado ao relógio | teste de service |
| `P6a` | **Given** o diálogo de edição da prova, **When** o treinador troca a "Distância" para uma opção não customizada, **Then** a prova é salva com a distância nominal da nova opção | teste de componente |
| `P7` | **Given** alteração que não muda o que o relógio recebe (inclusive só o tempo objetivo), plano não aprovado, dia passado ou hoje com relógio, **Then** o treino é atualizado sem reenvio nem registro de edição | teste de service |
| `P8` | **Given** envio do treino em andamento, **When** a Prova é alterada, **Then** a alteração é salva, nenhum segundo envio é disparado e o envio atual reagenda o conteúdo novo | teste de service |
| `P9` | **Given** treino comum ou `PROVA` sem vínculo, **Then** edição, movimentação e exclusão seguem como hoje | suítes verdes |
| `P10` | **Given** o atleta altera só o tempo objetivo, **Then** a prova fica pendente de ciência com o motivo "tempo objetivo alterado"; se já estava pendente, o motivo anterior permanece | teste de service + componente |
| `P11` | **Given** treino `PROVA` com data, etapas ou observação divergentes, **When** a Prova é salva, **Then** o treino volta a ser o espelho | teste de service |

**Métrica de sucesso:** 7 dias depois do deploy, a consulta de V2 encontra 0 treino `PROVA` pendente
salvo depois do deploy com data, nome ou distância diferentes da Prova.

## Riscos

| Risco | Mitigação |
|---|---|
| Treino `PROVA` editado à mão antes desta change fica divergente e travado | Salvar a Prova restaura o espelho (`P11`). Contar os existentes em V2 |
| Alteração do atleta chega ao relógio sem aprovação do treinador | É fato da prova, não prescrição; data, distância, prova-alvo e agora tempo objetivo deixam pendência na fila |
| Envio já pendente de um treino de hoje ou passado sai com o conteúdo novo | Aceito: o retry não filtra data (`IntervalsIcuRetrySchedulerImpl`) e o conteúdo é o da Prova |
| Treino de hoje com relógio, sem envio pendente, não é reenviado | Mesma regra da edição de treino; o relógio mantém a versão anterior no dia |
| Envio reclamado entre a carga do treino e o commit da Prova derruba o `PUT` por `@Version` | Aceito: janela de milissegundos; repetir a operação resolve |
| O reenvio marca o treino como "Editado após aprovação" no card | Esperado: o conteúdo mudou depois da aprovação |
| Reenvio grava registro em `planned_workout_post_approval_edit` sem edição manual | Só o recorder escreve na tabela e nada no código a lê (`a58f08a`); o registro é a trilha do reenvio |

## Rollback

Reverter os dois PRs. Sem migration; os valores novos de `EditRejection` e `MotivoRevisaoProva` são
aditivos, mas uma prova pendente com `TEMPO_ALTERADO` não é lida pelo código antigo: limpar o motivo
no banco antes de reverter o backend. Treinos já reenviados
permanecem no relógio com o conteúdo da Prova, que é o correto.
