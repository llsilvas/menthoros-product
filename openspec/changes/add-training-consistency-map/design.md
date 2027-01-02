# Design: add-training-consistency-map

> Código conferido em `develop`: backend `ccbfe82`, front `d68aae3` (2027-01-02). Escrito com as recomendações
> de DP1 a DP5.

## D1. Três leituras, uma derivação

| Endpoint | Papel | Uso |
|---|---|---|
| `GET /api/v1/atletas/me/consistencia?semanas=12` | `ATLETA` | Progresso |
| `GET /api/v1/coach/atletas/{atletaId}/consistencia?semanas=12` | `TECNICO`, `ADMIN` | card do perfil (4, 12) e painel de 12 meses (53) |
| `GET /api/v1/coach/consistencia?semanas=26` | `TECNICO`, `ADMIN` | lista: só agregados por semana |

`semanas` vai de 1 a 53. As janelas são semanas ISO, de segunda a domingo, e incluem a atual.

Um componente novo, `TrainingConsistencyCalculator`, deriva o estado de cada treino e soma os totais. Os
totais saem **sempre** da lista de dias, nunca de outra consulta (C2).

Por que não estender `/me/aderencia`: ele omite semanas sem plano e não tem dia. Mudar isso quebraria quem já
lê. Ele continua no ar; o bloco 3 do atleta deixa de usá-lo.

```
ConsistencyMapDto
  today, historyStart | ausente
  totals:  { due, done, percent | ausente, missed, declaredSkips, partials, upcoming }
  weeks:   [ { weekStart, due, done, percent | ausente, upcoming } ]
  days:    [ { date, state, unlinkedActivity, workouts: [ {
               treinoPlanejadoId, tipoTreino, state, plannedMin, executedMin, fraction,
               differsFromPrescribed | ausente } ] } ]

state = DONE | PARTIAL | MISSED | DECLARED_SKIP | REST | PLANNED | NO_DATA
```

`done` é decimal com escala 3, como em `AderenciasSemanalDto`. `percent` fica ausente com `due = 0`: zero
diria que o atleta falhou. `differsFromPrescribed` só existe na resposta do treinador.

## D2. Estado do treino planejado

Primeira regra que casa:

| # | Condição | Estado | Soma em `due` | Soma em `done` |
|---|---|---|---|---|
| 1 | `tipoTreino = DESCANSO` | `REST` | 0 | 0 |
| 2 | `statusTreino = PARCIAL` | `PARTIAL` | 1 | fração (D4) |
| 3 | realizado vinculado e `contaNaCarga()` | `DONE` | 1 | 1 |
| 4 | `isPuloDeclarado()` | `DECLARED_SKIP` | 1 | 0 |
| 5 | `dataTreino >= hoje` | `PLANNED` | 0 | 0 |
| 6 | o resto | `MISSED` | 1 | 0 |

- A ordem 2 antes de 3 repete a D11 de `fix-athlete-partial-execution`.
- A regra 6 cobre `PERDIDO` sem carimbo, `PENDENTE` vencido e vínculo cancelado na origem (N4).
- Pulo declarado de treino futuro já conta em `due`: o atleta avisou que não fará.
- `REALIZADO` sem vínculo cai em 5 ou 6, como na conta atual. A task 0.5 verifica se existe algum no banco.

**Dia:** sem treino planejado, é `REST` quando há plano na semana e `NO_DATA` quando não há. Com mais de um, o
quadrado usa a ordem `MISSED > PARTIAL > DECLARED_SKIP > PLANNED > DONE > REST`; a conta é por treino (N8).

**`unlinkedActivity`** (DP2): há realizado do atleta no dia, com `contaNaCarga()` e sem planejado. Nunca muda
`state`, `due` ou `done`.

**`historyStart`**: segunda-feira da primeira semana com plano, **em todo o histórico**, não só na janela. Sem
isso, quem voltou de uma pausa pareceria atleta novo.

## D3. Um denominador só (DP1)

`getAderencia4Semanas` e `getAderenciaSemanal` passam a delegar à derivação da D2. Roster, perfil e mapa
concordam por construção (C6). Muda em relação a hoje:

| | Hoje | Passa a ser |
|---|---|---|
| Treino futuro da semana atual | entra | fora |
| Treino de hoje sem registro | entra | fora até o dia acabar |
| `DESCANSO` | entra como não feito | fora |
| "Hoje" | relógio do servidor | `AtletaHojeResolver.hojeDe(atleta)` |

`calcularAderenciaJanelaFechada` e `calcularAderenciaRegraAntiga` **não mudam**: alimentam a progressão.

Exemplo: 4 treinos na semana, 2 feitos e 2 por vir. Hoje dá 50%; passa a 100% com "2 por vir". Era a queixa do
PR #157. A diferença é que a tela agora diz o que falta. **Onde o "por vir" não aparece, a queixa volta:** a
célula "Ader." do Inbox mostra só o percentual. A task 2.5 leva "por vir" ao tooltip dela.

## D4. Parcial

Vale `fracaoCumpridaDoParcial()`: a fração gravada ou 0,5. `executedMin` do parcial é `fração × plannedMin`,
porque declarar parcial não cria realizado. Textos, com DP3 (b):

- Regra: "Parcial conta a parte feita. Pulo declarado conta como não feito."
- Painel: "Parcial · 28 min de 55 min"; sem duração prescrita, só "Parcial".

Visual: meio quadrado preenchido com borda âmbar. Assim não se confunde com "Feito, diferente do prescrito",
que tem fundo inteiro.

## D5. Cor de Feito

| Minutos do realizado | Token | Cor |
|---|---|---|
| < 40 | `consistency.done[1]` | `#5C7523` |
| 40–54 | `consistency.done[2]` | `#748E32` |
| 55–79 | `consistency.done[3]` | `#94B144` |
| ≥ 80 | `consistency.done[4]` | `#BDDE5A` |

`duracaoMin` nulo ou zero é "sem duração": usa `done[1]`, e o painel diz só "Feito" (N6).

Os cortes ficam no front, num lugar só (`consistencyScale.ts`): são apresentação. O backend manda minutos.

Demais estados: Não feito, borda `semantic.warning[500]`; Pulo declarado, `consistency.skip` `#9B6B1C`; Descanso,
`consistency.rest` `#5A6B8C`; Planejado, borda tracejada `surface[400]`; Sem dados, borda fina
`consistency.rest`. Todos ≥ 3:1 sobre `elevation.card` (`#131F35`): o menor é Descanso, 3,07:1.

**Exceção ao design system.** A regra diz que lime é ação e seleção, nunca estado. O bloco de aderência já
pinta treino feito em lime hoje. A change registra a exceção em vez de deixá-la implícita, e os tokens novos
evitam hex no componente.

## D6. Visibilidade

O endpoint do atleta concatena `VISIVEL_AO_ATLETA` e `TREINO_VISIVEL_AO_ATLETA`, como
`findVisiveisParaAtletaNoPeriodo`. Treino oculto não entra em dia nem em total. Semana só com plano oculto é
`NO_DATA`, igual à semana sem plano: o atleta não recebe pista (A4).

Consequência aceita: com plano oculto na janela, atleta e treinador veem totais diferentes. Em semana já
vencida, isso ocorre com plano nunca aprovado ou rejeitado, ou com treino que ficou em revisão.

## D7. Consultas

- **Um atleta:** uma projeção dos planejados com os campos do realizado, uma dos dias com atividade sem vínculo
  e uma do início do histórico. Três, para 1 ou 53 semanas.
- **Assessoria:** as mesmas projeções por `tenant_id` e período, agrupadas em memória por atleta. 30 atletas em
  26 semanas são cerca de 4 mil linhas. O índice `(tenant_id, data_treino, status_treino)` já existe (V4).
- **Projeção, não entidade:** `TreinoPlanejado.treinoRealizado` é `@OneToOne` inverso e dispara um select por
  linha, e `TreinoRealizado.sensacoes` é EAGER.
- Atletas da lista: os mesmos do roster, com a mesma regra de ativos.

## D8. Nomes (DP4)

Um mapa só no front, `consistencyLabels.ts`. Com DP4 (b), `treinoPlanejadoEstado.ts` e o card do perfil passam
a usá-lo: "Perdido" vira "Não feito", "Feito em parte" vira "Parcial" e "Realizado" vira "Feito". Isso altera
textos entregues por `fix-coach-partial-workout-state`, que está em validação: conferir antes.

## D9. Front

```
shared/components/consistency/
  ConsistencyGrid.tsx      grade; modos interactive e static
  ConsistencyLegend.tsx    só os estados possíveis na tela
  consistencyScale.ts      cortes, cores, estado → aparência
  consistencyLabels.ts     nomes
  consistencyText.ts       frase por dia e por semana
```

**Modo `interactive` (atleta).** `role="grid"`, linhas por dia da semana, colunas por semana. Uma parada de
Tab; setas andam por dia e por semana; Home e End vão à primeira e à última semana; Enter e Espaço escolhem.
Descanso e Sem dados são alcançáveis por seta, mas o Tab volta ao último treino. O painel tem
`aria-live="polite"` e setas ‹ › de 44px que pulam descanso e dia sem dados.

**Modo `static` (treinador).** `role="img"` com resumo, mais uma lista por semana só para leitor de tela:
"Semana de 02/11: 2 de 4 feitos; não feito: Qui, Sáb". O `title` continua como apoio, nunca como única fonte.

**Atleta.** `AdherenceBlock` passa a usar a grade; `ProgressBlockCard` e "Falar com o coach" não mudam.

**Perfil.** `ConsistencyCard` ocupa o lugar do `SectionCard` "Aderência (8 semanas)". Barras semanais alinhadas
às colunas do mapa, na escala canônica de `coach-athlete-diagnosis` (≥ 90, 70–89, 40–69, < 40). Hoje
`AdherenceChart` usa 80/50; o card novo corrige isso. 4 e 12 semanas saem de uma resposta só de 12: trocar não
faz requisição.

**Lista.** `CoachConsistencyPage`, rota `/coach/consistency?atleta=<id>`. Ordem por percentual de 4 semanas
crescente, empate por nome, sem percentual no fim. Abre no primeiro da lista ou no atleta da URL. O mapa de 12
meses é buscado ao escolher e guardado enquanto a página está aberta.

Viewports do treinador: 1366×625, 1280×600 e 1093×500, os mesmos do redesign.

## D10. Atleta novo

Com `historyStart` dentro da janela: o período vira "2 de 12 semanas", e abaixo do painel aparece "Seu histórico
começa em 02/11. O mapa completa 12 semanas em 24/01/2027." A data é `historyStart + 83 dias`.

Sem treino vencido, vale a mensagem atual (N5).

Fora desta change, mas visto aqui: a sparkline do bloco 1 rotula o início como "12 sem atrás" mesmo com dias de
histórico (`StrongerBlock.tsx`).

## Pre-mortem

Pendente (task 0.2). Por onde começar: R1, a reversão do PR #157 e o texto "Não feito" para o atleta.
