# Tasks: fix-athlete-activity-link-visibility

`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`. DoR pendente. Refine; aguarda init na 5ª posição da
onda. Q1 a Q6 decididas em 2026-12-21 (Q1: A com o corte do A6). O gap não fecha no merge.

TDD (teste primeiro). Backend: `src/main/java/br/com/menthoros/backend`. Front:
`src/features/athlete`.

---

## 0. DoR / premissas

- [x] 0.1 Respostas do fundador às perguntas Q1, Q2 e Q4 do `proposal.md` (P-01 e o conflito A2 × A6,
      saída do estado "não vinculada", limiar do GAP-159) e reescrita dos trechos "conforme Q<n>" da
      spec. A Q3 (Gate 3) está fora do DoR. — 2026-12-21, HND-decisoes-onda-atleta-20261221.
- [x] 0.4 Respostas do fundador às perguntas Q5 (ordem na onda frente ao alerta antes do fechamento)
      e Q6 (planejado já vinculado a outra atividade) acrescentadas na revisão de 2026-12-21, e
      reescrita de N7. Veredito da revisão de produto: RECONSIDER, que virou **Refine** com a Q1 = "A
      com corte" (2026-12-21). Q5: 5ª posição; Q6: nada a mostrar.
- [x] 0.2 Conferir em `develop` as linhas citadas e o modelo de leitura do atleta. — 2026-12-20,
      backend `4596100`, front `afeb5d7`: `TreinoRealizadoOutputDto` sem `treinoPlanejado`/
      `reconciliation` (0 ocorrências) e `GET /me/treinos` em `AtletaTreinoController.java:182` batem;
      `ManualReconciliationController.java:63,86,120,151,183,230,252` batem (7, não 4);
      `EncerramentoSemanaServiceImpl.java:188` (`elegiveis`) bate. Não bate: `/me/treinos/hoje` (`:83`)
      devolve `TreinoHojeDto`, não o DTO do realizado. Achado novo: o vínculo inverso já é lido pelo
      atleta em `GET /api/v1/planos/{id}` (`PlanoTreinoController.java:79-80`,
      `TreinoPlanejadoOutputDto.java:102`, front `useShareWorkout.ts:75-86`).
- [x] 0.3 Pre-mortem (trilha Full). — incorporado na revisão de 2026-12-21 (N5 com dois níveis, N6,
      N7); handoff HND-decisoes-onda-atleta-20261221, seção 3. Não se roda outro.
- [x] 0.5 Respostas do fundador registradas (HND-decisoes-onda-atleta-20261221), 2026-12-21.

## 1. RED — backend

- [ ] 1.1 Teste: DTO do atleta expõe estado do vínculo e planejado (A1).
- [ ] 1.2 Teste: atividade vinculada traz data e tipo do planejado do próprio atleta (A5).
- [ ] 1.3 Teste: atividade sem vínculo em dia com planejado visível devolve "não vinculada" (A2, A6).
- [ ] 1.4 Teste: atividade sem vínculo em dia sem planejado não devolve "não vinculada" (A6, Q1).
- [ ] 1.5 Teste: o DTO do atleta não carrega `ReconciliationStatus` em nenhum valor (A7).
- [ ] 1.6 Teste: vínculo de outro atleta não é exposto (N1, A4).
- [ ] 1.7 Teste: planejado de plano fora de `VISIVEL_AO_ATLETA` não conta como dia com plano e não é
      exposto (N5).
- [ ] 1.8 Teste: treino com `revisaoPendente = true` em plano visível não conta como dia com plano e,
      vinculado a uma atividade, não expõe data, tipo nem estado (N6, N5).
- [ ] 1.9 Teste: atividade sem vínculo em dia cujo planejado visível já está vinculado a outra
      atividade não recebe o planejado da outra nem o estado "não vinculada" (N7, Q6).

## 2. GREEN — backend

- [ ] 2.1 Expor o estado do vínculo e o planejado (data e tipo) na leitura da atividade do atleta
      (A1, A5; fonte conforme `design.md` D1).
- [ ] 2.2 Regra do "dia com plano visível" para o estado "não vinculada" com os dois níveis,
      reaproveitando `PlanoSemanalRepository.VISIVEL_AO_ATLETA` e
      `TreinoPlanejadoRepository.TREINO_VISIVEL_AO_ATLETA` como o match manual (A2, A6, N5, N6, Q1); o planejado vinculado só é exposto se passar nos dois (A1, A5).
- [ ] 2.4 Atividade extra em dia já cumprido por outra atividade: nenhum estado nem planejado (N7, Q6).
- [ ] 2.3 Manter `hasAnyRole` dos endpoints de conciliação (A3).

## 3. GREEN — front

- [ ] 3.0 Teste de componente (RED): o item da `RecentTrainingsList` mostra data e tipo do planejado
      quando vinculado, "não vinculada" só quando o DTO indica dia com plano e nada nos demais casos
      (A1, A5, A2, A6, N6, N7; superfície `design.md` D4).
- [ ] 3.1 Item da `RecentTrainingsList` (`/athlete/training/log`) mostra estado e planejado
      correspondente com data e tipo (A1, A5); sem tela de detalhe nova (D4).
- [ ] 3.2 Estado "não vinculada" só nos casos de A2/A6 (Q1).
- [ ] 3.3 Teste de componente: nenhum texto reproduz estado interno de conciliação (A7).
- [ ] 3.4 Teste de componente: o estado "não vinculada" traz a linha de orientação para falar com o
      treinador, sem botão de escrita (A8, Q2).
- [ ] 3.5 Cobertura de teste para vínculo manual e planejado removido (N4, N2).

## 4. Verificação

- [ ] 4.1 `clean verify` verde no backend; `npm run lint && npm run build && npm run test:run` no front.
- [ ] 4.2 Nenhum endpoint de escrita criado.

## Validação pós-deploy

Leitura do GAP-159 (A9, handoff HND-vinculo-atividade-20261220 A5), re-cortada. O gap não fecha no
merge.

- [ ] 5.1 Leitura em produção, por tenant, 90 dias até a data da leitura e a partir do deploy em
      `main` (D0): atividades vinculadas e atividades em dia com treino planejado visível sem vínculo,
      com os números absolutos (baseline 2026-12-20: 8 de 71 vinculadas; 4 de 71 em dia planejado sem
      vínculo). Não usar a razão bruta vinculadas ÷ total.
      **Limiar (Q4, decidida em 2026-12-21; sem limiar de efeito, conferência do recorte):**
      vinculadas em dia com plano visível (dois níveis) ÷ (essas vinculadas + sem vínculo em dia com
      plano visível) **≥ 80% nos 30 dias a partir de D0**; baseline 8/12 = 67% (90 dias até 2026-12-20).
      Consultas de leitura:
      - vinculadas: em `tb_treino_realizado`, `count(*)` com `treino_planejado_id is not null`;
        para o limiar, só as que têm o planejado de plano visível ao atleta e `revisao_pendente = false`
        (os dois níveis);
      - em dia planejado sem vínculo: em `tb_treino_realizado` com `treino_planejado_id is null`, as que
        têm em `tb_treino_planejado` um treino do mesmo atleta na mesma `data_treino`, de plano visível
        ao atleta e com `revisao_pendente = false` (os dois níveis, N5/N6);
      - conferência da tela: para uma amostra de cada grupo, a tela do atleta mostra planejado (data e
        tipo) nas vinculadas, "não vinculada" só no segundo grupo e nada nas atividades em dia sem
        plano.
  - responsável: fundador · limiar de fechamento: ≥ 80% em 30 dias (Q4) · evidência: as duas contagens e a
    amostra da tela, com a data
