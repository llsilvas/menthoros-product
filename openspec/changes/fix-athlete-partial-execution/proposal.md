# Proposal: fix-athlete-partial-execution

**Tamanho:** M · **Trilha:** Full (backend + front; escrita de estado de execução e vínculo; sem
migration de schema se o modelo existente comportar `PARCIAL`, a confirmar no DoR)
**Iniciativa:** INI-04
**Gaps:** GAP-148
**Evidências:** EV-20261205-226, EV-20261205-251, EV-20261205-325, EV-20261205-326,
HND-parcial-execucao-20261220 (adendo do CPO de 2026-12-20,
`menthoros-brain/10-Product/Engineering Handoffs/INI-04/HND-parcial-execucao-20261220.md`)
INI-04 = predicado único de visibilidade e publicação ao atleta (fatia nova). GAP-148 = P1 · CONFIRMED
· FRAGMENTED · HIGH · TWO_ROUTES.
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`

## Status

- Proposta em 2026-12-14 (onda Atleta, decisão de ordenação do fundador).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente (pre-mortem obrigatório pela trilha
  Full).
- Backend conferido em `develop` `18a7ea65`, front em `develop` `8a5d89f6`.
- 2026-12-20: refinada com o handoff HND-parcial-execucao-20261220 (seções 2, 4 e 7). Linhas
  reconferidas em backend `develop` `4596100` e front `develop` `afeb5d7`; ver "Leitores do estado de
  execução". Tamanho e trilha não mudam.
- Gap **não** fecha no merge.

## Problema

`TreinoExecucaoStatus` tem seis estados e `PARCIAL` é um deles (`TreinoExecucaoStatus.java:11`), mas
nenhum fluxo o atribui: o estado existe no enum e não tem escrita.

A tela do treino do dia oferece "Concluí o treino" (`AthleteWorkoutPage.tsx:132`), mas o botão não
fecha o treino planejado: navega para o registro manual pré-preenchido
(`AthleteWorkoutPage.test.tsx:69`), que cria `TreinoRealizado` por `registrarTreinoManualAtleta`
(`TreinoServiceImpl.java:618`). O match desse caminho (`findFirstForManualMatch`,
`TreinoPlanejadoRepository.java:158`) **vincula** ao planejado quando data, tipo e visibilidade batem
(`TreinoServiceImpl.java:654`), mas não muda o estado do planejado, e qualquer diferença de tipo
deixa o realizado sem vínculo. *Correção do refine de 2026-12-20:* a versão anterior desta proposal
dizia que o match não vinculava; o pre-mortem mostrou o contrário. A causa exata dos 46/48 sem
vínculo (tipo divergente, importação, plano não visível) não está medida.

Medido em produção: **46 de 48** treinos realizados sem `treino_planejado_id`. A aderência e o volume
são calculados sobre um estado que não representa o que o atleta fez (E6), e toda decisão do treinador
herda o erro.

### Leitores do estado de execução (reconferido em backend `4596100`)

Hoje os dois leitores do estado de execução discordam, e a discordância aparece assim que o parcial
for gravável:

- **Aderência diária** conta `TreinoRealizado` da data contra `TreinoPlanejado` da data, sem ler
  status (`MetricasAdesaoService.java:97-140`; contagem em `:114-120`, percentual em `:140`). Um
  realizado parcial conta como aderência cheia.
- **Fila de atenção do treinador** conta `PERDIDO` **e** `PARCIAL` como não cumprido
  (`CoachAttentionQueueServiceImpl.java:289`, `CoachAttentionSignalEvaluator.java:143` e `:147`), com a
  razão "N treino(s) não cumprido(s) nos últimos 14 dias (PERDIDO ou PARCIAL)". O handoff citava
  `:237` e `:132` em `20fa9c7f`; o conteúdo é o mesmo, só a linha mudou.

Há um terceiro leitor: o `AdherenceCalculator` conta o planejado com realizado vinculado que entra na
carga como cumprido inteiro, nas leituras de quatro semanas, semanal e de progressão
(`AdherenceCalculator.java:72`, `:106`, `:153`).

Resultado: o mesmo treino parcial vira aderência cheia no painel e "não cumprido" na fila.

Outros fatos que restringem a solução:

- **Importação não conhece o planejado.** `IntervalsIcuActivityMapper.map` carimba `REALIZADO` em
  toda atividade (`IntervalsIcuActivityMapper.java:87`). Não existe critério de parcial por
  importação em lugar nenhum; a escrita de `PARCIAL` pela importação não é verificável sem um.
- **O relato completo do atleta só existe no log manual.** Ele grava `percepcaoEsforco`, `nivelDor`,
  `nivelFadiga`, `qualidadeSonoNoiteAnterior` e `nivelRecuperacao` (`TreinoServiceImpl.java:645-650`).
  Existe um relato posterior, o "Como foi?" (`FeedbackTreinoInputDto`), mas ele leva só RPE, sensações
  e comentário, sem os quatro sinais. O readiness lê o RPE do último `TreinoRealizado` por data
  (`AtletaProgressServiceImpl.java:176-182`), sem desempate entre sessões do mesmo dia e sem exigir RPE
  preenchido; com check-in no dia, o score vem do check-in e o RPE só aparece como fator.
- **O pulo do dia sobrescreve o parcial.** `AtletaTreinoHojeServiceImpl.java:67` recusa o pulo só em
  `REALIZADO`/`CONCLUIDO`; um `PARCIAL` viraria `PERDIDO`. O fechamento semanal e a marcação em lote
  filtram `PENDENTE` (`EncerramentoSemanaServiceImpl.java:190`, `TreinoServiceImpl.java:493`) e não têm
  esse problema.
- **Hipótese (não medida):** conclusões parciais serão minoria dos treinos.

Leitura refutada que a spec não deve repetir: a afirmação de que a tela só oferecia pular está errada
no `develop` atual — o botão existe; o defeito é o destino dele.

## Escopo

- "Concluí o treino" fecha o treino planejado da data: grava `REALIZADO` e o vínculo ao
  `TreinoRealizado` da conclusão, em vez de navegar ao log manual.
- Execução parcial passa a ser gravável a partir da tela, com `PARCIAL`. A representação do parcial
  (só o estado, ou estado + fração) é a pergunta aberta Q1.
- Importação: ou ganha critério de parcial declarado, ou a spec declara que ela não grava `PARCIAL`
  e só vincula (pergunta aberta Q3; A8 aceita qualquer das duas, desde que declarada). No caminho "só
  vínculo", a importação passa a gravar o vínculo ao planejado aprovado da data: isso é escrita nova e
  está nas tasks.
- A spec declara qual leitor do estado de execução manda para o parcial e quanto ele vale (pergunta
  aberta Q2; A7).
- O registro manual continua existindo para o treino avulso e, quando casar com um planejado, segue
  a regra de visibilidade canônica, que tem **dois níveis** e o match já aplica os dois
  (`TreinoPlanejadoRepository.java:153-154`): plano visível (`PlanoSemanalRepository.VISIVEL_AO_ATLETA`:
  `APROVADO`, ou `AGUARDANDO_REVISAO` reaberto) **e** treino fora de revisão
  (`TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA`: `revisaoPendente = false`).
- O pulo do dia passa a recusar treino em `PARCIAL` (transição `PARCIAL → PERDIDO` proibida).

## Fora de escopo

- Não altera fórmula de aderência nem de volume. **Exceção quase certa:** hoje a aderência conta o
  parcial como cheio e a fila como não cumprido, então A7 só passa se um leitor mudar. A única saída
  sem exceção seria a Q2 aceitar a divergência, o que contradiz a meta "divergência = 0" da Métrica de
  sucesso. A7 e esta linha dependem uma da outra: a resposta à Q2 vem antes do DoR e diz qual leitor é
  a exceção; sem ela a change não entra em implementação.
- Não separa o sinal de atenção do parcial do de `PERDIDO` (proposta derivada do handoff, seção 8,
  candidata a Gate 3, fora desta change).
- Não mexe no fechamento semanal (GAP-149) nem na visibilidade do vínculo (GAP-159).
- Não cria estado novo no enum e não faz backfill dos 46 realizados.
- Não mexe no app do treinador.

## Critérios de aceite

- **A1.** Com o treino planejado de hoje aprovado, "Concluí o treino" grava `REALIZADO` no planejado
  e vínculo ao realizado; a tela não navega para o log manual.
- **A2.** O treino concluído aparece em aderência e volume pelo vínculo novo, não por inferência.
- **A3.** Execução parcial grava `PARCIAL` com a representação decidida no DoR, e a tela mostra o
  estado parcial em vez de PENDENTE ou REALIZADO. Declarar parcial não custa mais passos que declarar
  completo e não empurra para "pulei" (handoff, seção 3): se o parcial for desconfortável, o atleta
  declara completo e a aderência continua inflada para o treinador.
- **A4.** Registro manual de treino avulso (sem planejado correspondente) continua funcionando igual.
- **A5.** Treino fora da regra de visibilidade canônica não recebe vínculo pelo match manual nem pela
  conclusão: plano fora de `VISIVEL_AO_ATLETA` (nunca aprovado, `REJEITADO`, ou `AGUARDANDO_REVISAO`
  sem reabertura) **ou** treino com `revisaoPendente = true` (`TREINO_VISIVEL_AO_ATLETA`). Plano
  reaberto em `AGUARDANDO_REVISAO` continua visível, e seus treinos sem revisão pendente aceitam a
  conclusão.
- **A6.** Teste assere o vínculo novo em banco (não só o status), e a ausência de vínculo em plano não
  aprovado.

Critérios de produto do handoff HND-parcial-execucao-20261220 (seção 4; lá numerados A1 a A4,
renumerados aqui para não colidir):

- **A7** (HND A1). Para um mesmo treino `PARCIAL`, aderência e sinal de atenção do treinador não se
  contradizem; a spec diz qual leitor manda e quanto o parcial vale. Verifica-se com um treino parcial
  conferido nos dois leitores, com valor fixado: um parcial de 50% resulta em um número definido na
  aderência do dia e em uma classificação definida na fila (os dois valores saem das respostas Q1 e Q2).
- **A8** (HND A2). A importação do relógio tem critério de parcial declarado, **ou** a spec declara que
  a importação não grava `PARCIAL` (só vínculo). Verifica-se com atividade importada no dia de treino
  planejado.
- **A9** (HND A3). "Concluí o treino" em um toque mantém um passo para o relato do atleta (RPE e
  dor/fadiga/sono/recuperação); realizado criado por conclusão direta não fica sem chance de receber
  RPE. Verifica-se com uma conclusão direta e o readiness do dia seguinte. Sem RPE, o readiness mostra
  o fator como ausente, não como zero.
- **A10** (HND A4). A spec declara a leitura de verificação pós-deploy do GAP-148 (taxa de realizados
  com vínculo ao planejado; taxa semanal de `PARCIAL`) e o limiar que fecha o gap. O limiar é decisão
  do fundador (Q6); a leitura e as consultas ficam na `## Validação pós-deploy` do `tasks.md`. O
  denominador conta só realizados com `data_treino` a partir do deploy em `main` **e em dia com
  treino planejado visível ao atleta**: sem backfill, o histórico não muda e diluiria a taxa; e
  atividade em dia sem plano não tem com o que vincular (59 de 63 sem vínculo em 90 dias, medido pelo
  CPO em 2026-12-20, HND-vinculo-atividade-20261220).

## Cenários negativos

- **N1.** Plano fora da regra de visibilidade na data: "Concluí o treino" não vincula nem altera o
  plano. Cobrir nunca aprovado, rejeitado e reaberto (com treino editado e não editado).
- **N2.** Dois cliques em "Concluí o treino": um único `TreinoRealizado` e um único vínculo.
- **N3.** Treino já pulado: não oferece concluir.
- **N4.** Atividade importada do relógio no mesmo dia do planejado: não duplica vínculo nem realizado.
- **N5.** Falha no meio da escrita: nenhum estado parcial persistido.
- **N6.** Atleta sem plano na data: comportamento atual do registro manual preservado.
- **N7.** Treino de prova concluído: campos de prova seguem como estão hoje.
- **N8.** Treino em `PARCIAL`: o pulo do dia é recusado.

## Métrica de sucesso

Do handoff (seção 3), medida depois do deploy:

- taxa de realizados com vínculo ao planejado, **só em dia com treino planejado**. Baseline recortado:
  8 de 12 nos 90 dias até 2026-12-20 (8 vinculados + 4 em dia planejado sem vínculo; as outras 59
  atividades sem vínculo caíram em dia sem plano). A razão bruta antiga (2/48 em 2026-12-05; 8/71 em
  2026-12-20) mede sobretudo dias sem plano e não serve de baseline;
- taxa semanal de `PARCIAL` entre os planejados da semana;
- divergência entre aderência e fila em dia com treino parcial = 0.

O gap não fecha no merge: fecha quando a leitura pós-deploy passar do limiar da Q6.

## Open Questions & Assumptions

Do handoff, seção 7. Nenhuma vira critério de aceite: cada resposta muda o texto dos critérios
acima, não os substitui. Todas são do fundador.

- **Q1. Representação do parcial:** estado + fração (etapas concluídas ou duração feita ÷ planejada),
  ou só o estado? Recomendação do CPO: estado + fração; a aderência lê a fração e a fila separa parcial
  de perdido. Substitui a antiga decisão 0.2. Pelo HND-pulo-declarado-20261220, esta resposta fixa
  também o vocabulário de estado da onda Atleta (`fix-weekly-close-jump-reason` e
  `fix-analysis-block-reason` mexem no mesmo terreno); a recomendação ali é não criar valor novo no
  enum quando o estado puder ser derivado.
- **Q2. Qual leitor manda:** o mesmo treino parcial conta em aderência, na fila, ou em ambos? Ligada à
  exceção do "Fora de escopo". Vale para os três leitores: `MetricasAdesaoService`, a fila e o
  `AdherenceCalculator` (quatro semanas, semanal e progressão).
- **Q3. Importação:** cortar do escopo desta change (só o vínculo) ou definir critério de parcial?
  Recomendação do CPO: cortar e deixar só o vínculo.
- **Q4. Conclusão direta:** o passo de RPE/wellness fica na mesma tela? Se for passo posterior, o
  "Como foi?" existente precisa passar a aceitar os quatro sinais de wellness.
- **Q5. Fora do DoR.** A proposta derivada (handoff, seção 8: separar o sinal de atenção do parcial)
  vira candidata a Gate 3? É decisão de roadmap, não entra nesta change em nenhum caso, e o DoR não
  espera por ela.
- **Q6. Limiar de fechamento do GAP-148** para a leitura de A10. Pergunta derivada de A4 do handoff,
  que pede o limiar sem fixá-lo. Inclui confirmar o recorte do denominador (só realizados a partir do
  deploy).
- **Q7. Quem declara o parcial:** o atleta marca na tela, ou o sistema infere (duração feita contra a
  planejada)? Muda a tela de A3 e o atrito. Pertence à mesma decisão da Q1. Pergunta acrescentada no
  refine, não está no handoff.
- **Q8. O treinador vê o parcial e a fração na leitura do atleta** (o app do treinador está fora de
  escopo)? Sem isso, o ganho exception-first aparece só na fila. Resposta aceitável: adiar. Pergunta
  acrescentada no refine, não está no handoff.

Premissas:

- **P1** (hipótese do handoff): parcial é minoria; não medido. Se não for, a escolha da Q1 pesa mais.
- **P2:** o modelo existente comporta a fração sem migration. A confirmar na 0.3; se não comportar,
  a migration entra nesta change (schema aditivo) e o tamanho continua M.

## Riscos

- **R1.** Escrita no caminho de conclusão afeta aderência e volume de quem já concluiu. Mitigação: sem
  backfill nesta change; o histórico não muda.
- **R2.** `PARCIAL` sem representação de "quanto" vira rótulo opaco. Mitigação: Q1 decidida antes de
  codar.
- **R3.** Gravar o parcial sem resolver os leitores faz aderência e fila se contradizerem no mesmo
  treino. Mitigação: A7 e Q2 antes do DoR.
- **R4.** Conclusão em um toque cria realizado sem RPE e degrada o readiness. Mitigação: A9.

Pre-mortem (Codex, 2026-12-20, conferido no código em `4596100`):

- **R5. Conclusão e importação geram dois realizados.** A importação persiste antes da conciliação
  (`IntervalsIcuActivityPersister.java:65`), e a seleção de candidato descarta planejado já ocupado
  (`CandidateSelector.java:75`); no Garmin, a conciliação roda depois do commit
  (`FitWorkoutReconciliationListener.java:37`). Concluir e depois importar deixa dois realizados mesmo
  sem corrida. Mitigação: definir a identidade da sessão e a fusão entre fontes (relato do atleta +
  dados do relógio); testar as duas ordens, a concorrência e a falha da conciliação Garmin. Data igual
  não basta para identificar duplicata.
- **R6. N2 não vem de graça.** O `save` sem `externalId` não deduplica, e o `@Version` do planejado dá
  rollback/409, não "devolve a conclusão existente". Mitigação: idempotência por planejado, devolvendo
  o realizado vencedor; testar duas transações reais e o retry após resposta perdida.
- **R7. RPE gravado e não lido.** O readiness pega o último realizado por data sem desempate nem
  filtro de RPE. Mitigação: seleção determinística do RPE; testar vários realizados no dia, ausência de
  relato e presença de check-in; distinguir "RPE como fator" de "RPE altera o score".
- **R8. A7 corrigido em dois leitores e quebrado no terceiro.** Mitigação: Q2 cobre o
  `AdherenceCalculator`; teste do mesmo parcial em cada saída.
- **R9. Pulo apaga o parcial.** Mitigação: N8 e transição proibida no backend; preservar o filtro
  `PENDENTE` do lote; testar conclusão concorrente com o fechamento semanal.
- **R10. Fração sem definição.** Duração zero significa "não prescrita"
  (`AtletaTreinoHojeServiceImpl.java:96`) e a importação usa tempo em movimento ou zero
  (`IntervalsIcuActivityMapper.java:92`). Mitigação: na Q1, definir unidade, numerador, denominador,
  ausência e limites; se a fração não for derivável, migration aditiva (P2).

## Rollback

Reverter o PR. Sem migration de schema se o modelo comportar `PARCIAL`; o vínculo novo é aditivo.
