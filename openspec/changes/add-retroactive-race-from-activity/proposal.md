# Proposal: add-retroactive-race-from-activity

**Tamanho:** L · **Trilha:** Full (backend + front; contrato de API, migration e dado de lesão)
**Iniciativa:** nenhuma — caso real de produção de 31/12/2026, sem INI do g5
**Gaps:** nenhum
**Decisões:** D-A1 a D-A3 e D-T1 a D-T6 (fundador, 2027-01-02; ver "Decisões do fundador")
**Evidências:** `artifacts/prototypes/prova-fora-do-plano/BRIEF.md` (medição em produção, 31/12/2026);
protótipo aprovado no canvas "Prova fora do plano" (<https://claude.ai/artifact/67D2szgUZyStRWWoeB8ini>)

## Status

- Proposta em 2027-01-02.
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR e pre-mortem pendentes.
- Código conferido em `develop`: backend `ccbfe82`, front `87b0e80`.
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
- **N4.** Atividade cancelada na origem (`CANCELADO`): não entra na semana, na soma nem na lista do detalhe,
  e não pode virar prova (422).
- **N5.** Dois cliques ou duas abas: uma prova só. A unicidade é do banco, não só da tela.
- **N6.** Plano da mesma semana regerado depois da confirmação: a prova retroativa não vira treino `PROVA`.
- **N7.** Atividade apagada depois: a prova permanece concluída, sem link, e continua fora da inferência.
- **N8.** Há planejado no dia que o atleta não pode ver (plano em revisão): o atleta não vê "Não planejado",
  porque seria falso, nem recebe pista do plano oculto.
- **N9.** Semana sem volume planejado: sem percentual e sem divisão por zero.

## Fora de escopo

- Sugerir automaticamente que uma atividade parece prova.
- O atleta confirmar a própria atividade como prova.
- Notificar o atleta quando o treinador confirma.
- Levar o alerta de lesão para a fila de atenção (`MotivoAtencao`). Aqui ele vive na semana do perfil.
- Ajustar o treino seguinte sozinho. O alerta só leva à edição que já existe.
- Mudar a conciliação, a aderência ou fazer backfill de provas antigas.

## Métrica de sucesso

- **Verdade do volume:** em 30 dias, em 100% das semanas com atividade fora do plano, o realizado mostrado ao
  treinador é igual à soma das atividades no banco. Baseline: 0%.
- **Uso:** número de provas confirmadas por essa ação sobre atividades fora do plano com 5 km ou mais, lido
  em absoluto. Sem meta: poucos atletas, e a maioria das avulsas não é prova.

## Open Questions & Assumptions

- **Q1 — bloqueia o DoR. A prova retroativa deve alimentar a inferência de pace limiar e a projeção?**
  Hoje toda prova realizada de 5 a 21,1 km entra (`ProvaRepository.findProvasRealizadasRecentes`,
  `ThresholdInferenceService.encontrarProvaValidaMaisRecente`, `RaceProjectionServiceImpl.buildPastRaces`).
  A corrida da Carla foi leve (RPE 2) e em retorno de lesão: usada como resultado máximo, tornaria o limiar
  dela mais lento do que é. **Recomendação, já escrita como T10:** não alimentar. Custo: quem correu forte
  numa prova esquecida perde essa referência até existir um controle por prova.
- **Q2 — bloqueia o DoR. Onde confirmar depois que a semana vira?** O perfil mostra só o plano com
  `semanaFim >= hoje`. Uma prova de domingo só poderia ser confirmada no próprio domingo. **Recomendação:**
  oferecer "É uma prova?" também em "Treinos recentes" do perfil, que cobre 7 dias. Não está no protótipo nem
  nos critérios.
- **Q3. Carla e Leandro.** A semana deles fecha em 03/01, antes do deploy. **Recomendação:** registrar as duas
  provas pelo endpoint novo na validação pós-deploy.

Premissas:

- **P1.** A data da prova é a da atividade, com tolerância de 1 dia para virada de meia-noite e fuso.
- **P2.** A Carla tem lesão ativa ou liberada há até 30 dias em produção. O brief registra "pubalgia" no
  objetivo; o campo não foi conferido. Sem isso, o alerta não aparece para ela.
- **P3.** Dentro de uma parcial, o ritmo é tratado como constante ao repartir entre dois km.

## Dependências

- `fix-athlete-activity-link-visibility`: dona do `planLink`. Arquivar antes desta; no archive desta, a spec
  canônica precisa refletir a D-A2. A leitura pós-deploy dela (A9) não muda: conta só `UNLINKED`.
- `fix-prova-treino-somente-leitura`: "Editar prova" reaproveita o `ProvasDialog` que ela levou ao perfil.
- `redesign-coach-athlete-profile`: mexe na mesma tela. Conferir a ordem no DoR.

## Riscos

- **R1.** A prova nova disparar o fluxo da prova no plano e reabrir a revisão. Mitigação: caminho de escrita
  próprio e T4 comparando o plano antes e depois.
- **R2.** Alerta de lesão virar ruído. Mitigação: limite configurável e leitura em 30 dias.
- **R3.** "Não planejado" soar como bronca. Mitigação: selo neutro, sem âmbar e sem orientação.
- **R4.** Dado de saúde vazar. Mitigação: o alerta só sai no perfil do treinador; log sem descrição da lesão.

## Rollback

Reverter os PRs. A migration é aditiva e pode ficar. As provas criadas continuam válidas como provas
concluídas; **atenção:** sem o filtro da T10, elas passam a entrar na inferência de limiar.
