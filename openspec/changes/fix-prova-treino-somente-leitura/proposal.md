# Proposal: fix-prova-treino-somente-leitura

**Tamanho:** M · **Trilha:** Full (backend + front; recusa na API, campo novo no DTO do perfil e reenvio ao relógio)
**Iniciativa:** nenhuma — correção na área de Provas, sem INI do G5 (HND-prova-treino-leitura-20261224)
**Gaps:** nenhum
**Decisões:** o treino `PROVA` é espelho do registro da Prova e só muda por ela (fundador, 2026-12-15); Q1, Q2 e Q4 (fundador, 2026-12-24, com parecer do CPO e de Training Science)
**Evidências:** HND-prova-treino-leitura-20261224 (adendo do CPO, `menthoros-brain/10-Product/Engineering Handoffs/sem-iniciativa/HND-prova-treino-leitura-20261224.md`)

Nasceu da leitura do fluxo da prova na revisão da task 0.5 de `add-reopened-plan-derived-views`.

## Status

- 2026-12-15: proposta (backend `e98328ea`, front `8a5d89f`).
- 2026-12-24: refinada com o handoff HND-prova-treino-leitura-20261224. Todos os fatos de código
  reconferidos em `develop`: backend `a58f08a`, front `21a39dc`. As linhas citadas nesta change são
  desses commits. Os fatos do handoff se confirmam; a reconferência acrescentou os itens marcados
  com **(novo)**.
- 2026-12-24: revisão de produto **Refine**, incorporada (Q4, R8, R9, mensagem própria da exclusão, fato 4 da Q2,
  métrica do treinador). Achados de código conferidos nos mesmos commits.
- 2026-12-24: Q1 (abrir a edição da Prova pelo card), Q2 (reenvio nesta change, tamanho M confirmado) e Q4 (aceitar
  a perda de etapas e observação no treino da prova) decididas; critério `P9` novo.
- Pre-mortem cross-model **NÃO FEITO** (Codex indisponível na sessão do refine; task 0.3).
- **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** DoR pendente
  (pre-mortem). Nenhuma pergunta de produto aberta.

## Problema

O treino `PROVA` é gerado e mantido como **espelho** do registro da Prova:
`construirTreinoProva` copia nome, distância, zona, ritmo e duração
(`ProvaNoPlanoService.java:123-150`) e `atualizarTreinoVinculado` reescreve esses campos
(`:274-312`). Mas o treino continua editável como sessão comum:

- **API de edição:** `TreinoPlanejadoServiceImpl.editarTreino` (`:125-191`) não olha `PROVA`;
  `ApprovedWorkoutEditPolicy.avaliar` (`:40-49`) só olha status e data.
- **API de exclusão:** `excluirTreino` (`:196-234`) só recusa plano `APROVADO` (`:209`) e reaberto
  (`:213`). Em plano em revisão nunca aprovado, apaga o treino e deixa a Prova sem ele.
- **Tela de revisão (a principal):** `PlanoDetalhePanel.tsx:614-627`, em `CoachPlanReviewPage.tsx:329-335`
  (rota `planos/revisao`, `App.tsx:128`), oferece editar e excluir em todo treino. O corpo do card
  também abre a edição (`onAbrir={onEditar}`) **(novo)**.
- **Semana vigente do perfil:** `CurrentWeekPlan.tsx:295-297` oferece o lápis em todo treino em
  revisão e segue `editable` em aprovado. Não tem exclusão.
- **Dialog de planos (`PlanosDialog`):** o `TreinoCard` mostra o lápis só com `editable === true`, que
  existe apenas em plano aprovado **(novo)**. O motivo novo do backend já o trava.

O treinador edita o treino, o espelho diverge da Prova e a próxima alteração da Prova sobrescreve a
edição sem aviso.

Três lacunas em volta disso:

1. **O perfil não sabe que o treino é de uma prova.** `TreinoPlanejadoResumoDto` não tem `provaId`, no
   backend (`AtletaPerfilCoachOutputDto.java:200-260`) nem no front (`types/AtletaPerfilCoach.ts:39-65`).
   O DTO da revisão tem (`types/PlanoReview.ts:65`).
2. **Não há caminho pronto para editar a Prova.** O painel de provas do perfil é leitura + "Ciente"
   (`AthleteRacesPanel.tsx:18-21`). A edição está no `ProvasDialog`, aberto só por `/atletas`
   (`AtletasList.tsx:532`) e `/inicio` (`AtletaStatusRow.tsx:333`).
3. **Alterar a Prova em plano aprovado não chega ao relógio.** Sem troca de data, `atualizarProva`
   (`ProvaServiceImpl.java:264`) atualiza o treino e salva, sem reiniciar a sincronização nem publicar
   evento. Hoje o treinador contorna editando o treino; a recusa desta change fecha esse contorno.

## Escopo

1. **Backend, recusa:** PATCH e exclusão de treino `PROVA` vinculado respondem 422 em qualquer status de
   plano, antes de qualquer mutação, com mensagem que aponta o cadastro da Prova.
2. **Backend, contrato:** `EditRejection.PROVA_VINCULADA`; o perfil passa a devolver `provaId` e a marcar
   esse treino como não editável também em revisão.
3. **Front:** revisão do plano e semana vigente não oferecem editar, mover data nem excluir o treino da
   prova; o cadeado tem rótulo próprio, também no `PlanosDialog`.
4. **Espelho:** testes garantem que alterar a Prova deixa o treino vinculado igual a ela.
5. **Caminho para a Prova:** o card bloqueado abre a edição da Prova pelo `ProvasDialog` (Q1).
6. **Reenvio ao relógio:** alterar a Prova em plano aprovado, sem trocar a data, segue o caminho pós-aprovação do
   PATCH (Q2).

## Fora de escopo

- Volume alvo e volume planejado no fluxo da prova (task 0.5 de `add-reopened-plan-derived-views`, já em
  `develop`).
- Impedir treino manual com tipo `PROVA`; reabertura de revisão no fluxo da prova.
- Levar o ritmo do tempo objetivo ao relógio (ver "Limites conhecidos"): exigiria mudar o conversor do canal.
- Tela ou rota nova de Provas no shell do treinador.
- Corrigir em lote treinos que já divergiram: cada um se alinha na próxima alteração da Prova.

- Levar o "Pace objetivo" da Prova ao treino: o ritmo do treino vem do tempo objetivo ou, sem ele, do pace de
  limiar (`ProvaNoPlanoService.java:123-150`). Ver R8.
- Campo de observação na Prova, copiado pelo espelho: proposta futura, se o uso aparecer (Q4).

## Dependências e ordem

- **`add-reopened-plan-derived-views` e `add-reopened-plan-workout-freeze` já estão em `develop`.** A ordem
  preferida na versão de 12-15 (esta primeiro) não vale mais.
- A guarda entra **antes** da captura do aprovado (`TreinoPlanejadoServiceImpl.java:154-157`): uma recusa
  não pode capturar.
- **Três testes de `TreinoPlanejadoServiceTest` passam a esperar recusa:** `treinoDeProvaRecaptura`
  (`:1815`), `vinculadoAProvaNaoLiga` (`:1878`) e `vinculadoConvertidoEmOutroTipoLiga` (`:1900`). São os
  únicos que vinculam prova a um treino e chamam `editarTreino`.
- **(novo)** O delta de spec do freeze, ainda não arquivado, tem dois cenários que esta change torna
  inalcançáveis pela API: `N7i'` e a parte de `N7i''` sobre converter o treino vinculado
  (`athlete-plan-visibility/spec.md:99-112`). O delta desta change os substitui; **arquivar o freeze antes
  desta**.

## Critérios de aceite

| # | Critério | Handoff | Verificação |
|---|---|---|---|
| `P1` | **Given** treino `PROVA` vinculado em plano `AGUARDANDO_REVISAO`, reaberto ou `APROVADO`, **When** o coach faz PATCH de qualquer campo, inclusive data ou tipo, **Then** recebe 422 que aponta a Prova; treino, Prova e volumes ficam iguais e nada é capturado | A1 | teste de service |
| `P2` | **Given** o mesmo treino nos mesmos status, **When** o coach exclui, **Then** recebe 422 que orienta a cancelar a Prova; treino, Prova e volumes ficam iguais | A1 | teste de service |
| `P3` | **Given** plano `APROVADO`, **When** o coach lista os planos ou abre o perfil, **Then** o treino da prova vem com `editable=false` e `editRejection=PROVA_VINCULADA` | A2 | teste de service |
| `P4` | **Given** o treino da prova na revisão do plano ou na semana vigente do perfil, em revisão ou aprovado, **Then** não há editar, mover data, excluir nem corpo clicável, e o cadeado aponta a Prova; no perfil o treino traz `provaId` | A3 | teste de componente e de service |
| `P5` | **Given** Prova com data, distância, nome ou tempo objetivo alterados, **When** a alteração é salva, **Then** o treino vinculado pendente fica igual à Prova nos campos copiados, e o volume é recalculado | A5 (atualização) | teste de service |
| `P6` | **Given** treino comum ou `PROVA` sem vínculo, **Then** edição, movimentação e exclusão seguem como hoje | A6 | suítes verdes |
| `P7` | **Given** o card bloqueado do treino da prova ainda não realizado, **When** o coach aciona "Editar prova", **Then** a edição daquela Prova abre na mesma tela e, ao fechar o diálogo, o plano recarrega | A4 | teste de componente |
| `P8` | **Given** plano `APROVADO` e atleta com canal, **When** nome, distância ou tempo objetivo da Prova muda, **Then** só o treino vinculado é reenviado depois do commit, atualizando o mesmo item no canal, e a alteração fica registrada como edição pós-aprovação, sem motivo | A5 (envio) | teste de service |
| `P9` | **Given** o treino da prova, **When** o coach envia PATCH só com etapas ou só com observação, **Then** recebe o mesmo 422 e nada muda: não há edição parcial (Q4) | A1 | teste de service |

## Cenários negativos

- `N1` Alterar na Prova só campo que não muda o treino (ex.: feedback) não reenvia nem registra edição.
- `N2` Atleta sem canal: treino atualizado, nenhum envio.
- `N3` Treino da prova já realizado: não muda, não é enviado e o card não oferece "Editar prova".
- `N4` Alterar a Prova com envio em andamento não gera segundo envio simultâneo; a versão nova sai no
  retry.
- `N5` Treino que era `PROVA` vinculado e foi convertido em outro tipo antes desta change segue editável.

## Métrica de sucesso

- 0 treino `PROVA` vinculado editado ou excluído pela API de treinos após o deploy.
- 0 divergência entre Prova e treino vinculado pendente depois de alterar a Prova em plano aprovado.
- Rotina do treinador: correções da Prova feitas pelo card, sem ida a `/atletas`. Alvo: maioria das
  correções em 30 dias; medida por observação no piloto, sem telemetria nova.
- As duas primeiras são guardrails; a terceira mede o ganho.

## Open Questions & Assumptions

### Abertas

Nenhuma de produto. Falta o pre-mortem (task 0.3).

### Decididas pelo fundador (2026-12-24)

- **Q1 — Destino do caminho: abrir a edição da Prova pelo card**, reaproveitando o `ProvasDialog`. As duas telas
  donas do card já têm o atleta (`PlanoDetalhePanel` por `plano.atletaId`; `CurrentWeekPlan` por prop, `:33-35`).
  O diálogo não avisa mudança ao pai, então o plano recarrega ao fechar. Texto de orientação foi descartado:
  devolveria ao treinador a busca pela tela em `/inicio` ou `/atletas`.
- **Q2 — O reenvio ao relógio entra nesta change**, pelo mesmo caminho pós-aprovação do PATCH. Tamanho M. O furo é
  só a alteração sem troca de data: a troca reabre a revisão e o envio sai na reaprovação.
- **Q4 — Aceitar que o treinador deixe de escrever etapas e observação no treino da prova.**
  - Uso atual zero: em produção, em 2026-12-24, 47 treinos, 1 `PROVA` vinculado (`PERDIDO`), 0 com observação e 0
    com etapas (medição informada pelo fundador). A base é pequena.
  - Trocar a data da Prova já descarta os dois hoje: o treino é removido e recriado.
  - Uma guarda parcial não sai barata: no `TreinoEditDialog`, distância, duração e zona derivam das etapas
    (`:240-257`), então liberar etapas mexeria nos campos espelhados.
  - Training Science: perder etapas não tem custo fisiológico na prova; perder a observação custa comunicação, não
    carga. Se o uso aparecer, o lugar do texto é a Prova.

### Decididas na engenharia (contestar no DoR)

- **E1 (Q3 do handoff):** os três testes viram afirmação da recusa, não trocam de fixture. O que cobriam
  deixa de existir pela API; `convertidoEmProvaSemVinculoLiga` (`:1889`) segue cobrindo o `PROVA` sem vínculo.
- **E2:** o registro de edição vai **sem motivo**. Valor novo em `WorkoutEditReason` exigiria migration (a tabela tem
  CHECK, `V109__add_post_approval_edit.sql:24`) e apareceria como opção no PATCH.
- **E4:** a regra vale para qualquer autor da alteração, treinador ou atleta (`ProvaController.java:111-112`). O selo
  "Editado após aprovação" aparece nos dois casos; o registro guarda quem alterou.
- **E5:** prova de hoje com relógio, ou treino que não está pendente: atualiza o treino e não reenvia, como a edição
  comum (`TODAY_ON_WATCH`, `NOT_PENDING`).
- **E6:** `atualizarTreinoVinculado` não limpa etapas antigas. Elas divergiriam no relógio, porque o conversor as
  prefere à distância do treino, mas não existe nenhum caso em produção e a guarda impede novos. Reconferir a
  contagem antes de promover (task V0).
- **E3:** `PROVA_VINCULADA` vem antes de status e data, então vale também para prova passada ou realizada.

### Limites conhecidos

- Mudar só o tempo objetivo reenvia um conteúdo igual ao que já está no relógio: sem etapas, o conversor manda
  distância e zona, nunca ritmo (`IntervalsIcuWorkoutConverter.java:181-196`).
- O pace objetivo da Prova não chega ao treino (R8).

### Premissas

- "Vinculado" é `tipoTreino == PROVA` **e** `prova != null` (`TreinoPlanejado.java:148-150`). O `provaId`
  sozinho não basta: sobrevive à conversão de tipo.

## Riscos e mitigações

| # | Risco | Mitigação |
|---|---|---|
| R1 | Treinador precisa corrigir a prova e não acha onde | O card abre a Prova (`P7`); a mensagem do 422 e o cadeado nomeiam a ação |
| R2 | Recusa depois da captura deixaria estado sujo em plano reaberto | Guarda antes da captura; `P1` afirma que nada foi capturado |
| R3 | Envio duplicado no Garmin se a Prova mudar durante um push | Com envio no ar, só grava o conteúdo; a marcação detecta a versão nova e agenda o retry (`IntervalsIcuPushProcessor.java:277-289`) |
| R4 | Etapas gravadas num treino da prova antes do deploy fariam o relógio receber a versão velha | Zero casos hoje (E6); contagem antes de promover (V0) |
| R5 | Front novo com backend antigo: perfil sem `provaId`/`editable=false` em revisão | Deploy do backend antes; sem os campos, o front mantém o comportamento atual e o 422 não existe ainda |
| R6 | Front antigo com backend novo: lápis visível que responde 422 | Janela curta; a mensagem do 422 orienta |
| R7 | `TreinoPlanejadoServiceImpl` e `CurrentWeekPlan` também mudam em outras changes da onda Atleta | Conferir no init; conflito esperado só textual |
| R8 | Treinador preenche só o "Pace objetivo" da Prova e o treino segue no pace de limiar, sem onde corrigir | Limite declarado; a mensagem do 422 cita o tempo objetivo, que é o campo que vale |
| R9 | Trocar a data pelo card pode reabrir o plano e remover treinos pendentes do novo dia (`ProvaNoPlanoService.java:161-199`) | Aceito: já é assim em `/atletas`; o plano recarrega ao fechar e mostra o resultado |
| R10 | O selo "Editado após aprovação" aparece quando quem mudou a Prova foi o atleta | Aceito (E4): o texto não atribui autoria, e a Prova segue pendente de "Ciente" |

## Rollback

Reverter os PRs, front antes do backend. Sem migration; `provaId` e `PROVA_VINCULADA` são aditivos.
