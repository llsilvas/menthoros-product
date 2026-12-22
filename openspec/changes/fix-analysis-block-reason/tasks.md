# Tasks: fix-analysis-block-reason

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente (2026-12-22: Q6 decidida e pre-mortem feito; seguram o DoR a 0.9, a 0.10, a 0.11, a 0.4, a 0.6 e a 0.7; 2026-12-22 DoR: 0.10 e 0.11 decididas, seguram a 0.9, a 0.4, a 0.6 e a 0.7; 2026-12-22 DoR: 0.9 decidida, seguram a 0.4, a 0.6 e a 0.7). O gap não fecha no merge.

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front:
`src/features/athlete` e `src/features/coach` (Q2 decidida: sim).

---

## 0. DoR / premissas

- [x] 0.1 Conferir em `develop` `AtletaWorkoutAnalysisServiceImpl.java:92` e
      `AnaliseWorkoutController.java:39,50`. — 2026-12-20, backend `4596100`, front `afeb5d7`: `:92`
      bate (bloco `:91-93`); `AnaliseWorkoutController.java:39,50` bate, mas é o endpoint do
      treinador (a leitura do atleta devolve `200 PENDING` em processamento e `204` para "sem
      análise", `AtletaTreinoController.java:152`). Do handoff: `WorkoutAnalysisEligibility.java:35` e
      `:43-44`, `AtletaTreinoController.java:143` e `:124`, `AthleteMessageClassifier.java:28` batem;
      o retorno por elegibilidade mudou de `:80-82` para `:79-81` e inclui o kill switch. Lidos também
      `WorkoutAnalysisListener.java:140-153`, `:238-265`, `AnaliseWorkoutServiceImpl.java:40-66`,
      `AtletaTreinoFeedbackServiceImpl.java:73`, `useAthleteWorkoutAnalysis.ts:10,49-52` e
      `WorkoutDetailDrawer.tsx:80`.
- [x] 0.0 Respostas do fundador registradas (HND-decisoes-onda-atleta-20261221), 2026-12-21. Q1 a Q5,
      Q7 a Q9 levadas ao `proposal.md`, à spec e ao design; Q4 registrada como derivada D5 candidata a
      Gate 3 (T2), sem change aberta. Q6 em conflito com o código (ver 0.8). Tamanho reavaliado para M.
- [x] 0.2 Respostas do fundador às Q1, Q2, Q3 e Q5 e reescrita dos trechos "conforme Q<n>" da spec. —
      2026-12-21. Fica pendente o treino sem RPE fora da janela (ver Q5 do `proposal.md`).
- [x] 0.5 Respostas do fundador às Q6 a Q9. — 2026-12-21: Q7, Q8 e Q9 registradas (3.4 fica; Q8 vira
      0.7; Q9 entra na 5.1). Q6 fechada pela 0.8 em 2026-12-22.
- [ ] 0.7 Custo real por análise medido (Sonnet da análise + gerador do bloco + classificador +
      tradução, por relato) e teto fixado (Q8). O envelope de R$1,10 por atleta não foi localizado e
      não serve de referência.
- [x] 0.8 Nova decisão do fundador para a Q6 reformulada (o treinador vê que a mensagem ao atleta foi
      retida por sugerir mudança de plano?). A resposta de 2026-12-21 supõe pedido do atleta, e
      `AthleteMessageClassifier.java:40-50` classifica o texto da IA. Decide se 1.11, 2.4 e 3.5 ficam.
      — 2026-12-22: **sim**, o treinador vê, na leitura existente, que a mensagem da IA foi retida por
      sugerir mudança de plano (→ A13). 1.11, 2.4 e 3.5 ficam. Mostra o fato, não o texto retido (não é
      persistido, `WorkoutAnalysisListener.java:240,258-259`).
- [x] 0.9 Confirmar o estado público do treino sem RPE e fora da janela (a Q5 decidiu o caso com
      relato) e o estado do treinador para "fora da janela" (Q3 não tem um).
      — 2026-12-22, proposta (não confirmada): **atleta**, sem RPE e fora da janela = "sem análise",
      por consequência da Q3 (só três estados), da Q5 e da Q11 (a janela corta o disparo: um relato ali
      não gera análise, então "aguardando relato" e "em análise" seriam falsos). **Treinador** não fecha
      por consequência: sem RPE em qualquer idade já cai em "sem relato" (`useAnaliseTreinoRealizado.ts`,
      `temRpe`), mas com RPE, fora da janela e sem análise não cabe em nenhum dos quatro rótulos da Q3 e
      hoje vira "indisponível" depois de 12 consultas. Pergunta ao fundador: (a) rótulo diagnóstico
      próprio "fora da janela de análise", derivado de `data_treino`, sem coluna (recomendado);
      (b) reaproveitar "sem relato"; (c) manter "indisponível".
      — 2026-12-22, decidida pelo fundador: **atleta**, sem RPE e fora da janela = "sem análise" (a
      proposta acima fica confirmada; N8). **Treinador**, com RPE, fora da janela e sem análise =
      opção (a), quinto rótulo "Fora da janela de análise", derivado de `data_treino` sem coluna nova,
      no backend (design D3.1). Q3, A14 e N8 registrados; tasks 1.13, 2.8 e 3.7.
- [x] 0.10 Decisão do fundador (Q10 do `proposal.md`, pre-mortem R-1): realizado avulso de dia passado
      entra no A6 (dar entrada no app) ou fica fora do A6 e do denominador da 5.1. Recomendação: fora,
      com derivada. Muda o texto do A6 e a consulta de cobertura da 5.1.
      — 2026-12-22: opção (a), fora do A6 e do denominador da 5.1; dar entrada pela lista de recentes é
      a derivada D6 (sem change). A6, Métrica, R5 e 5.1 ajustados.
- [x] 0.11 Decisão do fundador (Q11 do `proposal.md`, pre-mortem R-4): análise pronta de treino com mais
      de 30 dias continua visível ao atleta? Recomendação: sim (a janela corta só o disparo). Se sim,
      entra task de engenharia: buscar a análise antes de cortar pela janela
      (`AtletaWorkoutAnalysisServiceImpl.java:79-84`), com teste.
      — 2026-12-22: opção (a), a análise pronta segue visível; a janela corta só o disparo. A Q5 vale
      para treino que nunca teve análise. Task de engenharia: 2.7. A6, N6, N7 e R8 ajustados.
- [ ] 0.6 Ordem de merge com `fix-weekly-close-jump-reason` (mesmo `WorkoutDetailDrawer`; ver
      "Dependências" do `proposal.md`).
- [x] 0.3 Pre-mortem (trilha Full). — 2026-12-21: **NÃO FEITO**; o `codex exec` parou no limite de uso
      antes de devolver achados. — 2026-12-22: feito (Codex, backend `621e6fd`, front `85eb2ab`,
      veredito NO-GO). Achados conferidos no código: R-1 parcial (avulso do dia tem caminho; passado
      não), R-2 a R-6 confirmados, nenhum refutado. Viraram os riscos R5 a R10 do `proposal.md`, as
      tasks 2.5, 2.6 e 3.6, o ajuste da 5.1 e as decisões 0.10 (Q10) e 0.11 (Q11).
- [ ] 0.4 Confirmar a forma de gravar o desfecho (design D1) e a necessidade de migration aditiva.

## 1. RED — backend

- [ ] 1.1 Teste: bloco bloqueado grava motivo e a leitura o devolve ao diagnóstico (A1).
- [ ] 1.2 Teste: bloco vazio grava desfecho distinguível (A2).
- [ ] 1.3 Teste: falha distinguível de vazio (A3).
- [ ] 1.4 Teste: em processamento preservado — `200 PENDING` no atleta, `204` no treinador (A5, N1).
- [ ] 1.5 Teste: análise sem o campo novo não quebra (N2).
- [ ] 1.6 Teste: a leitura do atleta devolve "aguardando relato" para sem RPE na janela, "em análise"
      para processamento e "sem análise" para bloqueado, vazio, `FAILED`, relato fora da janela e sem
      RPE fora da janela (A6, N6, N8; Q1, Q3, Q5, 0.9).
- [ ] 1.7 Teste: resposta do atleta para análise bloqueada não contém o motivo interno (A9, N4).
- [ ] 1.8 Teste: `translation_failed = true` com bloco completo segue mostrando o bloco (N3).
- [ ] 1.9 Teste: recurso desligado mantém o comportamento atual (N5).
- [ ] 1.10 Teste: a leitura do treinador distingue `FAILED`, bloqueado e vazio, com o motivo na
      bloqueada (A8; Q2 decidida).
- [ ] 1.11 Teste: a leitura do treinador sinaliza a mensagem da IA retida por sugerir mudança de plano
      (`PRESCRICAO_CLASSIFICADOR`), distinta do bloqueio do validador, sem o texto retido e sem fila
      nova (A13; Q6 decidida em 2026-12-22).
- [ ] 1.12 Teste: a leitura (atleta e treinador) não chama LLM (A12, Q8).
- [ ] 1.13 Teste: a leitura do treinador devolve o desfecho "fora da janela" para treino com RPE, fora
      da janela e sem análise `COMPLETED`/`FAILED` (A14; 0.9).
      verify: teste em `AnaliseWorkoutServiceImplTest` — treino com RPE e `data_treino` de 31 dias
      atrás, sem linha → desfecho "fora da janela"; idem com linha `PENDING` → mesmo desfecho; 31 dias
      com análise `COMPLETED` → análise devolvida como hoje; 29 dias sem linha → vazio (`204`);
      `data_treino` nula sem linha → vazio (`204`).

## 2. GREEN — backend

- [ ] 2.1 Persistência do desfecho do bloco (design D1; migration aditiva se necessária).
- [ ] 2.2 Exposição do estado na leitura do atleta: elegibilidade com motivo (sem RPE vs. fora da
      janela) e os três estados públicos da Q3 (design D2).
- [ ] 2.3 Desfecho e motivo no DTO da leitura do treinador (A8; design D3).
- [ ] 2.4 Sinal da mensagem retida na leitura do treinador (1.11; A13).
- [ ] 2.5 Re-sync do Strava que preenche o RPE de treino já existente publica `TreinoRegistradoEvent`,
      como o `enriquecerTreinoComStrava` já faz (`StravaActivityServiceImpl.java:414-425`); hoje
      `mergeActivityIntoTreino` (`:672-674`) preenche e `registrar` não publica em UPDATE
      (`IngestaoTreinoRealizadoServiceImpl.java:86-88`). Pre-mortem R-2, risco R6.
      verify: teste em `StravaActivityServiceImplSyncTest` — treino existente sem RPE + atividade com
      `perceivedExertion` → evento publicado uma vez; treino que já tinha RPE → `never()`.
- [ ] 2.6 Falha do gerador do bloco gravada como falha de geração, distinta de bloco incompleto
      (`AthleteMessageGenerator.java:73-76` hoje devolve `Optional.empty()` e o listener grava vazio,
      `WorkoutAnalysisListener.java:242-243`); a análise do treinador continua `COMPLETED`. Forma no
      D1 (0.4). Pre-mortem R-5, risco R9; A3.
      verify: teste em `WorkoutAnalysisListenerTest` — gerador lança → desfecho de falha; gerador
      devolve bloco incompleto → desfecho vazio; os dois com `status = COMPLETED`.
- [ ] 2.7 `buscarAnalise` busca a análise existente antes de cortar pela elegibilidade
      (`AtletaWorkoutAnalysisServiceImpl.java:79` antes de `:83`): `COMPLETED` com bloco publicado é
      devolvida em qualquer idade; o kill switch (N5) continua cortando antes de tudo; fora da janela
      sem análise pronta (inclusive `PENDING` presa) cai no estado de fora da janela, não em "em
      análise". Q11, risco R8; A6, N6, N7.
      verify: teste em `AtletaWorkoutAnalysisServiceImplTest` — análise `COMPLETED` com bloco de treino
      com 31 dias → devolvida; treino com RPE e 31 dias sem análise → estado de fora da janela ("sem
      análise"), sem `PENDING`.

- [ ] 2.8 `AnaliseWorkoutServiceImpl.buscarAnalise` deriva "fora da janela" pela
      `WorkoutAnalysisEligibility` (motivo da 2.2) sobre o treino já carregado (`:36-38`), sem coluna
      nova, e o expõe no campo de desfecho do `AnaliseWorkoutOutputDto` (2.3). Design D3.1; A14.
      verify: 1.13 verde; `AnaliseWorkoutControllerTest` — o caso fora da janela responde `200` com o
      desfecho, e o caso em processamento dentro da janela segue `204` (A5).

## 3. GREEN — front

- [ ] 3.1 Renderizar os estados distinguíveis no app do atleta em vez de esconder o card (A4, A6).
- [ ] 3.2 Texto público da Q3 ("aguardando relato", "em análise", "sem análise"), sem motivo interno,
      sem chamar o guardrail de "bloqueado" e sem prometer aviso ao treinador (A7, A9, N4), com teste
      de componente por estado.
- [ ] 3.3 Mostrar o desfecho no `ExecucaoAnaliseBanner` (bloqueado, vazio, falha, sem relato; hoje a
      falha some e bloqueado/vazio se juntam) (A8).
- [ ] 3.4 Teste de componente (RED) e implementação: o estado "aguardando relato" abre o "Como foi?"
      existente (`POST /api/v1/atletas/me/realizados/{id}/feedback`), sem pedido ativo do relato (A11;
      Q1 e Q7 decididas; D5 fora).
- [ ] 3.5 Teste de componente e implementação do sinal da mensagem retida no `ExecucaoAnaliseBanner`
      ("mensagem ao atleta retida por sugerir mudança de plano"; A13).
- [ ] 3.6 Depois do envio do "Como foi?" aberto a partir do estado "aguardando relato", a leitura da
      análise recomeça (hoje `useAthleteWorkoutAnalysis.ts:76` só reconsulta com ID novo e
      `useAthleteFeedback.ts:10-22` só faz o POST). Pre-mortem R-3, risco R7; A11.
      verify: teste de componente do drawer — POST de feedback com sucesso → nova chamada a
      `AthleteAnalysisService.getByRealizado` com o mesmo ID e o card passa a "em análise".

- [ ] 3.7 `useAnaliseTreinoRealizado` mapeia o desfecho "fora da janela" para status próprio, sem
      polling, e o `ExecucaoAnaliseBanner` mostra "Fora da janela de análise" (A14; design D3.1).
      verify: `useAnaliseTreinoRealizado.test.ts` com timers falsos — resposta com desfecho "fora da
      janela" → status próprio na primeira resposta, `AnaliseService.getAnaliseTreino` chamado
      **uma vez** mesmo depois de avançar `INTERVALO_MS * MAX_CONSULTAS`, e nunca `indisponivel`
      (não há mais polling de 12 consultas para esse caso); `ExecucaoAnaliseBanner.test.tsx` — o
      status mostra "Fora da janela de análise" e não o texto de "indisponível"; treino sem RPE segue
      `semRpe` sem chamada.

## 4. Verificação

- [ ] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
- [ ] 4.2 Nenhum backfill; análises existentes seguem lendo como hoje.

## Validação pós-deploy

Leitura do GAP-153 (A10, handoff HND-bloco-analise-20261220 A5). O gap não fecha no merge.

- [ ] 5.1 Leitura em produção, por tenant, só de treinos realizados **a partir do deploy em `main`**
      (recorte da revisão de 2026-12-21: as 4 bloqueadas anteriores não têm o campo novo, sem
      backfill). Direção esperada: sobe a fração com análise e com RPE; sobe a cobertura de estado
      distinguível. O baseline de 2026-12-20 (9 de 71 com análise; 9 de 71 com RPE; bloqueado 4,
      vazio 0, falha 0, sem relato 62) é referência de ordem de grandeza, não comparação direta.
      **Sucesso (Q9, decidida em 2026-12-21):** 100% dos realizados (vinculados a planejado, Q10) a partir do deploy com estado
      distinguível, e fração com relato (`percepcao_esforco` preenchido) ≥ 20% em 30 dias após o
      deploy (baseline 9/71 = 12,7%). Consultas de leitura:
      - com análise: em `tb_treino_realizado` com `data_treino` desde o deploy, quantos têm linha em
        `tb_analise_workout` com `status = 'COMPLETED'` ÷ total (linha `FAILED` ou `PENDING` não conta;
        pre-mortem R-6); com bloco publicado: dessas, `atleta_como_foi` não nulo; com RPE:
        `count(percepcao_esforco)` ÷ total. Denominador (Q10, 2026-12-22): só realizados com
        `treino_planejado_id` não nulo; o total de avulsos do recorte é registrado à parte;
      - por estado: em `tb_analise_workout` dessas linhas, contagem por desfecho gravado (bloqueado,
        vazio, falha), mais os realizados sem RPE (sem relato);
      - número de análises no recorte, para a Q8 (custo, contra o teto fixado na 0.7);
      - cobertura: realizados vinculados a planejado do recorte sem estado distinguível = 0.
  - responsável: fundador · evidência: as duas leituras, com a data e o SHA em produção
