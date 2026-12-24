# Proposal: fix-prova-treino-somente-leitura

**Tamanho:** M · **Trilha:** Full (backend + front; recusa na API, campo novo no DTO do perfil e reenvio ao relógio; volta a S se a Q2 ficar em change separada)
**Iniciativa:** nenhuma — correção na área de Provas, sem INI do G5 (HND-prova-treino-leitura-20261224)
**Gaps:** nenhum
**Decisões:** o treino `PROVA` é espelho do registro da Prova e só muda por ela (fundador, 2026-12-15)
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
- Pre-mortem cross-model **NÃO FEITO** (Codex indisponível na sessão do refine; task 0.3).
- **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.** DoR pendente; Q1, Q2 e Q4 abertas.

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
4. **Espelho:** alterar a Prova deixa o treino vinculado igual a ela, inclusive removendo etapas de
   edições antigas.
5. **Caminho para a Prova:** condicionado à **Q1**.
6. **Reenvio ao relógio:** condicionado à **Q2**.

## Fora de escopo

- Volume alvo e volume planejado no fluxo da prova (task 0.5 de `add-reopened-plan-derived-views`, já em
  `develop`).
- Impedir treino manual com tipo `PROVA`; reabertura de revisão no fluxo da prova.
- Levar o ritmo do tempo objetivo ao relógio (ver Q2): exigiria mudar o conversor do canal.
- Tela ou rota nova de Provas no shell do treinador.
- Corrigir em lote treinos que já divergiram: cada um se alinha na próxima alteração da Prova.

- Levar o "Pace objetivo" da Prova ao treino: o ritmo do treino vem do tempo objetivo ou, sem ele, do pace de
  limiar (`ProvaNoPlanoService.java:123-150`). Ver R8.
- Campo de orientação do treinador na Prova (ver Q4).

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
| `P5` | **Given** Prova com data, distância, nome ou tempo objetivo alterados, **When** a alteração é salva, **Then** o treino vinculado pendente fica igual à Prova, sem etapas antigas, e o volume é recalculado | A5 (atualização) | teste de service |
| `P6` | **Given** treino comum ou `PROVA` sem vínculo, **Then** edição, movimentação e exclusão seguem como hoje | A6 | suítes verdes |
| `P7` | **Given** o card bloqueado do treino da prova ainda não realizado, **When** o coach aciona "Editar prova", **Then** a edição daquela Prova abre na mesma tela e, ao salvar, o plano recarrega. **Condicionado à Q1** | A4 | teste de componente |
| `P8` | **Given** plano `APROVADO` e atleta com canal, **When** nome, distância ou tempo objetivo da Prova muda, **Then** só o treino vinculado é reenviado depois do commit, atualizando o mesmo item no canal, sem selo de edição do treinador. **Condicionado à Q2** | A5 (envio) | teste de service |

## Cenários negativos

- `N1` Alterar na Prova só campo que não muda o treino (ex.: feedback) não reenvia (Q2).
- `N2` Atleta sem canal: treino atualizado, nenhum envio (Q2).
- `N3` Treino da prova já realizado: não muda, não é enviado e o card não oferece "Editar prova".
- `N4` Alterar a Prova com envio em andamento não gera segundo envio simultâneo; a versão nova sai no
  retry (Q2).
- `N5` Treino que era `PROVA` vinculado e foi convertido em outro tipo antes desta change segue editável.

## Métrica de sucesso

- 0 treino `PROVA` vinculado editado ou excluído pela API de treinos após o deploy.
- 0 divergência entre Prova e treino vinculado pendente depois de alterar a Prova em plano aprovado.
- Rotina do treinador (se Q1 = a): correções da Prova feitas pelo card, sem ida a `/atletas`. Alvo: maioria das
  correções em 30 dias; medida por observação no piloto, sem telemetria nova.
- As duas primeiras são guardrails; a terceira mede o ganho.

## Open Questions & Assumptions

### Abertas (fundador)

- **Q1 — Destino do caminho quando o card está bloqueado.**
  - (a) **Recomendada:** abrir na hora a edição daquela Prova, reaproveitando o `ProvaFormDialog`. O card
    tem `provaId`, e `ProvaService.buscarProvaPorId` e `atualizarProva` já existem.
  - (b) Só texto de orientação. Mais barato, mas o treinador precisa sair para `/atletas`.
  - Se (b), `P7` e o bloco 4 de tasks saem.
- **Q2 — O reenvio ao relógio entra nesta change?**
  - (a) **Recomendada:** sim. Sem ele, a recusa fecha o único contorno do treinador. Tamanho M.
  - (b) Change separada. Esta volta a S, e até a outra sair o relógio fica com a versão antiga.
  - **Fatos novos para decidir:**
    1. **Mudar só o tempo objetivo não muda o treino no relógio.** Sem etapas, o conversor manda
       distância e zona, nunca ritmo, e a duração só vai quando não há distância
       (`IntervalsIcuWorkoutConverter.java:181-196`). O reenvio leva nome (na descrição) e distância.
    2. **O atleta também edita a própria prova** (`ProvaController.java:111-112`). O reenvio sairia sem
       ação do treinador, que segue recebendo a prova para dar "Ciente". O app do atleta já mostra a
       mudança na hora hoje. Recomendação: enviar nos dois casos.
    3. **Prova de hoje com relógio:** a edição comum é recusada nesse caso (`TODAY_ON_WATCH`).
       Recomendação: seguir a mesma regra e não reenviar no dia.
    4. **Na opção (b) não há como corrigir o relógio.** "Reenviar ao relógio" só pega treino em erro
       (`PlanoReviewServiceImpl.java:196-226`); o que já foi enviado com sucesso fica com a versão antiga.
  - Se (b), `P8`, `N1`, `N2`, `N4` e o bloco 5 de tasks saem.

- **Q4 — Confirmar a perda da personalização do treino da prova** (surgiu na revisão de produto; Q3 é a do handoff,
  ver E1). Hoje o treinador pode escrever etapas, observação, esforço e TSS nesse treino (aquecimento, estratégia
  de ritmo, hidratação). Com a recusa, isso acaba, e a Prova não tem campo equivalente.
  - (a) **Recomendada:** aceitar agora e avaliar um campo de orientação na Prova em outra change.
  - (b) Liberar só a observação no treino da prova. Muda a decisão de 2026-12-15 e a `P1`.

### Decididas na engenharia (contestar no DoR)

- **E1 (Q3 do handoff):** os três testes viram afirmação da recusa, não trocam de fixture. O que cobriam
  deixa de existir pela API; `convertidoEmProvaSemVinculoLiga` (`:1889`) segue cobrindo o `PROVA` sem vínculo.
- **E2:** o reenvio não usa `applyAfterPatch` inteiro. Ele grava registro de edição do treinador e o selo
  "Editado após aprovação", que seriam falsos aqui (design D5).
- **E3:** `PROVA_VINCULADA` vem antes de status e data, então vale também para prova passada ou realizada.

### Premissas

- "Vinculado" é `tipoTreino == PROVA` **e** `prova != null` (`TreinoPlanejado.java:148-150`). O `provaId`
  sozinho não basta: sobrevive à conversão de tipo.

## Riscos e mitigações

| # | Risco | Mitigação |
|---|---|---|
| R1 | Treinador precisa corrigir a prova e não acha onde | Q1 (a); a mensagem do 422 e o cadeado nomeiam a ação |
| R2 | Recusa depois da captura deixaria estado sujo em plano reaberto | Guarda antes da captura; `P1` afirma que nada foi capturado |
| R3 | Envio duplicado no Garmin se a Prova mudar durante um push | Com envio no ar, só grava o conteúdo; a marcação detecta a versão nova e agenda o retry (`IntervalsIcuPushProcessor.java:277-289`) |
| R4 | Limpar etapas apaga detalhamento que o treinador escreveu antes desta change | Só quando a Prova muda, quando distância e ritmo dele já seriam sobrescritos |
| R5 | Front novo com backend antigo: perfil sem `provaId`/`editable=false` em revisão | Deploy do backend antes; sem os campos, o front mantém o comportamento atual e o 422 não existe ainda |
| R6 | Front antigo com backend novo: lápis visível que responde 422 | Janela curta; a mensagem do 422 orienta |
| R7 | `TreinoPlanejadoServiceImpl` e `CurrentWeekPlan` também mudam em outras changes da onda Atleta | Conferir no init; conflito esperado só textual |
| R8 | Treinador preenche só o "Pace objetivo" da Prova e o treino segue no pace de limiar, sem onde corrigir | Limite declarado; a mensagem do 422 cita o tempo objetivo, que é o campo que vale |
| R9 | Trocar a data pelo card pode reabrir o plano e remover treinos pendentes do novo dia (`ProvaNoPlanoService.java:161-199`) | Se Q1 = a, aviso no formulário antes de salvar uma data nova (design D6) |

## Rollback

Reverter os PRs, front antes do backend. Sem migration; `provaId` e `PROVA_VINCULADA` são aditivos.
