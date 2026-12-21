# Tasks: fix-zone-estimated-disclosure

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. Depende da Q1 (zumbi
`add-zone-confidence-management`) e da Q2 (trilha e opção do `design.md`).

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend` (só se a Q2 confirmar Full).
Front: `src/features/athlete`, `src/types`.

---

## 0. DoR / premissas

- [x] 0.1 Confirmar em `develop` as linhas citadas. — 2026-12-20, backend `4596100`, front `afeb5d7`.
      Batem: `AthleteTrainingZonesOutputDto.java:70`, `CoachAthleteZonesController.java:31` e `:37`,
      `AtletaProgressController.java:160`, `ZonaDistribuicaoDto.java:12-31`,
      `AtletaProgressServiceImpl.java:112-132` (método vai a `:133`; a chamada é `:124`, por etapa),
      `TreinoRealizadoOutputDto.java:180`, `src/types/AthleteProgress.ts:11-18`,
      `src/types/AthleteTrainingZones.ts:58`, `ProfileHeader.tsx:82`. Mudou: `useAthleteZones.ts:5` é o
      comentário do endpoint, o hook está em `:6`. Não bate: `ExecucaoSecoes.tsx` não existe; o
      componente que renderiza `tempoEmZonas` no treinador é `ExecucaoZonas.tsx`
      (`ExecucaoTreinoDialog.tsx:62`). Achado: as zonas de FC usam o limiar, então o sinal da âncora é
      `fcLimiarEstimada` (`AncorasZonas.java:83-85`), não `fcMaxima.estimada` (D2).
- [ ] 0.2 Respostas do fundador às perguntas Q1 a Q3 e Q5 do `proposal.md` (zumbi, trilha + opção
      D1/D2, texto do aviso, voz do treinador sem sinal ao treinador) e reescrita dos trechos "conforme Q<n>" da spec. A Q4 está fora do DoR. Sem as
      respostas, o DoR não passa.
- [x] 0.3 Mapear todas as telas do atleta que mostram zona. — 2026-12-20: só o bloco de progresso
      (`ZonesBlock`, `AthleteProgressPage.tsx:147`); nenhum componente de `src/features/athlete` lê
      `tempoEmZonas`.

## 1. RED — backend (se a Q2 confirmar Full)

- [ ] 1.1 Teste do serviço: zona estimada e zona medida produzem o sinal conforme a regra D2,
      incluindo FC máxima medida com limiar ausente, limiar medido com FC máxima ausente e modo MANUAL
      (se D2 opção 3); o sinal usa a mesma âncora de `identificarZonaFC` na classificação das etapas
      (A1, A8, R2, R4).
- [ ] 1.2 IT do controller: `GET /api/v1/atletas/me/metricas/zonas` com token `ATLETA` devolve o sinal
      junto de z1..z5, sem alterar os valores (A2, A6); autorização atual preservada (N5).

## 2. GREEN — backend (se a Q2 confirmar Full)

- [ ] 2.1 Campo aditivo no DTO do endpoint do atleta (opção D1 escolhida).
- [ ] 2.2 Cálculo do sinal no serviço reusando `AncorasZonas` (regra D2 escolhida).

## 3. RED — front

- [ ] 3.1 Teste do adaptador: sinal propagado sem alterar os percentuais (A6).
- [ ] 3.2 Teste do bloco de zonas: aviso com zona estimada e sem aviso com medida (A1).
- [ ] 3.3 Teste de resposta sem o campo (N1, A7).
- [ ] 3.4 Teste da página: com `duracaoTotalSegundos = 0`, estado vazio sem aviso (A3, N2).
- [ ] 3.5 Teste do texto do aviso conforme a Q3/Q5 (A4).

## 4. GREEN — front

- [ ] 4.1 Estender `AthleteZones` com o sinal.
- [ ] 4.2 Propagar em `buildZonesReading`.
- [ ] 4.3 Renderizar o aviso no `ZonesBlock`, um por bloco, sem quebrar o layout móvel (N3, N4).

## 5. Verificação

- [ ] 5.0 `clean verify` verde no backend (se tocado); `npm run lint && npm run build && npm run
      test:run` no front. Nenhuma alteração de valor de zona em snapshot de teste existente.

## Validação pós-deploy

Leitura da métrica de sucesso (handoff HND-zone-estimada-20261220, seção 3). A5: a segunda metade do
GAP-150 não fecha aqui.

- [ ] 5.1 Leitura em produção depois do deploy em `main`: atletas em zona estimada (regra D2) contra
      atletas cuja resposta de `/atletas/me/metricas/zonas` traz o sinal e cuja tela de progresso exibe
      o aviso (alvo 100%); 0 atleta com zona estimada sem aviso. Baseline 9/10 sem aviso (2026-12-20).
  - responsável: fundador · evidência: contagem em `tb_atleta` pela regra D2, resposta do endpoint de
    um atleta estimado e um medido, e captura da tela de progresso de cada um, com a data
  - sinal de efeito (revisão de produto de 2026-12-21), sem alvo: atletas com `data_ultimo_teste_fc`
    posterior à data do deploy em `main`, contra o baseline de 1 de 10 com `data_ultimo_teste_fc`
    (2026-12-20); registrar a contagem e a data da leitura
