# Proposal: fix-athlete-activity-link-visibility

**Tamanho:** S · **Trilha:** Full (backend + front; leitura do vínculo atividade↔planejado para o
atleta)
**Iniciativa:** INI-04
**Gaps:** GAP-159
**Evidências:** EV-20261205-256, EV-20261205-257, EV-20261205-342,
HND-vinculo-atividade-20261220 (adendo do CPO de 2026-12-20,
`menthoros-brain/10-Product/Engineering Handoffs/INI-04/HND-vinculo-atividade-20261220.md`)
INI-04 = predicado único de visibilidade e publicação ao atleta. GAP-159 = P2 · CONFIRMED ·
FRAGMENTED · HIGH · TWO_ROUTES.
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente.
- **Decisão pendente do fundador (P-01, agora Q1):** o atleta apenas **vê** o vínculo (opção A), vê e
  **contesta** (opção B, que exige endpoint de escrita e fila do treinador — outra classe de change),
  ou vê com o corte do A6 (opção A com corte). Sem a decisão, a change fica em rascunho.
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
  pergunta de ordem (Q5). O estado da change não muda: segue em rascunho, `NOT_GRANTED`, sem arquivar.
  Achados da revisão incorporados: Q5, sinal indireto na métrica, A2 × A6 coerentes, superfície
  nomeada (D4), cenários N6 e N7 e a visibilidade em dois níveis (pre-mortem).

## Problema

O atleta não vê o vínculo entre a atividade importada e o treino planejado, e não tem como corrigi-lo.

- O DTO que o atleta lê para as próprias atividades, `TreinoRealizadoOutputDto`, não tem campo de
  treino planejado nem de conciliação (busca por `treinoPlanejado`/`reconciliation` no arquivo: 0
  ocorrências em `4596100`). Ele sai em `GET /api/v1/atletas/me/treinos`
  (`AtletaTreinoController.java:182`, lista; mapeado por `TreinoMapper.java:271`).
- *Correção do refine de 2026-12-20:* a versão anterior dizia que **nenhum** DTO de leitura do atleta
  expunha o vínculo. Existe o caminho inverso: `GET /api/v1/planos/{id}` aceita `ATLETA`
  (`PlanoTreinoController.java:79-80`, só plano `APROVADO`, só o plano atual, dono conferido) e cada
  `TreinoPlanejadoOutputDto` traz `treinoRealizadoId` (`TreinoPlanejadoOutputDto.java:102`). O front já
  usa esse caminho para o card de compartilhamento (`useShareWorkout.ts:75-86`). Não cobre semana
  anterior nem a lista de atividades.
- *Correção do refine de 2026-12-20:* o handoff diz que `/me/treinos/hoje`
  (`AtletaTreinoController.java:83`) também devolve `TreinoRealizadoOutputDto`; em `4596100` ele
  devolve `TreinoHojeDto` (o planejado de hoje, `:96`). Só a lista `:182` é leitura de atividade.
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

## Escopo (opção A; o corte do A6 depende da Q1)

- **Superfície (revisão de 2026-12-21, `design.md` D4):** o atleta não tem tela de detalhe da
  atividade. A única leitura das próprias atividades é o item da lista `RecentTrainingsList`, na página
  `/athlete/training/log` (`ManualTrainingFormPage.tsx:181`, alimentada por `GET /me/treinos` com
  janela de 7 dias via `useManualTraining(7)`); o item não é clicável. O `WorkoutDetailDrawer` de
  `/athlete/plan` parte do planejado do plano atual, não da atividade. Decisão desta change: o
  planejado correspondente e o estado aparecem **no item da lista**; não se cria tela de detalhe.
  Conferido em front `develop` `afeb5d7`.
- Exibir no item da atividade do atleta o treino planejado correspondente (data e tipo) quando
  houver vínculo e o planejado for visível ao atleta nos dois níveis (ver N5).
- Exibir o estado "não vinculada" nos termos de A2/A6, conforme a Q1.
- Leitura apenas: nenhum endpoint novo de escrita, nenhuma mudança de papel.

## Fora de escopo

- Contestação/correção pelo atleta (opção B).
- Alterar os endpoints de conciliação existentes ou afrouxar `hasAnyRole`.
- Alterar a regra de conciliação ou fazer backfill dos realizados sem vínculo.
- **Alerta antes do fechamento semanal** (handoff, seção 8): treino planejado cujo dia tem atividade
  importada sem vínculo vira sinal na fila do treinador antes de fechar como `PERDIDO`. Hoje `elegiveis`
  (`EncerramentoSemanaServiceImpl.java:188`, conferido em `4596100`) fecha só pelo status. Medido: 3
  dos 30 `PERDIDO` tinham atividade sem vínculo no mesmo dia. **Candidata a Gate 3** (ROI do CPO 1,6);
  não entra nesta change em nenhum caso (Q3).

## Critérios de aceite

- **A1.** Atividade vinculada mostra o estado e o planejado correspondente.
- **A2** (conforme Q1). Atividade sem vínculo **em dia com treino planejado visível ao atleta** (dois
  níveis, ver N5) mostra o estado "não vinculada" de forma explícita. Reescrito na revisão de
  2026-12-21 para ficar coerente com A6: A2 não fala mais de dia sem plano. Se a Q1 for "A" pura, A6
  sai e A2 volta a valer para toda atividade sem vínculo; a opção B segue na Q1.
- **A3.** Nenhum endpoint novo de escrita; os endpoints existentes mantêm `hasAnyRole` atual.
- **A4.** A resposta do atleta não expõe dado de outro atleta (tenant e atleta do principal).

Critérios de produto do handoff HND-vinculo-atividade-20261220 (seção 4; lá numerados A1 a A5,
renumerados aqui para não colidir):

- **A5** (HND A1). Atividade vinculada a treino planejado do próprio atleta mostra o planejado
  correspondente com **data e tipo**, não só "vinculado". Verifica-se com cenário com vínculo.
- **A6** (HND A2; regra-base recomendada, conforme Q1). "Não vinculada" só aparece quando havia, no
  mesmo dia, treino planejado do atleta visível nos **dois níveis**: plano em
  `PlanoSemanalRepository.VISIVEL_AO_ATLETA` **e** treino fora de revisão
  (`TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA` = `tp.revisaoPendente = false`,
  `TreinoPlanejadoRepository.java:21`; o match manual já aplica os dois em `:153-154`). Dia sem esse
  treino não é exibido como falta de vínculo. Verifica-se com atividade em dia sem planejado.
- **A7** (HND A3). Nenhum estado interno de conciliação (`NAO_PLANEJADO`, `AMBIGUO`, `PENDENTE`, nem
  os demais valores de `ReconciliationStatus`) é exibido ao atleta: o DTO do atleta não carrega o enum
  e o texto da tela não o reproduz. Verifica-se por revisão de DTO e texto, com teste.
- **A8** (HND A4). Se o estado "não vinculada" aparecer, o atleta tem uma saída (orientação para falar
  com o treinador) **ou** a spec declara explicitamente que o estado é informativo. A forma é a Q2.
- **A9** (HND A5). A spec registra a leitura pós-deploy do GAP-159 **re-cortada** (vinculadas / em dia
  com treino planejado sem vínculo), não a razão bruta 8 de 71. A leitura e a consulta ficam na
  `## Validação pós-deploy` do `tasks.md`; o limiar é a Q4.

## Cenários negativos

- **N1.** Atividade importada com vínculo apontando para planejado de outro atleta: nada é exposto.
- **N2.** Planejado removido: a atividade não mostra planejado e não dá erro. Com o corte do A6, o dia
  deixa de ter plano e o estado "não vinculada" não aparece (conforme Q1).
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
  do atleta (acrescentado na revisão de 2026-12-21; conforme Q6): o planejado não é atribuído à
  segunda atividade. Se ela mostra "não vinculada" ou nada é a Q6.

## Métrica de sucesso

Do handoff (seção 3), lidas em produção, por tenant:

- atividades vinculadas: **8 de 71** (90 dias até 2026-12-20);
- atividades em dia com treino planejado e sem vínculo: **4 de 71** (mesma janela).

**Esta change não move esses números:** ela só mostra ao atleta o vínculo que já existe; não muda a
conciliação nem faz backfill. A leitura pós-deploy (A9) serve para confirmar que o estado exibido
corresponde ao re-corte, não para medir melhora.

**Sinal indireto candidato** (acrescentado na revisão de 2026-12-21; **a forma de medir é a
confirmar**): o que indicaria que mostrar o vínculo serviu ao atleta e ao treinador. Candidatos: (a)
atletas que abrem a lista de atividades (`/athlete/training/log`) depois do deploy, contra antes; (b)
pedidos do atleta ao treinador sobre vínculo/aderência de uma atividade (mensagem no chat do
treinador ou relato do treinador). Hoje não há evento de navegação nem marcação de mensagem que meça
(a) ou (b); escolher o sinal e o jeito de medir é parte da Q5/Q4, e só então ele entra na
`## Validação pós-deploy`.

## Open Questions & Assumptions

Do handoff, seção 7. Nenhuma vira critério de aceite: cada resposta muda o texto dos critérios acima.
Todas são do fundador.

- **Q1. P-01:** opção A (ver), opção B (ver e contestar) ou A com o corte do A6 (não exibir "não
  vinculada" em dia sem plano)? Recomendação do CPO: **A com o corte**; B é outra classe de change
  (endpoint de escrita + fila do treinador) e o número medido (4 de 71) não a justifica. O ROI de 0,85
  e o "não fazer agora nesta forma" (ver Status) referem-se ao recorte sem o corte. A resposta resolve
  o conflito A2 × A6 e o texto de N2.
- **Q2. Saída do atleta:** o atleta pode avisar o treinador que a atividade não foi vinculada, sem
  endpoint novo (uma linha de orientação no estado "não vinculada")? Recomendação do CPO: sim. Se não,
  a spec declara o estado como informativo (A8).
- **Q3. Fora do DoR.** A proposta derivada (handoff, seção 8: alerta antes do fechamento) vira
  candidata a Gate 3? Decisão de roadmap; não entra nesta change em nenhum caso e o DoR não espera
  por ela.
- **Q4. Limiar de fechamento do GAP-159** para a leitura de A9. O A5 do handoff pede a leitura sem
  fixar limiar. Pergunta acrescentada no refine, não está no handoff.

- **Q5. Ordem na onda** (acrescentada na revisão de 2026-12-21): a change entra na onda agora ou é
  adiada para depois da proposta derivada (alerta antes do fechamento, ROI 1,6, seção 8 do handoff)?
  É a pergunta de fundo do veredito RECONSIDER. Do fundador; não muda o escopo desta change, muda
  quando ela anda.
- **Q6. Planejado já vinculado a outra atividade** (acrescentada na revisão de 2026-12-21): em dia
  cujo único planejado visível já está vinculado a outra atividade do atleta, a segunda atividade
  mostra "não vinculada" ou nada? Afeta N7. Pelo espírito do A6 (não cobrar quem não tem o que fazer),
  "nada" é o candidato natural, mas um treino duplo mal conciliado ficaria invisível; decisão do
  fundador.

Premissas:

- **P1.** A concentração (63 de 71 atividades em 2 atletas) torna a leitura pós-deploy sensível a
  poucos usuários; ela é lida por tenant e com os números absolutos ao lado da razão.

## Riscos

- **R1.** Exibir o vínculo pode gerar expectativa de correção que a opção A não entrega. Mitigação:
  texto sem promessa de edição (A8/Q2); opção B é outra change.
- **R2.** "Não vinculada" em dia sem plano vira cobrança ao atleta por classificação automática
  (restrição do handoff, seção 6). Mitigação: A6, A7 e Q1 antes do DoR.
- **R3.** Calcular "havia treino planejado no dia" fora da regra de visibilidade expõe plano não
  aprovado ou treino em revisão. A regra tem dois níveis (plano e treino); aplicar só o do plano vaza
  treino com `revisaoPendente = true`. Mitigação: N5 e N6, reaproveitando os dois predicados como o
  match manual (`TreinoPlanejadoRepository.java:153-154`).

## Rollback

Reverter o PR. Leitura somente.
