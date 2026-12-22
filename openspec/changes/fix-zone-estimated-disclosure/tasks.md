# Tasks: fix-zone-estimated-disclosure

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR READY em 2026-12-21 (spec-reviewer; passada
cruzada do Codex dispensada pelo fundador na mesma data, ver 0.7). Init em 2026-12-21.
Implementação autorizada pelo fundador em 2026-12-21 (`/menthoros-workflow:implement run`). Backend
`0277b2f` e front `47c510d` na branch `fix/fix-zone-estimated-disclosure`. Nome do campo:
`zonesEstimated` (o design dizia `zonaEstimada`; identificador novo em inglês pela ADR-0007 do backend). Q1 a Q5 decididas em 2026-12-21
(HND-decisoes-onda-atleta-20261221): trilha Full · S, D1 opção A, regra "estimada" =
`fcLimiarEstimada` e `modo_zonas_fc != MANUAL`.

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`.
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
- [x] 0.2 Respostas do fundador às perguntas Q1 a Q3 e Q5 do `proposal.md` (zumbi, trilha + opção
      D1/D2, texto do aviso, voz do treinador sem sinal ao treinador) e reescrita dos trechos "conforme Q<n>" da spec. A Q4 está fora do DoR. — 2026-12-21, ver 0.4.
- [x] 0.3 Mapear todas as telas do atleta que mostram zona. — 2026-12-20: só o bloco de progresso
      (`ZonesBlock`, `AthleteProgressPage.tsx:147`); nenhum componente de `src/features/athlete` lê
      `tempoEmZonas`.
- [x] 0.4 Respostas do fundador registradas (HND-decisoes-onda-atleta-20261221), 2026-12-21. Q1
      absorver e arquivar a zumbi; Q2 Full · S, sinal `fcLimiarEstimada`, MANUAL = medido; Q3 voz do
      treinador; Q4 derivada D2 candidata a Gate 3, sem change; Q5 aviso sem sinal ao treinador
      aceitável.
- [x] 0.5 Arquivar a zumbi `add-zone-confidence-management` (Q1) em
      `changes/archive/YYYY-MM/YYYY-MM-DD-add-zone-confidence-management/`, registrando no `tasks.md`
      dela que só a task 2.1 (zonas estimadas por fallback, limiar de FC) foi absorvida aqui e o resto
      não foi feito. Fora da pasta desta change: executar pelo fluxo de arquivamento, não no refine.
      Feito 2026-12-21: arquivada em `changes/archive/2026-12/2026-12-21-add-zone-confidence-management/`,
      sem aplicar a spec delta dela; registro do que foi e não foi absorvido no `tasks.md` dela.
- [x] 0.6 Pre-mortem da trilha Full — 2026-12-21, Codex (`codex exec`, read-only). Cinco achados,
      todos conferidos no código e registrados como R5-R9 no `proposal.md`, com mitigação nas tasks
      1.1, 5.0 e 5.1. Nenhum achado ficou como suposição a verificar.
- [x] 0.7 DoR — 2026-12-21, `spec-reviewer` sobre o product `8d1c0d3c`: READY, sem Critical/Major,
      6 Minor. Passada cruzada do Codex NÃO rodou (limite de uso da conta); dispensada pelo fundador em
      2026-12-21 (registrado em **Decisões:** do proposal). Destino dos Minor:
      (1) nível de teste e comando por critério → linhas `verify:` desta lista;
      (2) fixture do A8 com limiar e FC máxima ausentes e `ZonaTreinoService` real → já na 1.1;
      (3) "mediu" ou "registrou" no texto (R8) → task 0.8, bloqueia o GREEN da 3.5;
      (4) limiar 0 daria "medida" → descartado: `ck_atleta_fc_limiar` exige 100-200 ou nulo
      (`V6__Add_atleta_physiological_fields.sql:69`);
      (5) estado do DoR depois de arquivar a zumbi → coberto pela 0.5;
      (6) 5.1 sem data → prazo acrescentado na 5.1.
- [x] 0.8 Fixar a redação do aviso: "mediu" ou "registrou" (R8; o sinal só prova que o limiar não está
      gravado). Decisão de texto do fundador/CPO, mantida a voz do treinador (Q3). Antes do GREEN da 3.5.
      verify: texto fixado aqui e igual à string do teste 3.5.
      Decidido 2026-12-21 pelo fundador: "registrou". Texto final: "Seu treinador ainda não registrou seu
      limiar: estas zonas são uma estimativa." (front `b7ad512`).

## 1. RED — backend

- [x] 1.1 Teste do serviço: zona estimada e zona medida produzem o sinal pela regra decidida
      (`fcLimiarEstimada` e `modo_zonas_fc != MANUAL`), incluindo FC máxima medida com limiar ausente
      (aviso), limiar medido com FC máxima ausente (sem aviso) e modo MANUAL com limiar ausente (sem
      aviso); o sinal usa a mesma âncora de `identificarZonaFC` na classificação das etapas
      (A1, A8, R2, R4). O teste de A8 usa o `ZonaTreinoService` real, sem mock de
      `identificarZonaFC`, e inclui limiar e FC máxima ausentes ao mesmo tempo (R5).
      verify: `./mvnw test -Dtest=AtletaProgressServiceImplTest` vermelho antes da 2.2, verde depois.
- [x] 1.2 IT do controller: `GET /api/v1/atletas/me/metricas/zonas` com token `ATLETA` devolve o sinal
      junto de z1..z5, sem alterar os valores (A2, A6); autorização atual preservada (N5).
      verify: IT vermelha antes da 2.1, verde depois; `./mvnw clean verify` no fim da seção 2.

## 2. GREEN — backend

- [x] 2.1 Campo aditivo em `ZonaDistribuicaoDto` (D1 opção A).
      verify: 1.2 verde; nenhum teste existente de `ZonaDistribuicaoDto` alterado.
- [x] 2.2 Cálculo do sinal em `getDistribuicaoZonas` reusando `AncorasZonas`: `fcLimiarEstimada()` e
      modo FC != MANUAL (`fcLimiarEstimada()` sozinho não olha o modo).
      verify: 1.1 verde nos quatro casos.

## 3. RED — front

- [x] 3.1 Teste do adaptador: sinal propagado sem alterar os percentuais (A6).
- [x] 3.2 Teste do bloco de zonas: aviso com zona estimada e sem aviso com medida (A1).
- [x] 3.3 Teste de resposta sem o campo (N1, A7).
      verify (3.1-3.5): `npm run test:run` vermelho antes da seção 4, verde depois.
      Feito 2026-12-21: 4 vermelhos antes da seção 4, 3420/3420 verdes depois. A 3.5 fixa o texto base da
      Q3 ("Seu treinador ainda não mediu seu limiar: estas zonas são uma estimativa."); se a 0.8 trocar
      "mediu" por "registrou", muda a string em `ZonesBlock.tsx` e nos testes que a citam.
- [x] 3.4 Teste da página: com `duracaoTotalSegundos = 0`, estado vazio sem aviso (A3, N2).
- [x] 3.5 Teste do texto do aviso: voz do treinador; texto final com "registrou" (0.8) (Q3, A4).

## 4. GREEN — front

- [x] 4.1 Estender `AthleteZones` com o sinal.
- [x] 4.2 Propagar em `buildZonesReading`.
- [x] 4.3 Renderizar o aviso no `ZonesBlock`, um por bloco, sem quebrar o layout móvel (N3, N4).
      verify (4.1-4.3): 3.1-3.5 verdes; `npm run lint && npm run build`.

## 5. Verificação

- [x] 5.0 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no
      front. Nenhuma alteração de valor de zona em snapshot de teste existente. E2E
      `tests/e2e/athlete/progress.spec.ts` com variante que traz o sinal (R6). A conferência no ambiente
      de testes foi para a 5.2 (só roda depois do merge em `develop`).
      verify: saídas verdes dos comandos acima.
      Feito 2026-12-21: backend `clean verify` 15860 testes (490 pulados, preexistentes) + 431 IT, 0
      falhas; front lint limpo, build ok, 3420/3420 unitários, E2E `progress.spec.ts` 4/4.
      QA (`/menthoros-workflow:qa`): code-reviewer, security-reviewer, frontend-reviewer e
      clean-code-reviewer sem Critical; único Major é a decisão de texto da 0.8. Minor acolhido: asserção
      de `$.zonesEstimated` no teste do controller (`6e88fa1`). Minor descartado: MANUAL com faixas nulas
      (proibido por `ck_atleta_zonas_manuais_fc`, V108).

## Validação pós-deploy

**Estado:** VALIDATION_PENDING

PRs mergeados em `develop` em 2026-12-22: backend #295 (`621e6fd`), front #258 (`85eb2ab`). Deploy em testes não observado ainda; 5.2 antes da promoção para `main`, 5.1 até 30 dias depois dela.

Leitura da métrica de sucesso (handoff HND-zone-estimada-20261220, seção 3). A5: a segunda metade do
GAP-150 não fecha aqui.

- [ ] 5.1 Leitura em produção depois do deploy em `main`: atletas em zona estimada (`fc_limiar` nulo e
      `modo_zonas_fc <> 'MANUAL'`) com tempo em zona no período (sem tempo em zona o aviso não aparece,
      por A3; R9) contra
      atletas cuja resposta de `/atletas/me/metricas/zonas` traz o sinal e cuja tela de progresso exibe
      o aviso (alvo 100%); 0 atleta com zona estimada sem aviso. Baseline 9/10 sem aviso (2026-12-20).
  - prazo: 30 dias depois do deploy em `main`
  - responsável: fundador · evidência: contagem em `tb_atleta` pela regra da Q2, resposta do endpoint de
    um atleta estimado e um medido, e captura da tela de progresso de cada um, com a data
  - sinal de efeito (revisão de produto de 2026-12-21), sem alvo: atletas com `data_ultimo_teste_fc`
    posterior à data do deploy em `main`, contra o baseline de 1 de 10 com `data_ultimo_teste_fc`
    (2026-12-20); registrar a contagem e a data da leitura

- [x] 5.2 Antes do PR `develop → main`: no ambiente de testes, endpoint real → tela de progresso com um
      atleta estimado e um medido; backend publicado antes do front (R6, R7).
  - responsável: fundador ou engenharia · evidência: resposta do endpoint e captura da tela de cada
    atleta, com a data e o SHA observado no ambiente · prazo: antes da promoção para `main`
  - critério: A1, A2 · ambiente: testes (Railway `develop`) · componente: backend e front
  - SHA ou versão: backend `621e6fd` (deploy SUCCESS 2026-12-22 09:20:46 UTC), front `85eb2ab`
    (deploy SUCCESS 2026-12-22 09:21:06 UTC), lidos no Railway · data: 2026-12-22
  - resultado: aprovado · evidência: um mesmo atleta de teste, com treino importado por `.fit` (FC por
    volta), observado pelo fundador na tela Progresso: gráfico de zonas com tempo nas zonas esperadas;
    com limiar de FC vazio o aviso aparece; depois de o treinador cadastrar o limiar, o aviso some
  - responsável: fundador · limitações: um atleta nos dois estados em vez de dois atletas; sem captura
    de tela nem resposta do endpoint anexadas (relato do fundador); modo MANUAL não exercitado; backend
    e front publicados com 20 s de diferença, ordem de término do deploy não conferida
