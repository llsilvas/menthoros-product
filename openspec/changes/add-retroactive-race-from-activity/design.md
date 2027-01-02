# Design: add-retroactive-race-from-activity

> Código conferido em `develop` em 2027-01-02: backend `ccbfe82`, front `d68aae3`. Pre-mortem no fim do
> documento (PM1 a PM12); as decisões abaixo já o incorporam.

## D1. Criar por caminho próprio, não pelo `criarProva`

| Opção | Consequência |
|---|---|
| Reusar `POST /atletas/{id}/provas` | `criarProva` chama `aplicarProvaEmSemanaExistente`: apaga `PENDENTE` do dia, insere `PROVA`, recalcula `volumePlanejadoKm` e reabre a revisão de plano `APROVADO`. Contraria T4 |
| Criar um planejado `PROVA` e conciliar | O plano passa a dizer que a prova estava prevista. Falso, e mexe no volume planejado |
| **Endpoint próprio (escolhida)** | Grava a prova e o vínculo com a atividade. Não chama `ProvaNoPlanoService` |

`POST /api/v1/coach/atletas/{atletaId}/realizados/{treinoRealizadoId}/prova` · `TECNICO`, `ADMIN` · 201 com
`ProvaOutputDto`.

```json
{ "nomeProva": "São Silvestre 2026", "dataProva": "2026-12-31",
  "tipoProva": "CORRIDA_RUA", "distancia": "CUSTOMIZADA", "distanciaKm": 15.0 }
```

O servidor define o resto: `foiRealizada = true`, `statusProva = CONCLUIDA`, `provaAlvo = false`,
`revisadaPeloCoach = true` e `tempoRealizado = realizado.duracaoMin`, a mesma fonte do
`ProvaResultadoSyncer`. O cliente não envia tempo.

| Situação | Resposta |
|---|---|
| Atividade inexistente, de outro atleta ou tenant | 404 |
| Vinculada a planejado, `CANCELADO`, `AMBIGUO` ou `PENDENTE` | 422 |
| Atividade já é prova, ou há prova não cancelada na data | 409 |
| Data a mais de 1 dia da atividade, nome vazio, `CUSTOMIZADA` sem km | 400 |

O piso de 5 km (D-T7) é da pergunta na tela, não do endpoint: ele evita ruído, não define o que é prova. Uma
prova mais curta ainda pode ser registrada pela API.

A divergência de 3% é aviso do front, calculada sobre a distância informada:
`|relógio − informada| ÷ informada`. O backend não recusa.

## D2. Vínculo prova ↔ atividade

Migration `V130` (conferir o número no init):

```sql
ALTER TABLE tb_prova
  ADD COLUMN treino_realizado_id uuid NULL
      REFERENCES tb_treino_realizado(id) ON DELETE SET NULL,
  ADD COLUMN registered_from_activity boolean NOT NULL DEFAULT false;
CREATE UNIQUE INDEX uq_prova_treino_realizado
  ON tb_prova (treino_realizado_id) WHERE treino_realizado_id IS NOT NULL;
```

- O índice único garante N5. A violação vira 409.
- `registered_from_activity` existe por causa da N7: com `ON DELETE SET NULL`, só a FK não diria mais que a
  prova é retroativa, e ela voltaria a alimentar a inferência.
- A prova planejada e executada continua ligada por `TreinoPlanejado.prova`. Não há backfill.

**Cancelar ou apagar a prova retroativa** libera a atividade: `treino_realizado_id` é zerado no cancelamento,
e ela volta a "fora do plano".

## D3. A prova retroativa nunca entra no plano

`ProvaNoPlanoService` ignora provas com `registered_from_activity = true` em `garantirProvasNaSemana` (N6),
`aplicarProvaEmSemanaExistente`, `removerProvaDeSemanaExistente` e `atualizarTreinoVinculado`. Sem isso,
"Editar prova" com troca de data inseriria um treino e reabriria a revisão.

`provaNoDiaAnteriorAoInicio` **continua** enxergando a prova: serve para proteger o dia seguinte, e a
recuperação vale do mesmo jeito.

`TreinoHistoricoProvider` lista provas de hoje a seis meses como "preparatórias" para o prompt. Uma prova
confirmada no próprio dia entraria como prova por vir; ali a retroativa também é excluída (PM5).

**Editar a prova retroativa (PM1).** O `ProvasDialog` envia o formulário inteiro, inclusive "prova-alvo" e "já
foi realizada", e o `PUT` do treinador aceita tudo. Marcar uma prova passada como alvo desmarcaria a alvo atual
e arquivaria a temporada dela (`garantirAlvoUnica` → `arquivarTemporadas`). Por isso, com
`registered_from_activity = true`, `atualizarProva`:

- recusa `provaAlvo = true` com 422;
- mantém `foiRealizada`, `statusProva` e `tempoRealizado` gravados, qualquer que seja o payload; cancelar
  continua sendo pelo `DELETE`;
- exige a mesma tolerância de data da criação (P1).

O formulário esconde esses campos. Nome, terreno, distância, posições e comentário seguem editáveis.

## D4. Volume da semana

`PlanoVigenteDto` ganha campos aditivos:

```
weekVolume:          { plannedKm, executedPlannedKm, executedUnplannedKm }
unplannedActivities: [ { treinoRealizadoId, dataTreino, distanciaKm, duracaoSeg, paceMedia, fcMedia, fcMax,
                         elevacaoGanhoMetros, percepcaoEsforco, fonteDados, deviceName,
                         reconciliationPending, raceEligible,
                         race: { provaId, nomeProva } | ausente } ]
```

`injuryLoadAlert` fica na **raiz** do perfil, não no plano (D5).

- **Fora do plano** = realizado do atleta e tenant, com data entre `semanaInicio` e `semanaFim`, sem
  planejado vinculado e sem `CANCELADO`.
- **`AMBIGUO` e `PENDENTE` contam como fora do plano** (D-T8): entram na soma e na parcela avulsa, para o volume
  não esconder corrida do treinador. Aparecem com "Conciliação pendente" no lugar de "Não planejado", porque
  ainda podem ser o treino do plano, e sem "É uma prova?".
- **Semana exibida × semana de hoje (PM2).** `findMostRecentRelevantPlano` devolve o plano de maior
  `semanaInicio` com `semanaFim >= hoje`. Quando a semana seguinte já foi gerada, o perfil mostra **ela**, e a
  atual some. Plano de semana futura sai sem `weekVolume`, para não mostrar "0 km realizados".
- **Modalidade (conferido).** `getResumoSemanal` soma todo realizado que passa em `contaNaCarga()`, sem filtrar
  esporte. `TipoTreino` só tem corrida, e Garmin (`TIPOS_CORRIDA`) e Strava (`RUN_SPORT_TYPES`) filtram na
  entrada. Usar o mesmo predicado, sem filtro novo.
- `plannedKm` soma os treinos exibidos, sem `DESCANSO`.
- Valores saem sem arredondar. O front soma e só então usa `formatKmPt` (D-T1): arredondar as parcelas antes
  pode errar o total.
- Uma consulta a mais por perfil, mais uma para as provas vinculadas. Nenhuma por atividade.
- Falha parcial segue o padrão `buscarNullable` do perfil: sem o volume, a semana continua como hoje.

**`raceEligible`** é calculado uma vez, no backend, e vale para a semana e para Treinos recentes. É verdadeiro
quando a atividade está sem planejado, não está `CANCELADO`, `AMBIGUO` nem `PENDENTE`, ainda não é prova e tem
`distanciaKm >= 5` (`coach.retroactive-race.min-distance-km: 5`, D-T7). A comparação usa o valor gravado, não o
arredondado: 4,96 km aparece como 5,0 e não pergunta. Status nulo conta como não planejado.

Em `realizadosRecentes` (janela de 7 dias, já existente), `RealizadoRecenteDto` ganha quatro campos aditivos:
`foraDoPlano`, `reconciliationPending`, `raceEligible` e `race { provaId, nomeProva } | ausente`.
`buscarRealizadosRecentes` já traz o `id`, a data, a distância e o status. `race` precisa da consulta das provas
vinculadas: o perfil só carrega provas de hoje em diante (`findUpcomingByAtletaIdAndTenantId`). É a mesma
consulta da semana, feita uma vez para as duas listas.

## D5. Alerta de lesão

Calculado no backend, com o `InjuryPolicyResolver` e a mesma janela do planner. Não se cria segunda regra.

- **Não depende do plano exibido (PM2).** O cálculo usa a semana de calendário que contém hoje, com o plano
  dela, mesmo que o perfil já mostre a seguinte. Resposta na raiz do perfil:
  `injuryLoadAlert { reason, weekStart, plannedKm, executedKm, excessPct, injuryDescription }`.
- **Depois da virada (D-T10).** Avalia também a semana anterior, enquanto a última atividade fora do plano dela
  tiver data `>= hoje - 6`, a mesma janela de `realizadosRecentes`. A lesão é avaliada na data de hoje. Sai um
  alerta só: se as duas semanas passam do limite, vale a de hoje. `weekStart` diz qual é, e o texto da semana
  anterior traz o período ("Semana de 28/12 a 03/01").
- `INJURY_ACTIVE` e `INJURY_RECENT` habilitam o alerta. `INJURY_DESCRIPTION_UNSTRUCTURED` não.
- Dispara com `realizado > plannedKm × (1 + limite)`, `coach.injury-load-alert.excess-threshold-pct: 20`.
  Exatamente 20% não dispara.
- Plano aprovado com `plannedKm = 0` e realizado maior que zero dispara sem `excessPct`. **Sem plano na semana não
  há alerta:** não existe "acima do plano" (PM3).
- O estado "prova" não entra na conta (D-T4).
- O cabeçalho do perfil **não** mostra a lesão hoje, e o DTO não a traz (PM4). O alerta leva
  `injuryDescription` (`descricaoLesao`) só em `INJURY_ACTIVE`. O "Tratando pubalgia" do cabeçalho no protótipo é
  ilustrativo. A descrição nunca vai para log.

Verificado em produção em 2027-01-02: o resolver lê `AthleteSnapshot` montado de `tb_atleta`
(`PlanoTreinoPromptBuilder`, `PlannerShadowService`), não de `tb_injury_event`. Por isso lesão cadastrada sem
evento é `INJURY_ACTIVE` (Carla) e liberada há até 30 dias é `INJURY_RECENT` (Leandro, `CLEARED` em 28/12). O
sinal `LESAO_REPORTADA` da fila de atenção é outro caminho; não usar aqui nem como critério de teste.

Texto: "Volume acima do plano com lesão em retorno" ou "… com lesão ativa". A ação leva à edição do próximo
treino pendente e some quando não há treino editável.

## D6. "Não planejado" para o atleta

Campo novo e separado no `TreinoRealizadoOutputDto`: `unplanned: true`, omitido nos outros casos (`NON_NULL`).
`PlanLinkState` **não** ganha valor.

**Por que não um terceiro valor do enum (PM6).** `PlanLinkLine` trata todo estado diferente de `UNLINKED` como
vinculado, e o PWA só atualiza quando o atleta aceita (`registerType: 'prompt'`). Um cliente antigo mostraria
"Vinculada ao treino planejado" numa corrida fora do plano, por tempo indeterminado. Com campo separado, ele não
mostra nada, e backend e front podem subir em qualquer ordem.

Revê os passos 3 e 5 da D7 de `fix-athlete-activity-link-visibility`:

1. `CANCELADO` → ausente.
2. Vinculada: como hoje.
3. Triada pelo treinador como não planejada → `unplanned` (era ausente, N8).
4. Planejado livre, devido e visível no dia → `UNLINKED`, como hoje.
5. **Nenhum** planejado devido no dia, em qualquer visibilidade → `unplanned` (era ausente, A6 e N9).
6. Senão → ausente. Cobre planejado oculto (N8 desta change) e planejado já ocupado por outra atividade (Q6).

O passo 5 exige uma terceira consulta em lote: dias com planejado devido **sem** o filtro de visibilidade. O
resultado só decide entre 5 e 6 e nunca sai na resposta.

O delta é `ADDED` porque a capability ainda não é canônica. A2, A5, A7, A8, A10, N5, N6, N7, N10 e N12 da
change anterior continuam valendo; no archive, A6, N8 e N9 devem ser **substituídos**, não somados.

`ReconciliationStatus` continua fora do DTO (A7).

## D7. Detalhe da atividade

`GET /api/v1/atletas/me/realizados/{id}` · `ATLETA`, `ADMIN` · 404 para id alheio. Necessário porque
`GET /me/treinos` vai só até 30 dias e "Minhas provas" não tem esse limite.

Devolve `TreinoRealizadoOutputDto` com `planLink` e dois campos novos, nulos em todas as outras respostas:
`race { provaId, nomeProva }` e `kmSplits [ { km, distanceKm, paceSecPerKm } ]`. `race` também sai em
`GET /me/treinos`. Análise e trajeto seguem nos endpoints atuais, com carregamento e erro próprios: a falha
de um não derruba a tela.

Rota `/athlete/training/:id`. A Home reusa `RecentTrainingsList` com 3 itens.

## D8. Parciais por km

Função pura no domínio, entrada `[(distanciaKm, duracao)]` na ordem de `tb_etapa_realizada`:

1. Percorre as parciais acumulando distância.
2. Parcial que cruza a virada do km é repartida na proporção da distância (P3).
3. O que sobra no fim vira a última linha, com a distância real.
4. Parcial com distância zero e duração (pausa registrada como volta) soma o tempo no km em curso (PM7).
5. Parcial com distância ou duração **ausente**, ou nenhuma parcial: lista vazia. Não inventa linha.

Invariantes de teste: a soma das distâncias e a dos tempos são iguais às da entrada, com tolerância de 1 s.
Sobra menor que 0,01 km é absorvida pelo último km.

Destaque do km mais rápido: só entre os completos. Fica no front.

## D9. Minhas provas

`ProvaOutputDto` ganha `treinoRealizadoId` e `registeredFromActivity`. O card mostra `tempoRealizado`, a
distância e o pace calculado dos dois. "Ver atividade" só aparece com `treinoRealizadoId`.

A distância da prova (15,0 oficial) pode diferir da atividade (15,5 do relógio). Cada tela mostra a sua, e o
pace de cada uma acompanha a própria distância.

## D10. "É uma prova?" em Treinos recentes (Q2)

`RecentTrainingsPanel` (`Treinos recentes`, 6 colunas do perfil, cobertura hoje-6 a hoje) passa a ser a segunda
entrada da ação, para o que escapou da semana vigente.

- Condição de exibição: `raceEligible = true` (D4), a mesma da semana. Confirmado mostra o nome da prova e
  "Prova"; com conciliação pendente mostra esse estado.
- O botão abre o mesmo dialog da D1 e chama o mesmo endpoint. Nada de rota nova, nada de permissão nova.
- Matriz de ação: "É uma prova?" é botão de contorno e "Ver realizado" é ação de texto, como na semana. Não é
  primária porque não confirmar é o padrão (D-T3). O item não é clicável no corpo, só nos dois alvos (o card de recentes do coach hoje é texto).
- Depois de confirmar, o painel recarrega o perfil. O item 30/12 que já era vinculado continua sem ação.
- O `List` do painel é uma lista de linhas: cada item passa a ser um `ListItem` com uma linha de ações no fim,
  alvo de 44 px, e nada muda no espaço vazio "Nenhum treino nos últimos 7 dias".
- Prazo: a janela é de 7 dias. Atividade mais velha não tem entrada nesta change; só backfill (Q3).
- **Piso de 5 km (D-T7).** A medição mostra avulsos pequenos nas duas contas (1,6 km e 3,0 km), e perguntar "É
  uma prova?" em corrida de aquecimento vira ruído. É o mesmo piso da métrica de sucesso.

## D11. Resolver a conciliação pendente no item (D-T9)

Item com `reconciliationPending` mostra "Não era o treino do plano", na semana e em Treinos recentes. Chama
`POST /api/v1/reconciliation/{treinoRealizadoId}/mark-not-planned`, que já aceita `TECNICO`, grava
`NAO_PLANEJADO` com o autor e registra auditoria. Sem mudança no backend. Depois, o perfil recarrega e
`raceEligible` decide se a pergunta aparece.

- O endpoint desvincula sem perguntar. Se outra sessão tiver vinculado a atividade nesse meio tempo, o vínculo
  se perde. Por isso a ação só existe no estado pendente, e o perfil é recarregado antes de qualquer nova ação.
- Triagem humana muda a aderência: o treino do dia deixa de ficar em dúvida e conta como não cumprido
  (`AdherenceCalculator.temTriagemHumanaDeNaoCorrespondencia`). É o efeito correto da resposta (R5).
- Falha mantém o item pendente e mostra o erro.

Fora daqui: o atleta não vê "É uma prova?" em nenhuma superfície, e a confirmação não notifica o atleta.

## Pre-mortem (2027-01-02)

Cenário: três meses depois do deploy, a change foi revertida ou o treinador parou de confiar nela. Por quê?
Cada causa foi conferida no código.

| # | O que deu errado | Gravidade | Resposta |
|---|---|---|---|
| **PM1** | O treinador abriu "Editar prova", marcou "prova-alvo" na São Silvestre passada, e a temporada da prova-alvo real foi arquivada | Crítica | D3: 422 para alvo; resultado e status protegidos. T16 |
| **PM2** | O plano da semana seguinte foi gerado na sexta. O perfil passou a mostrá-lo, e o alerta de lesão sumiu junto com a semana atual | Crítica | D5: alerta na raiz, calculado pela semana de hoje. T17. A virada da semana ficou na D-T10 (T19) |
| **PM3** | Atleta lesionado sem plano correu muito e ninguém foi avisado | Alta | Aceito: sem plano não há referência. A corrida aparece em Treinos recentes. Registrado em Fora de escopo |
| **PM4** | O alerta disse "lesão", e o treinador teve de procurar qual | Média | D5: descrição no alerta |
| **PM5** | Prova confirmada no mesmo dia entrou no prompt como prova por vir | Alta | D3: fora das preparatórias. T18 |
| **PM6** | Atletas com o app antigo viram "Vinculada ao treino planejado" em corrida avulsa | Alta | D6: campo separado |
| **PM7** | Treino intervalado com volta parada ficou sem nenhuma parcial | Média | D8: distância zero é aceita |
| **PM8** | A mesma corrida entrou por duas fontes, contou em dobro e disparou alerta falso | Alta | Medir antes (0.7). Se houver caso, decidir a regra antes de implementar a soma |
| **PM9** | Atividade virou prova e depois foi cancelada na origem. "Ver atividade" abriu uma corrida que não existe mais | Baixa | Prova fica; o vínculo não é exposto ao atleta enquanto a atividade estiver `CANCELADO`. Nenhum código apaga realizado hoje: a N7 é garantia do banco |
| **PM10** | Domingo à noite, a semana virou três horas antes, porque "hoje" é o do servidor | Média | O cálculo novo usa o fuso do atleta. O resto do perfil segue como está |
| **PM11** | Duas atividades do mesmo dia confirmadas ao mesmo tempo geraram duas provas | Baixa | Trava a linha do atleta durante a confirmação. O índice único cobre só a mesma atividade |
| **PM12** | O redesign do perfil trocou a lista da semana e apagou a atividade fora do plano | Média | Dependências: esta entra antes, e o `WeekPlanList` herda os itens |

O 409 do índice único já sai pronto do `GlobalExceptionHandler`.
