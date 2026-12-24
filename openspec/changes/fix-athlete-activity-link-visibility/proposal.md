# Proposal: fix-athlete-activity-link-visibility

**Tamanho:** S · **Trilha:** Full (backend + front; leitura do vínculo atividade↔planejado para o
atleta)
**Iniciativa:** INI-04
**Gaps:** GAP-159
**Evidências:** EV-20261205-256, EV-20261205-257, EV-20261205-342,
HND-vinculo-atividade-20261220, HND-decisoes-onda-atleta-20261221 (adendo do CPO de 2026-12-20,
`menthoros-brain/10-Product/Engineering Handoffs/INI-04/HND-vinculo-atividade-20261220.md`)
**Decisões:** Q1–Q6 (2026-12-21); Q7–Q11 (2026-12-24, DoR do init: o fundador aprovou as recomendações).
Waiver de 2026-12-24 (fundador): a re-passada do Codex sobre a spec corrigida foi dispensada; a passada do
Codex da rodada sobre `42303797` rodou e seus 5 achados entraram aqui. O spec-reviewer continua no gate.
INI-04 = predicado único de visibilidade e publicação ao atleta. GAP-159 = P2 · CONFIRMED ·
FRAGMENTED · HIGH · TWO_ROUTES.
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente.
- *Histórico:* a decisão P-01 (Q1) estava pendente do fundador entre a opção A (ver), a B (ver e
  contestar) e a A com o corte do A6. **Decidida em 2026-12-21: A com o corte do A6** (ver Q1).
- Backend conferido em `develop` `18a7ea65`.
- 2026-12-20: refinada com o handoff HND-vinculo-atividade-20261220 (seções 2, 3, 4 e 7); linhas
  reconferidas em backend develop `4596100` e front develop `afeb5d7`. Tamanho e trilha não mudam.
- **Leitura de ROI do CPO (handoff, seção 3):** 2 × 0,85 ÷ 2 ≈ **0,85** para o recorte como está
  (impacto 2: só informa; confiança 0,85: medido; esforço 2). Recomendação do CPO: **não fazer agora
  nesta forma**; com o corte do A6 (estado "não vinculada" só em dia com treino planejado) o custo é o
  mesmo e some o ruído. Isso é recomendação, não decisão: o escopo só muda com a resposta à Q1.
- Gap **não** fecha no merge.
- **2026-12-21 — revisão de produto: veredito RECONSIDER (adiar).** Vira **Refine** se a resposta à
  Q1 for "A com corte". Motivo: o recorte sem o corte tem ROI 0,85 e mostraria "não vinculada" em 59
  de 63 casos sem defeito; a change não tem sinal de sucesso próprio (a leitura pós-deploy é baseline
  que ela declara não mover); e a proposta derivada da seção 8 do handoff (alerta antes do
  fechamento, ROI 1,6) ataca o efeito do mesmo vínculo ausente com retorno maior, o que abre a
  pergunta de ordem (Q5). O estado da change não mudou naquele dia: seguiu em rascunho, `NOT_GRANTED`, sem arquivar.
  Achados da revisão incorporados: Q5, sinal indireto na métrica, A2 × A6 coerentes, superfície
  nomeada (D4), cenários N6 e N7 e a visibilidade em dois níveis (pre-mortem).
- **2026-12-21 — respostas do fundador (HND-decisoes-onda-atleta-20261221, seção 7):** Q1 a Q6
  decididas e registradas nas Open Questions e nos critérios. Com a Q1 = "A com o corte do A6", o
  veredito da revisão de produto passa de **RECONSIDER para Refine**. Q5: a change entra na **5ª
  posição** da onda, depois das quatro P1, sem esperar a derivada D4. Pre-mortem: incorporado na
  revisão de 12-21 (N5, N6, N7, dois níveis); não se roda outro.
- **Estado: Refine; aguarda init na 5ª posição da onda** (`/menthoros-workflow:implement init`, que
  roda o DoR). `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED` até o init.
- **2026-12-24 — DoR do init: NOT READY** sobre `42303797` (duas passadas do spec-reviewer e uma do
  Codex). Corrigida com Q7–Q11: D1 fechada no backend, contrato `planLink` (D6), triagem do treinador,
  dia de descanso e atividade cancelada sem estado (N8–N10), entrada da lista fora de escopo, métrica
  re-cortada. Linhas reconferidas em backend develop `47c5bce` e front develop `e104b11`.

## Problema

O atleta não vê o vínculo entre a atividade importada e o treino planejado, e não tem como corrigi-lo.

- O DTO que o atleta lê para as próprias atividades, `TreinoRealizadoOutputDto`, não tem campo de
  treino planejado nem de conciliação (busca por `treinoPlanejado`/`reconciliation` no arquivo: 0
  ocorrências em `4596100`). Ele sai em `GET /api/v1/atletas/me/treinos`
  (`AtletaTreinoController.java:253`, lista; mapeado por `TreinoMapper.java:271`).
- *Correção do DoR de 2026-12-24:* `TreinoRealizadoOutputDto` **não é DTO só do atleta**. O mesmo record
  sai em `POST /me/treinos` e no feedback do atleta, em `FitUploadController`, `IntervalsIcuActivityController`,
  `TreinoRealizadoController`, nos endpoints de `ManualReconciliationController` (treinador) e no contexto
  do prompt do plano (`DadosPlanoDto`, `PlanGenerationContextLoader`). O mapper não consulta repositório.
  Onde entra o campo novo e quem o preenche: `design.md` D6.
- *Correção do refine de 2026-12-20:* a versão anterior dizia que **nenhum** DTO de leitura do atleta
  expunha o vínculo. Existe o caminho inverso: `GET /api/v1/planos/{id}` aceita `ATLETA`
  (`PlanoTreinoController.java:79-80`, só plano `APROVADO`, só o plano atual, dono conferido) e cada
  `TreinoPlanejadoOutputDto` traz `treinoRealizadoId` (`TreinoPlanejadoOutputDto.java:102`). O front já
  usa esse caminho para o card de compartilhamento (`useShareWorkout.ts:75-86`). Não cobre semana
  anterior nem a lista de atividades.
- *Correção do refine de 2026-12-20:* o handoff diz que `/me/treinos/hoje`
  (`AtletaTreinoController.java:87`) também devolve `TreinoRealizadoOutputDto`; ele devolve
  `TreinoHojeDto` (o planejado de hoje). Só a lista `:253` é leitura de atividade.
- Os endpoints de `/api/v1/reconciliation` são **7**, todos com
  `@PreAuthorize("hasAnyRole('TECNICO', 'ADMIN')")` (`ManualReconciliationController.java:63, 86, 120,
  151, 183, 230, 252`), e não aceitam `ATLETA`. *Correção do refine de 2026-12-20:* a versão anterior
  citava 4.
- *Correção do refine de 2026-12-20 (baseline):* a versão anterior dizia "**46 de 48** treinos
  realizados sem `treino_planejado_id`" (medição de 2026-12-05). Medido pelo CPO em produção em
  2026-12-20 (90 dias): **71** realizados, **8 vinculados** (11,3%), 63 sem vínculo, todos de fonte
  `GARMIN`; `reconciliation_status`: 58 `NAO_PLANEJADO`, 7 `VINCULADO_AUTOMATICO`, 6 nulos. Re-corte:
  das 63 sem vínculo, **59 caem em dia sem treino planejado nenhum** e só **4** estão em dia com treino
  planejado. 63 das 71 atividades são de 2 atletas.

Consequência (E8): a aderência errada aparece sem explicação para quem executou o treino. E, pelo
re-corte, exibir "não vinculada" em toda atividade sem vínculo mostraria o estado em 59 de 63 casos
para uma atividade que só não tinha plano no dia — não é defeito e o atleta não tem o que fazer com
ele (handoff, seção 2).

## Escopo (opção A com o corte do A6, decidida na Q1 em 2026-12-21)

- **Superfície (revisão de 2026-12-21, `design.md` D4):** o atleta não tem tela de detalhe da
  atividade. A única leitura das próprias atividades é o item da lista `RecentTrainingsList`, na página
  `/athlete/training/log` (`ManualTrainingFormPage.tsx:205`, alimentada por `GET /me/treinos` com
  janela de 7 dias via `useManualTraining(7)`); o item não é clicável. O `WorkoutDetailDrawer` de
  `/athlete/plan` parte do planejado do plano atual, não da atividade. Decisão desta change: o
  planejado correspondente e o estado aparecem **no item da lista**; não se cria tela de detalhe.
  Conferido em front `develop` `afeb5d7`.
- Exibir no item da atividade do atleta o treino planejado correspondente (data e tipo) quando
  houver vínculo e o planejado for visível ao atleta nos dois níveis (ver N5).
- Exibir o estado "não vinculada" só nos termos de A2/A6 (Q1), com a linha de orientação de A8 (Q2).
- Leitura apenas: nenhum endpoint novo de escrita, nenhuma mudança de papel.
- **Contrato (D1 e D6, decididas em 2026-12-24):** campo opcional aninhado `planLink` no
  `TreinoRealizadoOutputDto`, preenchido **só** em `GET /me/treinos` por uma consulta em lote por
  atleta e janela; ausente (omitido pelo `NON_NULL`) em todas as outras respostas e no prompt (A10).
- **Ordem de deploy:** backend antes do front; o front não mostra nada quando `planLink` falta, então
  as duas ordens são seguras.

## Fora de escopo

- Contestação/correção pelo atleta (opção B).
- Alterar os endpoints de conciliação existentes ou afrouxar `hasAnyRole`.
- Alterar a regra de conciliação ou fazer backfill dos realizados sem vínculo.
- **Alerta antes do fechamento semanal** (handoff, seção 8): treino planejado cujo dia tem atividade
  importada sem vínculo vira sinal na fila do treinador antes de fechar como `PERDIDO`. Hoje `elegiveis`
  (`EncerramentoSemanaServiceImpl.java:188`, conferido em `4596100`) fecha só pelo status. Medido: 3
  dos 30 `PERDIDO` tinham atividade sem vínculo no mesmo dia. Derivada **D4, candidata a Gate 3 (T2),
  sem change aberta** (ROI do CPO 1,6; Q3 decidida em 2026-12-21); não entra nesta change.
- **Entrada permanente para a lista de atividades** (Q10, 2026-12-24; achado do Codex no DoR). A
  `RecentTrainingsList` só é alcançável pela tela de registro, aberta pela Home, pelo Plano ou pelo
  modo treino quando o dia ainda pede registro; a navegação fixa (`AthleteBottomNav.tsx:10-14`) não
  chega nela. Depois de um dia já feito o atleta não tem como consultar o vínculo. Fica registrado
  como limite desta change (R4) e candidato a derivada, sem change aberta.

## Critérios de aceite

- **A1.** Atividade vinculada mostra o estado e o planejado correspondente.
- **A2** (Q1 decidida: A com o corte do A6). Atividade sem vínculo **em dia com treino planejado
  visível ao atleta** (dois níveis, ver N5), **devido** (tipo diferente de `DESCANSO`, N9) e ainda sem
  atividade vinculada (ver N7) mostra o estado "não vinculada" de forma explícita. A2 não vale para dia
  sem plano (A6), para atividade que o treinador triou como não planejada (N8) nem para atividade
  cancelada na origem (N10).
- **A3.** Nenhum endpoint novo de escrita; os endpoints existentes mantêm `hasAnyRole` atual.
- **A4.** A resposta do atleta não expõe dado de outro atleta (tenant e atleta do principal).

Critérios de produto do handoff HND-vinculo-atividade-20261220 (seção 4; lá numerados A1 a A5,
renumerados aqui para não colidir):

- **A5** (HND A1). Atividade vinculada a treino planejado do próprio atleta mostra o planejado
  correspondente com **data e tipo**, não só "vinculado". Verifica-se com cenário com vínculo.
- **A6** (HND A2; regra decidida na Q1 em 2026-12-21). "Não vinculada" só aparece quando havia, no
  mesmo dia, treino planejado do atleta visível nos **dois níveis**: plano em
  `PlanoSemanalRepository.VISIVEL_AO_ATLETA` **e** treino fora de revisão
  (`TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA` = `tp.revisaoPendente = false`,
  `TreinoPlanejadoRepository.java:21`; o match manual já aplica os dois em `:186-187`) e de tipo diferente
  de `DESCANSO` (N9). Dia sem esse treino não é exibido como falta de vínculo. Verifica-se com atividade em dia sem planejado.
- **A7** (HND A3). Nenhum estado interno de conciliação (`NAO_PLANEJADO`, `AMBIGUO`, `PENDENTE`, nem
  os demais valores de `ReconciliationStatus`) é exibido ao atleta: o DTO do atleta não carrega o enum
  e o texto da tela não o reproduz. Verifica-se por revisão de DTO e texto, com teste.
- **A8** (HND A4; Q2 decidida). O estado "não vinculada" traz uma **linha de orientação para falar
  com o treinador**. Sem endpoint novo e sem botão de escrita.
- **A9** (HND A5). A spec registra a leitura pós-deploy do GAP-159 **re-cortada** (vinculadas / em dia
  com treino planejado sem vínculo), não a razão bruta 8 de 71. A leitura e a consulta ficam na
  `## Validação pós-deploy` do `tasks.md`. Q4 decidida: **sem limiar de efeito**; a leitura é
  conferência do recorte, vinculadas em dia com plano visível (dois níveis) ÷ (vinculadas + sem
  vínculo elegíveis a A2) **≥ 80% em 30 dias** a partir do deploy. Denominador alinhado a A2 em
  2026-12-24 (Q11): só entram as sem vínculo que A2 marcaria (planejado livre, devido, sem triagem do
  treinador, não cancelada). A razão não reprova a change; quem confere a change é a amostra da tela.
- **A10** (D6, 2026-12-24). `planLink` só é preenchido em `GET /me/treinos`. As outras respostas que
  usam `TreinoRealizadoOutputDto` (treinador, importação, `POST /me/treinos`) e o contexto do prompt do
  plano não o carregam. Verifica-se com teste do mapper e do serviço de contexto do plano.

## Cenários negativos

- **N1.** Atividade importada com vínculo apontando para planejado de outro atleta: nada é exposto.
- **N2.** Planejado removido: a atividade não mostra planejado e não dá erro. Com o corte do A6 (Q1),
  o dia deixa de ter plano e o estado "não vinculada" não aparece, salvo se restar outro planejado
  visível sem atividade vinculada no mesmo dia (A2).
- **N3.** Atleta sem nenhuma atividade: tela vazia preservada.
- **N4.** Vínculo por decisão manual do treinador: o atleta vê o vínculo manual como vinculado.
- **N5.** Treino planejado que falha qualquer um dos dois níveis de visibilidade (plano fora de
  `PlanoSemanalRepository.VISIVEL_AO_ATLETA` **ou** treino com `revisaoPendente = true`, fora de
  `TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA`): não conta como "dia com plano" para A2/A6 e
  nada dele é exposto, nem como planejado correspondente de uma atividade vinculada. Acrescentado no
  refine; o segundo nível entrou na revisão de 2026-12-21 (pre-mortem).
- **N6.** Treino de revisão pendente em plano visível (acrescentado na revisão de 2026-12-21): a
  atividade sem vínculo no mesmo dia não mostra "não vinculada" se esse for o único planejado do dia,
  e uma atividade vinculada a ele não mostra data nem tipo nem estado de vínculo. Nada vaza do
  treino em revisão.
- **N7.** Atividade sem vínculo em dia cujo planejado visível já está vinculado a **outra** atividade
  do atleta (acrescentado na revisão de 2026-12-21; Q6 decidida): o planejado não é atribuído à
  segunda atividade e ela **não mostra nada** — nem planejado, nem "não vinculada".
- **N8** (Q7, 2026-12-24). Atividade que o treinador marcou como não planejada
  (`reconciliation_status = NAO_PLANEJADO` com `reconciled_by` diferente de `SYSTEM`, o mesmo critério de
  `AdherenceCalculator.java:210-213` e `AtletaTreinoHojeServiceImpl.java:158`): não mostra nada, mesmo
  com planejado livre no dia. `NAO_PLANEJADO` gravado pelo sistema não conta como triagem.
- **N9** (Q8, 2026-12-24). Dia cujo único planejado visível livre é `DESCANSO`: não conta como dia com
  plano (mesma regra de devido de `AdherenceCalculator.java:199-201`); a atividade avulsa não mostra nada.
- **N10** (Q9, 2026-12-24). Atividade com `status_sincronizacao = CANCELADO` (excluída na origem,
  `StravaWebhookServiceImpl.java:113`): continua na lista como hoje e não recebe `planLink`.
- **N12** (Q12, 2026-12-24, revista no mesmo dia). Planejado vinculado a uma atividade `CANCELADO`
  continua ocupado: outra atividade sem vínculo no mesmo dia não mostra nada (como N7).
- **N11** (leitura literal de A2, sem decisão nova). Duas atividades sem vínculo no mesmo dia com um
  planejado livre e devido: as duas mostram "não vinculada". O status do planejado (`PERDIDO`,
  `PULADO`, `PARCIAL`) não entra na regra; só o vínculo, o tipo e os dois níveis. Plano reaberto que
  sai de `VISIVEL_AO_ATLETA` faz o estado sumir até voltar: o cálculo é na leitura, aceito.

## Métrica de sucesso

Do handoff (seção 3), lidas em produção, por tenant:

- atividades vinculadas: **8 de 71** (90 dias até 2026-12-20);
- atividades em dia com treino planejado e sem vínculo: **4 de 71** (mesma janela).

**Esta change não move esses números:** ela só mostra ao atleta o vínculo que já existe; não muda a
conciliação nem faz backfill. A leitura pós-deploy (A9) serve para confirmar que o estado exibido
corresponde ao re-corte, não para medir melhora. Q4 decidida em 2026-12-21: **sem limiar de efeito**;
a leitura é conferência do recorte — vinculadas em dia com plano visível ≥ 80% em 30 dias a partir do
deploy (baseline 8/12 = 67%: 8 vinculadas e 4 sem vínculo em dia com plano, 90 dias até 2026-12-20,
medido com a definição anterior ao Q11; a leitura recalcula o baseline com o denominador de A2).

**Sinal indireto candidato** (acrescentado na revisão de 2026-12-21; **a forma de medir é a
confirmar**): o que indicaria que mostrar o vínculo serviu ao atleta e ao treinador. Candidatos: (a)
atletas que abrem a lista de atividades (`/athlete/training/log`) depois do deploy, contra antes; (b)
pedidos do atleta ao treinador sobre vínculo/aderência de uma atividade (mensagem no chat do
treinador ou relato do treinador). Hoje não há evento de navegação nem marcação de mensagem que meça
(a) ou (b). Com a Q4 decidida "sem limiar de efeito", nenhum desses sinais entra na
`## Validação pós-deploy`; ficam só registrados aqui.

## Open Questions & Assumptions

Do handoff, seção 7. Nenhuma vira critério de aceite: cada resposta muda o texto dos critérios acima.
Todas são do fundador. **Todas decididas em 2026-12-21** (HND-decisoes-onda-atleta-20261221, seção 7).

- **Q1. P-01:** opção A (ver), opção B (ver e contestar) ou A com o corte do A6 (não exibir "não
  vinculada" em dia sem plano)? Recomendação do CPO: **A com o corte**; B é outra classe de change
  (endpoint de escrita + fila do treinador) e o número medido (4 de 71) não a justifica. O ROI de 0,85
  e o "não fazer agora nesta forma" (ver Status) referem-se ao recorte sem o corte. A resposta resolve
  o conflito A2 × A6 e o texto de N2.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** opção A com o corte do A6 (não exibir
  "não vinculada" em dia sem treino planejado); o veredito vira Refine. Entrou em A2, A6, N2, Escopo,
  Status e `design.md` D2.
- **Q2. Saída do atleta:** o atleta pode avisar o treinador que a atividade não foi vinculada, sem
  endpoint novo (uma linha de orientação no estado "não vinculada")? Recomendação do CPO: sim. Se não,
  a spec declara o estado como informativo (A8).
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** linha de orientação para falar com o
  treinador, sem endpoint novo. Entrou em A8 e `design.md` D3.
- **Q3. Fora do DoR.** A proposta derivada (handoff, seção 8: alerta antes do fechamento) vira
  candidata a Gate 3? Decisão de roadmap; não entra nesta change em nenhum caso e o DoR não espera
  por ela.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** derivada D4 candidata a Gate 3 (T2), sem
  change aberta. Entrou em Fora de escopo.
- **Q4. Limiar de fechamento do GAP-159** para a leitura de A9. O A5 do handoff pede a leitura sem
  fixar limiar. Pergunta acrescentada no refine, não está no handoff.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** sem limiar de efeito: a leitura é
  conferência do recorte (vinculadas em dia com plano visível ≥ 80% em 30 dias, baseline 8/12).
  Entrou em A9, Métrica de sucesso e `tasks.md` 5.1.

Decididas em 2026-12-24 no DoR do init (fundador aprovou as recomendações; achados do Codex e do
spec-reviewer sobre `42303797`):

- **Q7. Atividade triada pelo treinador como não planejada:** não mostrar nada. Entrou em A2 e N8.
- **Q8. Dia só com `DESCANSO` planejado:** não é dia com plano (regra de devido da aderência). Entrou
  em A2, A6 e N9.
- **Q9. Atividade cancelada na origem:** sem estado de vínculo; a lista não muda. Entrou em N10.
- **Q10. Entrada permanente para a lista:** fora desta change, registrada como limite (R4) e derivada.
- **Q11. Métrica 5.1:** denominador alinhado a A2 (Q6, Q7–Q9), prazo D0 + 30 dias com data absoluta
  gravada quando o deploy em `main` acontecer; abaixo de 80% não reprova a change.
- **D1/D6 (engenharia, recomendação aceita):** backend; campo `planLink` no DTO compartilhado,
  preenchido só em `GET /me/treinos`.
- **Q12** (2026-12-24, re-revisão do DoR; fundador aprovou a recomendação revista). Planejado vinculado
  a uma atividade `CANCELADO` **continua ocupado** para A2 e para a 5.1. A primeira resposta ("livre")
  foi revertida no mesmo dia: nada impede dois vínculos ao mesmo planejado (sem unique em
  `treino_planejado_id`, `linkManually` sem guarda, `ManualReconciliationServiceImpl.java:63-104`), mas
  a busca de candidatos exige `tp.treinoRealizado IS NULL` (`TreinoPlanejadoRepository.java:184`) e o
  inverso é `@OneToOne` (`TreinoPlanejado.java:104`): "livre" mandaria o atleta ao treinador num caso
  que o fluxo normal não resolve. Revincular depois de exclusão fica fora (outra change). Entrou em N12
  e `design.md` D5/D7.
- **M1 do DoR (engenharia, 2026-12-24):** atividade vinculada a planejado fora da janela da lista
  mostra o vínculo; a visibilidade do planejado vinculado vem de uma segunda consulta em lote pelos ids
  (D6), com as duas constantes de visibilidade, sem regra em memória.

- **Q5. Ordem na onda** (acrescentada na revisão de 2026-12-21): a change entra na onda agora ou é
  adiada para depois da proposta derivada (alerta antes do fechamento, ROI 1,6, seção 8 do handoff)?
  É a pergunta de fundo do veredito RECONSIDER. Do fundador; não muda o escopo desta change, muda
  quando ela anda.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** entra na 5ª posição, depois das quatro
  P1, sem esperar a derivada. Entrou no Status.
- **Q6. Planejado já vinculado a outra atividade** (acrescentada na revisão de 2026-12-21): em dia
  cujo único planejado visível já está vinculado a outra atividade do atleta, a segunda atividade
  mostra "não vinculada" ou nada? Afeta N7. Pelo espírito do A6 (não cobrar quem não tem o que fazer),
  "nada" é o candidato natural, mas um treino duplo mal conciliado ficaria invisível; decisão do
  fundador.
  **Decidida em 2026-12-21 (fundador, HND-decisoes-onda-atleta-20261221):** nada a mostrar quando o planejado já
  está vinculado a outra atividade. Entrou em N7, A2 e `design.md` D5.

Premissas:

- **P1.** A concentração (63 de 71 atividades em 2 atletas) torna a leitura pós-deploy sensível a
  poucos usuários; ela é lida por tenant e com os números absolutos ao lado da razão.

## Riscos

- **R1.** Exibir o vínculo pode gerar expectativa de correção que a opção A não entrega. Mitigação:
  texto sem promessa de edição, com a linha de orientação ao treinador (A8, Q2 decidida); opção B é outra change.
- **R2.** "Não vinculada" em dia sem plano vira cobrança ao atleta por classificação automática
  (restrição do handoff, seção 6). Mitigação: A6 e A7, com a Q1 decidida (corte do A6).
- **R3.** Calcular "havia treino planejado no dia" fora da regra de visibilidade expõe plano não
  aprovado ou treino em revisão. A regra tem dois níveis (plano e treino); aplicar só o do plano vaza
  treino com `revisaoPendente = true`. Mitigação: N5 e N6, reaproveitando os dois predicados como o
  match manual (`TreinoPlanejadoRepository.java:186-187`).
- **R4.** A lista só é alcançável pela tela de registro (Q10): o atleta que já registrou o dia não
  chega ao vínculo. Mitigação: nenhuma nesta change; derivada registrada em Fora de escopo.
- **R5.** O campo novo vazar para o treinador ou para o prompt do plano pelo DTO compartilhado.
  Mitigação: preenchido só no serviço de `GET /me/treinos`, `NON_NULL` no record, teste de A10.

## Rollback

Reverter o PR. Leitura somente e campo aditivo opcional: o front sem `planLink` não mostra nada, então
reverter só o backend também é seguro.
