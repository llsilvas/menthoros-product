# Proposal: add-retroactive-race-from-activity

**Tamanho:** L · **Trilha:** Full (backend + front; contrato de API, migration e dado de lesão)
**Iniciativa:** nenhuma — caso real de produção de 31/12/2026, sem INI do g5
**Gaps:** nenhum
**Decisões:** D-A1 a D-A3 e D-T1 a D-T6 (fundador, 2027-01-02; ver "Decisões do fundador")
**Evidências:** `artifacts/prototypes/prova-fora-do-plano/BRIEF.md` (medição em produção, 31/12/2026);
protótipo aprovado no canvas "Prova fora do plano" (<https://claude.ai/artifact/67D2szgUZyStRWWoeB8ini>)

## Status

- Proposta em 2027-01-02.
- Q1, Q2 e Q3 respondidas em 2027-01-02 (ver "Respostas às Open Questions"); Q4 e Q5 decididas no mesmo dia (D-T9, D-T10).
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. Pre-mortem feito e código reconferido em
  2027-01-02. DoR pendente das distâncias da Carla (0.6) e da medição de duplicatas (0.7).
- Código conferido em `develop`: backend `ccbfe82`, front `d68aae3`.
- Onde o protótipo HTML em `artifacts/prototypes/` diverge desta spec, vale a spec. O HTML é anterior às
  decisões de 2027-01-02.

## Problema

Carla Oliveira e Leandro Silva correram a São Silvestre em 31/12 sem prova cadastrada. O Garmin importou a
atividade como treino contínuo avulso (`NAO_PLANEJADO`, sem `treino_planejado_id`) e:

1. **O treinador não vê a corrida na semana.** `PlanoVigenteDto` só leva treinos planejados
   (`CoachAthleteProfileServiceImpl.resolverPlanoVigente`). Para a Carla a semana mostra 7,0 de 11,2 km,
   quando ela correu 22,5 km, 200% do plano, voltando de pubalgia.
2. **O treinador não tem como registrar que foi prova.** O `POST /atletas/{id}/provas` não serve: além de a
   spec `prova-crud` exigir data futura, `criarProva` chama `aplicarProvaEmSemanaExistente`, que insere um
   treino `PROVA` na semana, muda o volume planejado e reabre a revisão de plano aprovado. E nada liga a
   prova à atividade que já existe.
3. **O atleta não abre a própria atividade.** Não há tela de detalhe; a única lista fica em
   `/athlete/training/log`, e o item não é clicável (`fix-athlete-activity-link-visibility`, D4 e R4).

## O que muda

**Fatia A — treinador**

- A semana vigente mostra as atividades fora do plano e soma o volume realizado de verdade.
- Ação "É uma prova?" cria a prova já concluída e vinculada à atividade, sem tocar no plano.
- Alerta quando o atleta tem lesão ativa ou recente e a semana passa do plano em mais de 20%.

**Fatia B — atleta**

- "Treinos recentes" na Home, com itens clicáveis.
- Tela de detalhe da atividade: resumo, parciais por km, zonas, trajeto e análise.
- "Não planejado" passa a ser mostrado ao atleta.
- "Minhas provas" mostra tempo, distância e pace, com link para a atividade.

As fatias são entregáveis em PRs separados. A fatia B depende da A só no selo "Prova" e no link da prova.

## Decisões do fundador (2027-01-02)

- **D-A1.** Lista de recentes na Home do atleta: aprovada.
- **D-A2.** O atleta também vê que a atividade não foi planejada. **Revê a Q1 (corte do A6), a N8 e a N9**
  de `fix-athlete-activity-link-visibility`, decididas em 21 e 24/12/2026: dia sem treino planejado deixa de
  ficar sem estado. O texto é informativo, sem tom de alerta nem cobrança.
- **D-A3.** As parciais são agrupadas por km, no backend.
- **D-T1.** Distância é arredondada, não truncada, em uma casa: 15,452 km aparece como 15,5 e a semana de
  22,452 como 22,5. É o que `formatKmPt` já faz.
- **D-T2.** `TipoProva` não muda. A verificação pedida mostrou que o enum (`CORRIDA_RUA`, `TRAIL`, `MEIA`,
  `MARATONA`) cobre o caso: o dialog pergunta o terreno e deriva o tipo pela distância, como o formulário do
  atleta (`tipoProvaDerivado`). Distância livre usa `CUSTOMIZADA` + `distanciaKm`.
- **D-T3.** Sem confirmação, não é prova. Nada é gravado e não existe ação "Não é prova".
- **D-T4.** Com lesão, a semana acima do plano alerta o treinador. Confirmar a prova não remove o alerta.
- **D-T5.** "Com lesão" = lesão ativa **ou** liberada dentro da janela recente já usada pelo planner
  (`planner-engine.injury.recent-window-days`, padrão 30 dias).
- **D-T6.** O limite é 20% acima do volume planejado, configurável. É ponto de partida para calibrar.

- **D-T7.** "É uma prova?" só aparece em atividade de 5 km ou mais, na semana e em Treinos recentes.
- **D-T8.** Atividade com conciliação pendente (`AMBIGUO` ou `PENDENTE`) conta no volume realizado, mas só pode
  virar prova depois de conciliada.
- **D-T9 (Q4).** O treinador resolve a conciliação pendente no próprio item, com "Não era o treino do plano".
  A única tela de conciliação é `/reconciliacao`, restrita a `ADMIN` (`App.tsx`), e sem essa saída uma prova
  real em `AMBIGUO` nunca poderia ser confirmada. O endpoint já existe e aceita `TECNICO`.
- **D-T10 (Q5).** O alerta de lesão continua depois que a semana vira, enquanto a última atividade fora do plano
  da semana anterior estiver na janela de Treinos recentes (hoje e os 6 dias antes). O texto diz a que semana se
  refere.

## Capabilities

### New

- `retroactive-race`: criar prova concluída a partir de atividade fora do plano.
- `coach-week-executed-volume`: atividades fora do plano, volume realizado e alerta de lesão na semana.
- `athlete-activity-detail`: lista de recentes na Home, detalhe da atividade e resultado em Minhas provas.

### Modified

- `athlete-activity-link-visibility`: estado "não planejado". A capability ainda não é canônica: está em
  `changes/fix-athlete-activity-link-visibility`, mergeada e em validação. Ver Dependências.

## Critérios de aceite

Os cenários completos estão em `specs/`. Cada critério abaixo é verificável por teste.

| # | Critério |
|---|---|
| `T1` | **Given** uma atividade sem vínculo na semana vigente, **When** o treinador abre o perfil, **Then** ela aparece no dia dela com distância, tempo, pace, FC, subida, esforço e fonte |
| `T2` | **Given** 7,0 km vinculados e 15,452 km avulsos, **Then** a semana mostra 22,5 km realizados de 11,2, com as duas parcelas separadas |
| `T3` | **Given** a atividade avulsa, **When** o treinador confirma a prova, **Then** existe uma prova `CONCLUIDA`, `foiRealizada = true`, não alvo, com o tempo da atividade e vinculada a ela |
| `T4` | **When** a prova é confirmada, **Then** treinos planejados, volume planejado, `reviewStatus` e sincronização com o relógio ficam idênticos |
| `T5` | **Given** distância informada que diverge mais de 3% da atividade, **Then** o dialog avisa e continua permitindo confirmar |
| `T6` | **When** o treinador fecha o dialog sem confirmar, **Then** nenhuma escrita acontece |
| `T7` | **Given** a atividade já é prova, ou já existe prova não cancelada do atleta na data, **When** confirma, **Then** recebe 409 e nada é criado |
| `T8` | **Given** lesão ativa ou liberada há até 30 dias e realizado > planejado × 1,20, **Then** o alerta aparece, antes e depois de confirmar a prova |
| `T9` | **Given** atleta sem lesão ativa nem recente, **Then** não há alerta em nenhum volume |
| `T10` | **Given** prova criada por esta ação, **Then** ela não entra na inferência de pace limiar nem na projeção de prova (Q1) |
| `T11` | **Given** atividade elegível fora do plano dos últimos 7 dias, **When** o treinador abre o perfil, **Then** ela aparece em "Treinos recentes" com "É uma prova?", o mesmo dialog da semana e o mesmo endpoint, e some a ação depois de confirmada |
| `T12` | **Given** atleta com lesão ativa registrada no cadastro e sem nenhum evento de lesão, **Then** o alerta da T8 dispara (Carla em produção) |
| `T13` | **Given** atividade fora do plano com menos de 5 km, **Then** ela aparece e conta no volume, sem "É uma prova?", na semana e em Treinos recentes |
| `T14` | **Given** atividade `AMBIGUO` ou `PENDENTE`, **Then** ela conta no volume, mostra "Conciliação pendente" e não oferece "É uma prova?" |
| `T15` | **Given** atividade com conciliação pendente, **When** o treinador toca "Não era o treino do plano", **Then** ela passa a "Não planejado" e, com 5 km ou mais, oferece "É uma prova?" |
| `T16` | **Given** prova criada a partir de atividade, **When** o treinador tenta marcá-la como prova-alvo, **Then** recebe 422, e a prova-alvo e a temporada atuais não mudam |
| `T17` | **Given** o plano da semana seguinte já foi gerado, **When** o treinador abre o perfil, **Then** o alerta da semana de hoje continua visível |
| `T19` | **Given** a semana anterior passou do limite e sua última atividade fora do plano foi há até 6 dias, **When** o treinador abre o perfil, **Then** o alerta aparece com o período daquela semana; no 7º dia, não aparece mais |
| `T18` | **Given** prova confirmada no mesmo dia da corrida, **When** o próximo plano é gerado, **Then** ela não entra como prova por vir |
| `B1` | **When** o atleta abre a Home, **Then** vê até 3 treinos recentes e cada um abre o detalhe |
| `B2` | **Given** atividade em dia sem treino devido, **Then** o atleta vê "Não planejado"; depois de confirmada como prova, vê "Prova" |
| `B3` | **Given** atividade com parciais, **Then** o detalhe mostra uma linha por km e a última com o trecho que sobra |
| `B4` | **Given** atividade sem parciais, sem zonas ou sem GPS, **Then** só a seção que falta explica o motivo; o resto da tela funciona |
| `B5` | **Given** id de atividade de outro atleta ou tenant, **Then** 404 |
| `B6` | **Given** prova concluída vinculada, **Then** "Minhas provas" mostra tempo, distância, pace e "Ver atividade" |

## Cenários negativos

- **N1.** Atleta tenta confirmar prova pelo endpoint do treinador: 403.
- **N2.** Atividade de outro tenant ou de outro atleta da URL: 404, sem revelar existência.
- **N3.** Atividade vinculada a treino planejado: 422. O caminho é a prova no plano, que já existe.
- **N10.** Atividade `AMBIGUO` ou `PENDENTE` enviada ao endpoint: 422, mesmo que a tela não ofereça a ação.
- **N4.** Atividade cancelada na origem (`CANCELADO`): não entra na semana, na soma nem na lista do detalhe,
  e não pode virar prova (422).
- **N5.** Dois cliques ou duas abas: uma prova só. A unicidade é do banco, não só da tela.
- **N6.** Plano da mesma semana regerado depois da confirmação: a prova retroativa não vira treino `PROVA`.
- **N7.** Atividade apagada depois: a prova permanece concluída, sem link, e continua fora da inferência.
- **N8.** Há planejado no dia que o atleta não pode ver (plano em revisão): o atleta não vê "Não planejado",
  porque seria falso, nem recebe pista do plano oculto.
- **N9.** Semana sem volume planejado: sem percentual e sem divisão por zero.

## Fora de escopo

- Alertar atleta lesionado que não tem plano na semana: não existe volume planejado para comparar.
- Sugerir automaticamente que uma atividade parece prova.
- O atleta confirmar a própria atividade como prova.
- Notificar o atleta quando o treinador confirma.
- Levar o alerta de lesão para a fila de atenção (`MotivoAtencao`). Aqui ele vive na semana do perfil.
- Ajustar o treino seguinte sozinho. O alerta só leva à edição que já existe.
- Vincular a atividade a um treino pelo perfil. Aqui só existe a saída "não era o treino do plano".
- Mudar a regra de conciliação, a aderência ou fazer backfill de provas antigas.
- Calibrar o pace limiar por evidência de esforço (RPE ou tempo em Z4/Z5). Fica para card próprio, que vale para
  qualquer prova, planejada ou não (ver Q1).

## Métrica de sucesso

- **Verdade do volume:** em 30 dias, em 100% das semanas com atividade fora do plano, o realizado mostrado ao
  treinador é igual à soma das atividades no banco. Baseline: 0%.
- **Uso:** número de provas confirmadas por essa ação sobre atividades fora do plano com 5 km ou mais, lido
  em absoluto. Sem meta: poucos atletas, e a maioria das avulsas não é prova.

## Respostas às Open Questions (2027-01-02, CPO, medidas em produção na mesma data)

- **Q1 — não calibra.** T10 fica como está. O motivo é o proxy, não a retroação: a regra vigente usa "é prova"
  como sinônimo de esforço máximo e aceita qualquer prova de 5 a 21,097 km dos últimos 90 dias, sem filtro de
  intensidade, com confiança `ALTA` e precedência sobre melhor esforço e sobre o quintil
  (`ThresholdInferenceService.encontrarProvaValidaMaisRecente`). Só dispara quando o limiar oficial venceu
  (>90 dias) e a prova está na janela de 90 dias. Com os dados de 31/12: Carla (15,452 km em 2:04:40, 8:04/km)
  inferiria 7:59/km contra 5:40/km oficiais; Leandro (15,418 km em 2:04:41) inferiria 8:00/km contra 5:32/km.
  Para o Leandro essa janela é real (03/02 a 31/03/2027, último teste em 05/11); para a Carla, 28 a 31/03.
  O valor inferido vai para o prompt de geração de plano como constraint, então o erro não fica só na tela.
  Ressalva ao argumento do "RPE 2": a Carla passou 30% do tempo em Z4 e 3% em Z5 pelo FIT, e o Leandro 63% em
  Z1. O proxy falha nos dois sentidos. **Seguimento:** card próprio para condicionar a calibração a evidência
  de esforço, valendo para qualquer prova. Esta change não o resolve.
- **Q2 — sim, "É uma prova?" também em "Treinos recentes" do perfil (fatia A).** É o caso que motivou a
  feature: a semana 28/12 a 03/01 fecha em 03/01 e, de 04/01 em diante, o plano vigente não mostra mais o dia
  31/12. `realizadosRecentes` já cobre hoje-6 a hoje (`CoachAthleteProfileServiceImpl.buscarRealizadosRecentes`),
  o que dá até 06/01 para esta dupla (em 07/01 a janela começa em 01/01). Mesmo dialog (D1), mesmo endpoint, mesma elegibilidade. Ver D10 e T11.
  O prazo real da feature passa a ser 7 dias: passado isso, só backfill.
- **Q3 — backfill pelo endpoint novo na validação pós-deploy (V.1).** Não usar `POST /atletas/{id}/provas`: em
  semana aberta ele injeta treino `PROVA` em 31/12 e reabre a revisão aprovada, e ainda não vincula ao
  realizado. As duas semanas vão fechar em 03/01 com o volume real somado (Carla 22,5 de 11,2 km, Leandro
  23,8 de 10,5 km) e sem prova no registro, porque a prova só existe depois do backfill.

Premissas:

- **P1.** A data da prova é a da atividade, com tolerância de 1 dia para virada de meia-noite e fuso.
- **P2 — verificada em 2027-01-02.** `tb_atleta`: Carla com `tem_lesao = true` ("tratando pubalgia") e
  `data_ultima_lesao` nula, sem nenhum evento em `tb_injury_event`; Leandro com `tem_lesao = false`,
  `data_ultima_lesao` 28/12 e um `CLEARED` do treinador em 28/12. `InjuryPolicyResolver` lê esses dois campos
  do snapshot montado a partir de `tb_atleta` (`PlanoTreinoPromptBuilder`, `PlannerShadowService`), sem passar
  por `tb_injury_event`: devolve `INJURY_ACTIVE` para a Carla e `INJURY_RECENT` para o Leandro. Os dois disparam
  o alerta (201% e 227% do planejado). O sinal `LESAO_REPORTADA` da fila de atenção é outro caminho e não
  dispara para a Carla; esta spec não depende dele.
- **P3.** Dentro de uma parcial, o ritmo é tratado como constante ao repartir entre dois km.

## Dependências

- `fix-athlete-activity-link-visibility`: **não bloqueia.** O código está em `develop`; falta só a leitura de
  30 dias depois do deploy em `main` (5.1), e esperar por ela pararia esta change. As duas convivem: a 5.1 conta
  `UNLINKED`, que não muda. Quem arquivar por último ajusta a spec canônica com a D-A2.
- `redesign-coach-athlete-profile`: nenhuma task feita. **Esta entra antes.** O `WeekPlanList` e a visão geral
  dele precisam herdar a atividade fora do plano, o volume em duas parcelas, o alerta e as ações de Treinos
  recentes. Avisar lá quando esta for aprovada.
- `add-training-consistency-map`: nenhuma task feita, sem ordem obrigatória. Mexe na mesma página do perfil e
  avisa "atividade fora do plano" no dia (DP2). As duas devem usar o mesmo predicado.
- `fix-prova-treino-somente-leitura`: em `develop`. "Editar prova" reaproveita o `ProvasDialog` que ela levou ao
  perfil, com as proteções da D3.
- Migration: a última em `develop` e em todas as branches remotas é a `V129`; a `V130` está livre.

## Riscos

- **R1.** A prova nova disparar o fluxo da prova no plano e reabrir a revisão. Mitigação: caminho de escrita
  próprio e T4 comparando o plano antes e depois.
- **R2.** Alerta de lesão virar ruído. Mitigação: limite configurável e leitura em 30 dias.
- **R3.** "Não planejado" soar como bronca. Mitigação: selo neutro, sem âmbar e sem orientação.
- **R4.** Dado de saúde vazar. Mitigação: o alerta só sai no perfil do treinador; log sem descrição da lesão.

- **R5.** "Não era o treino do plano" em atividade que era o treino: o dia passa a contar como não cumprido na
  aderência. Mitigação: a ação só aparece com conciliação pendente, e a auditoria guarda o estado anterior.

## Rollback

Reverter os PRs. A migration é aditiva e pode ficar. As provas criadas continuam válidas como provas
concluídas; **atenção:** sem o filtro da T10, elas passam a entrar na inferência de limiar.
