# Proposal: add-training-consistency-map

**Tamanho:** L · **Trilha:** Full (backend + front; contrato de API novo e mudança na conta de aderência)
**Iniciativa:** nenhuma — nasce da crítica de design do card de aderência, sem INI do g5
**Gaps:** nenhum
**Decisões:** D-F1 a D-F6 (fundador, 2027-01-02; ver "Decisões do fundador")
**Evidências:** protótipos em `design/` (canvas "Consistência de treinos — antes × depois",
<https://claude.ai/artifact/HthrnwSXLk2wjeQDGHpe21>); leitura do código em `develop`

## Status

- Proposta em 2027-01-02, a pedido do fundador.
- `IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. Faltam as decisões DP1 a DP5 e o DoR (pre-mortem).
- Código conferido em `develop`: backend `ccbfe82`, front `d68aae3`.
- Onde o protótipo diverge desta spec, vale a spec. As divergências estão em `design/README.md`.

## Problema

A aderência hoje é um percentual por semana, no atleta e no treinador. Ela diz quanto, não quando.

1. **O treinador não vê o padrão.** O card "Aderência (8 semanas)" (`AdherenceChart.tsx`) são até 8 linhas de
   percentual. 75% em quatro semanas seguidas pode ser sempre a quinta que falha, e isso muda a prescrição.
2. **Estados diferentes viram o mesmo número.** Pulo avisado, treino sem registro e parcial existem no
   contrato e somem no percentual.
3. **Atleta novo parece atleta com problema.** Semana sem plano não vem na resposta: duas barras soltas, sem
   nada que diga que o histórico começou agora.
4. **O treinador não compara atletas.** O roster dá um número de 4 semanas, sem trajetória.
5. **A conta não é a mesma em todo lugar.** A spec canônica `athlete-adherence` manda excluir treino futuro do
   denominador. Desde o PR #157, `AdherenceCalculator.getAderenciaSemanal` e `getAderencia4Semanas` contam a
   semana atual inteira. As duas também contam `DESCANSO` como treino não feito, o que a própria spec registra
   como pendência.

O item 5 bloqueia o resto: num mapa dia a dia, o total precisa bater com os quadrados.

## O que muda

**Fatia A — contrato e atleta.** Endpoint com o estado de cada dia. O bloco "Estou cumprindo o plano?" troca as
4 barras por um mapa de 12 semanas, com o detalhe do dia ao toque.

**Fatia B — perfil do atleta (treinador).** Um card "Aderência" com barras semanais, contadores e mapa,
governados por um seletor de 4 ou 12 semanas.

**Fatia C — lista da assessoria (tela nova).** Atletas ordenados por quem está mais longe do plano em 4
semanas, com faixa de 26 semanas e o mapa de 12 meses do atleta escolhido.

Cada fatia é um PR por repositório. B e C dependem só do backend da A. A C pode ser cortada sem afetar as outras.

## Decisões do fundador (2027-01-02)

- **D-F1.** Seis estados, com os mesmos nomes nas três telas: Feito, Parcial, Não feito, Pulo declarado,
  Descanso, Planejado. Dia fora do histórico é "Sem dados".
- **D-F2.** A cor de Feito é o tempo de treino, com os mesmos cortes em todas: < 40, 40–54, 55–79 e ≥ 80 min.
  A legenda escreve os cortes.
- **D-F3.** A regra de contagem fica escrita junto do número.
- **D-F4.** Um seletor governa o card inteiro. Nenhum título carrega uma janela que o seletor não muda.
- **D-F5.** Nenhuma marca gráfica abaixo de 3:1 e nenhum dado em 11px na proposta. Piso da rampa `#5C7523`,
  descanso `#5A6B8C`.
- **D-F6.** O mapa do atleta é uma parada de Tab, com setas. Nenhuma informação depende só de passar o mouse.

## Decisões pendentes

Cada uma traz a recomendação com que a spec está escrita. Se a resposta for outra, muda o trecho indicado.

| # | Pergunta | Opções | Recomendação | Afeta |
|---|---|---|---|---|
| **DP1** | O que entra no "de M"? | **(a)** só treino vencido; o de hoje entra quando tem registro. **(b)** a semana atual inteira, como desde o PR #157 | **(a)**, para mapa, roster e perfil. O #157 existia porque a semana ia a 100% com um dia ainda por vir; no mapa esse dia aparece como Planejado, e o card mostra "N por vir". **Reverte o #157 e muda o número do roster** | D3; com (b), o delta de `athlete-adherence` precisa ser refeito |
| **DP2** | Treino sem vínculo, em dia que tem atividade importada | **(a)** Não feito, sem aviso. **(b)** Não feito na conta, com aviso no dia: "Há uma atividade neste dia fora do plano". **(c)** sétimo estado | **(b)**. Mantém os seis estados e a conta atual, sem dizer a quem correu que não correu | D2, D7 |
| **DP3** | Texto do parcial | **(a)** "parcial conta meio treino". **(b)** "parcial conta a parte feita" | **(b)**. O produto grava a fração (2 de 4 etapas, 30 de 60 min); meio treino só vale quando ela falta. Com (a), o texto contradiz o número | D4 |
| **DP4** | Os nomes novos valem fora do mapa? Hoje o treinador lê "Perdido" e "Feito em parte"; o atleta lê "sem registro" e "pulado" | **(a)** só no mapa. **(b)** também nas telas que mostram o mapa (perfil e Progresso). **(c)** no app todo | **(b)** para o treinador. Para o atleta, atenção: "sem registro" foi escolhido porque o encerramento da semana marca `PERDIDO` sozinho, e "Não feito" afirma mais do que se sabe | D8 |
| **DP5** | Ordem com `redesign-coach-athlete-profile`, que prevê "Aderência semanal" (4 semanas) e a série de 8 no Histórico | **(a)** esta entra antes e o card ocupa esse lugar no redesign. **(b)** esperar o redesign | **(a)**. O redesign tem 0 de 49 tasks feitas. O `design.md` dele precisa ser ajustado | Fatia B |

## Capabilities

### New

- `training-consistency-map`: estado por dia, mapa do atleta, card do perfil e lista da assessoria.

### Modified

- `athlete-adherence`: denominador único, `DESCANSO` fora da conta e "hoje" no fuso do atleta (DP1).
- `design-system`: tokens do mapa. É exceção declarada à regra "lime nunca é estado".

## Critérios de aceite

Cenários completos em `specs/`. Cada critério é verificável por teste.

| # | Critério |
|---|---|
| `C1` | **Given** um treino em cada situação, **Then** o endpoint devolve o estado da tabela D2 |
| `C2` | **Given** qualquer janela, **Then** `done`, `due` e `percent` são a soma dos treinos dos dias devolvidos |
| `C3` | **Given** treino futuro ou de hoje sem registro, **Then** é Planejado e fica fora de `due` |
| `C4` | **Given** `DESCANSO` no plano, **Then** o dia é Descanso e não entra em `due` |
| `C5` | **Given** parcial com fração 0,25, **Then** `done` soma 0,25; sem fração, soma 0,5 |
| `C6` | **Given** o mesmo atleta e a mesma janela de 4 semanas, **Then** roster, perfil e mapa mostram o mesmo percentual |
| `A1` | **When** o atleta abre o Progresso, **Then** vê o mapa de 12 semanas, o total e a regra de contagem |
| `A2` | **When** toca num dia, **Then** o painel mostra data, treino, estado e tempo |
| `A3` | **Given** 2 semanas de histórico, **Then** vê "2 de 12 semanas", as outras 10 como Sem dados e a data em que o mapa completa |
| `A4` | **Given** treino em plano não visível ao atleta, **Then** o dia é Sem dados e a contagem não muda |
| `A5` | **Given** só teclado, **Then** o mapa é uma parada de Tab, as setas andam por dia e por semana e Enter escolhe |
| `B1` | **When** o treinador troca 12 por 4 semanas, **Then** barras, contadores e mapa mudam juntos |
| `B2` | **Given** 34 feitos, 12 não feitos e 2 por vir, **Then** o card mostra também "de 48 planejados" |
| `B3` | **Given** semana sem plano, **Then** a barra não é 0%: é "sem dados" |
| `L1` | **Then** a lista vem do mais longe ao mais perto do plano, com seta e `aria-sort="ascending"` |
| `L2` | **When** o treinador escolhe um atleta, **Then** o painel de 12 meses muda e o foco vai para o título dele |
| `L3` | **When** segue "Ver 12 meses" no perfil, **Then** a lista abre com aquele atleta escolhido |
| `L4` | **Given** atletas da assessoria, **Then** o número de consultas não cresce com a quantidade deles |
| `X1` | **Then** os seis estados têm o mesmo nome nas três telas e cada um se distingue sem depender só da cor |

## Cenários negativos

- **N1.** Atleta ou atividade de outro tenant: 404, sem revelar existência.
- **N2.** Atleta chama endpoint do treinador: 403.
- **N3.** `semanas` fora do intervalo: 400.
- **N4.** Atividade cancelada na origem, ainda vinculada: o treino não conta como feito.
- **N5.** Atleta sem treino vencido: mensagem atual ("Nada venceu ainda…"), sem mapa vazio.
- **N6.** Treino feito sem duração: o dia é Feito, e o painel não inventa minutos.
- **N7.** Falha do mapa: o bloco ou card mostra erro com "Tentar novamente"; o resto da tela funciona.
- **N8.** Dois treinos no dia: os dois entram na conta; o quadrado mostra o estado mais pendente.

## Fora de escopo

- Sugerir mudança de dia ou de carga a partir do padrão (ver "Proposta nova").
- Vincular a atividade direto do mapa. O aviso da DP2 só informa.
- Notificar o atleta sobre consistência, sequência ou meta. O mapa descreve; o coach interpreta.
- Mudar a aderência usada na progressão (`calcularAderenciaJanelaFechada`) ou a sua flag.
- Backfill ou migration. O mapa lê o que já está gravado.
- Filtros, busca e exportação na lista da assessoria.

## ROI

Impacto 1–5 × confiança ÷ esforço 1–5. Os pesos são estimativa desta proposta, sem medição de uso.

| Fatia | Impacto | Confiança | Esforço | ROI | Faixa |
|---|---|---|---|---|---|
| A + B | 3: responde "quando falha" na revisão por atleta | 0,5: crítica de design e código; sem registro de pedido de treinador | 3 | **0,5** | Fazer em seguida |
| C | 3: triagem por trajetória | 0,4: disputa com o Inbox, que já ordena por atenção | 3 | **0,4** | Experimentar depois |

**O que mais derruba a confiança:** em 2026-12 foram medidos 46 de 48 realizados sem vínculo com o plano
(`fix-athlete-partial-execution`). Com essa taxa, o mapa mostra Não feito em dia treinado. A task 0.3 mede de
novo, e o resultado decide se a change segue.

**Proposta nova (não faz parte desta change).** *Dia que sempre falha:* quando o mesmo dia da semana fica sem
registro em 3 das últimas 4 semanas, a IA propõe ao treinador mover o treino, com o mapa como evidência. Usa o
endpoint da fatia A e o fluxo de sugestão atual. ROI estimado 4 × 0,5 ÷ 2 = **1,0**. Passa pelo Gate-3.

## Métrica de sucesso

- **Rotina do treinador:** em 30 dias, parcela das edições de plano que mudam o dia de um treino de quem tem
  padrão de dia (3 falhas em 4 semanas no mesmo dia). Baseline medido na task 0.4.
- **Verdade do número:** roster, perfil e mapa com o mesmo percentual de 4 semanas em 100% dos atletas.
- **Guarda:** dias Não feito com atividade fora do plano, sobre o total de dias Não feito. Acima de 20%, o mapa
  engana, e a prioridade passa a ser o vínculo.

## Open Questions & Assumptions

- **P1.** Um treino planejado por dia é o caso normal; dois são exceção tratada (N8).
- **P2.** 32px por célula não cabe em 390px. No celular cada dia tem cerca de 26px de toque; passa no mínimo de
  24px do WCAG 2.2, mas não em 44px. As setas do painel têm 44px e levam a todos os treinos.
- **P3.** A lista fica em `/coach/consistency`, com item próprio na barra lateral. Alternativa: aba em Insights.
- **P4.** O atleta vê só o próprio mapa. Nenhuma comparação entre atletas.
- **P5.** "Diferente do prescrito" é marca do treino feito, só para o treinador: o tipo realizado difere do
  planejado e ambos existem. É a mesma regra do `redesign-coach-athlete-profile` (A1).
- **Q1.** O percentual de 4 semanas do roster vai mudar (DP1). Avisar os treinadores no dia?

## Dependências

- `redesign-coach-athlete-profile`: mesma tela da fatia B (DP5).
- `fix-athlete-activity-link-visibility`: dona de "atividade sem vínculo"; a DP2 usa a mesma definição.
- `add-retroactive-race-from-activity`: cria prova fora do plano. Ela não entra na conta deste mapa.

## Riscos

- **R1. Não feito falso por falta de vínculo.** Mitigação: aviso da DP2, medição antes (0.3) e métrica de guarda.
- **R2. O número do roster muda e parece bug.** Mitigação: fatia A com comparação antes e depois (V.1) e Q1.
- **R3. O mapa soa como cobrança ao atleta.** Mitigação: sem nota, sequência ou meta; "Falar com o coach" fica.
- **R4. Plano oculto vaza pelo mapa.** Mitigação: mesmo predicado de visibilidade e teste de A4.
- **R5. 12 meses ficam lentos.** Mitigação: projeção em lote, sem entidade; `semanas` limitado a 53.

## Rollback

Reverter os PRs. Não há migration. Reverter o backend da fatia A devolve a conta antiga do roster; por isso a
mudança do denominador fica num commit próprio.
