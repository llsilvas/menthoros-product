# Protótipo — Prova fora do plano (atividade avulsa com cara de prova)

## Contexto medido (produção, 31/12/2026)
Carla Oliveira e Leandro Silva correram a São Silvestre em 31/12 sem prova no plano.
O Garmin importou a atividade como treino CONTÍNUO avulso (reconciliation_status NAO_PLANEJADO,
treino_planejado_id nulo), a análise rodou e foi vista, mas:
- não existe tb_prova para eles;
- o plano semanal do treinador só mostra planejados e a soma fica errada;
- não há tela de detalhe da atividade para o atleta.

Dados reais de 31/12 (usar no protótipo):
- Carla Oliveira — 15,452 km, 2:04:40, pace ~8:04/km, FC média 156 / máx 178, 402 m de subida, RPE 2, Garmin Forerunner 970.
- Leandro Silva — 15,418 km, 2:04:41, FC média 133 / máx 161, 294 m de subida, RPE 4.
- Semana 28/12 a 03/01 aprovada e ativa:
  - Carla: planejado 11,2 km, objetivo "retomar corrida com segurança" (pubalgia), exibido hoje 7 km de 11,2.
  - Leandro: planejado 10,5 km, objetivo "reduzir carga", exibido hoje 5,4 de 10,5.
  - Dia 31/12 não tinha treino planejado.
- Com a prova, o executado real da semana fica ~22,4 km (Carla) e ~20,8 km (Leandro), ~200% do planejado.

Contrato de API já existente (não inventar campos novos sem marcar como proposta):
- GET /me/treinos devolve etapasRealizadas (splits), tempoEmZonas, paceMedia, temTrajeto.
- GET /me/realizados/{id}/analise e GET /me/realizados/{id}/trajeto.
- Existem 32 splits em tb_etapa_realizada, zonas por FIT_RECORDS, gpsTrace.

## O que prototipar (telas HTML estáticas, PT-BR, sem código de produção)
1. Coach — Plano da semana com atividade avulsa no dia 31/12:
   - linha do dia 31/12 com a corrida avulsa (15,4 km, 2:04:40, fonte Garmin), chip "não planejado";
   - a linha entra na soma do volume realizado da semana (mostrar 22,4 de 11,2 km com destaque de excesso);
   - pergunta/ação "É uma prova?" na linha.
2. Coach — Dialog "Essa atividade é uma prova?":
   - campos data (31/12), tipo (rua/trail/outro), distância (15,4 km) editáveis;
   - aviso quando distância divergir mais de 3% (proporcional à distância da prova vs realizada);
   - explicar que confirmar cria a prova retroativa já fechada com a atividade, sem reabrir a revisão da semana;
   - ações: Confirmar prova / Não é prova.
3. Coach — Plano da semana depois de confirmado:
   - prova aparece como realizada (tempo, distância, link "ver análise"), semana sem a pergunta pendente.
4. Atleta — entrada para o detalhe da atividade:
   - pode ser o card "Treino feito" do dia e/ou item da lista de treinos recentes, ambos clicáveis com indicação de detalhe.
5. Atleta — Tela de detalhe da atividade (mobile-first):
   - topo com nome/distância/data e fonte Garmin;
   - resumo: distância, tempo, pace médio, FC média/máx, elevação, RPE;
   - seções: splits por km, tempo em zonas, mapa (placeholder do traço), análise do dia;
   - estados loading/vazio/erro desenhados ou anotados.
6. Atleta — Minhas provas:
   - prova confirmada aparece como realizada com tempo, distância e link para a atividade.

## Base de design (usar, não inventar)
- Design system: /workspace/menthoros-product/openspec/specs/design-system/spec.md
- Tokens: /workspace/apps/menthoros-front/src/shared/design-tokens/*.ts e src/theme/tokens.ts
  (canvas #0A1628, card #131F35, lime #BDDE5A, texto #F8FAFC/#94A3B8, MUI, dark-first).
- Referências de tela reais:
  - /workspace/apps/menthoros-front/src/features/coach/components/CurrentWeekPlan.tsx
  - /workspace/apps/menthoros-front/src/components/features/planos/PlanoSemanaPanel.tsx
  - /workspace/apps/menthoros-front/src/features/coach/components/RecentTrainingsPanel.tsx
  - /workspace/apps/menthoros-front/src/features/coach/components/ExecucaoTreinoDialog.tsx
  - /workspace/apps/menthoros-front/src/features/athlete/pages/AthleteHomePage.tsx
  - /workspace/apps/menthoros-front/src/features/athlete/components/TodayCompletedCard.tsx
  - /workspace/apps/menthoros-front/src/features/athlete/components/RecentTrainingsList.tsx
  - /workspace/apps/menthoros-front/src/features/athlete/pages/AthleteRacesPage.tsx
- Skill de design no repo: /opt/data/menthoros-frontend/.claude/skills/ui-ux-pro-max/SKILL.md
- Princípios UX: hierarquia clara, contraste WCAG AA, alvos de toque >=44px no atleta, mobile-first,
  estados de loading/erro/vazio, microcopy em PT-BR direto e sem vícios de IA, sem travessões.

## Entregáveis
- Um HTML por tela (arquivos: 01-coach-semana-avulsa.html, 02-coach-dialog-prova.html,
  03-coach-semana-confirmada.html, 04-atleta-entrada-detalhe.html, 05-atleta-detalhe-atividade.html,
  06-atleta-minhas-provas.html), cada um autocontido (CSS inline) e abrível no navegador.
- index.html listando as telas com links.
- README.md curto: o que foi desenhado, decisões de UX, o que é dado real vs placeholder, e o que é
  proposta nova de contrato de API (marcar explicitamente).
- Não alterar nenhum arquivo de app, não rodar git, não rodar openspec. Só criar os arquivos nesta pasta.
