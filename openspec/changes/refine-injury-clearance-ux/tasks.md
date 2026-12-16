# Tasks — refine-injury-clearance-ux

Fatia B, originada de `add-injury-clearance-flow`. Só proposal e tasks por enquanto; a spec delta
vem depois do design e do DoR. Onde a task veio da A, o número antigo está entre parênteses.

## 0. Entrada

- [ ] 0.1 Gate de fila: piloto da A (`add-injury-clearance-flow`) com uso observado. Sem isso, não
      iniciar. verify: registros do piloto (eventos de `tb_injury_event`).
- [ ] 0.2 Design das telas desta fatia (tela de espera em 3 passos, escala de 4 níveis com
      carinhas, tela "Liberação de lesão", perfil do atleta com o brief de conteúdo do proposal).
      Falta. Prompt do perfil em `design/prompt-perfil-atleta.md`.
- [ ] 0.3 Product review, pre-mortem e DoR: rodar depois da A, não agora.
- [ ] 0.4 Spec delta (`openspec/changes/refine-injury-clearance-ux/specs/`): escrever depois do
      design; a A já tem `athlete-injury-clearance` e `coach-injury-attention` para delta.

## 1. Backend: histórico por semana e leituras

- [ ] 1.1 (ex-3.5) Histórico de dor por semana (D9): função pura sobre os check-ins já buscados pela
      task 3.4 da A; 4 semanas de segunda a domingo, com check-ins, check-ins com dor e maior dor.
      CA18. verify: testes da função (semana sem check-in, virada de semana na segunda).
- [ ] 1.2 (ex-2.4) `GET /{id}/lesao/liberacao` (`TECNICO`/`ADMIN`, sem `@RequireTenant`; CA18,
      CA21) no `InjuryClearanceController`, devolvendo pedido pendente (ou nulo), `descricaoLesao`,
      "desde quando", os três números (os mesmos da fila) e `semanas` de 1.1. **Vem depois de
      1.1** (ordem da revisão de 16/12: a leitura que depende da evidência vem depois dela).
      verify: `@WebMvcTest` + `*IT` com `jwt()` (CA11 e CA12 da A valem aqui).
- [ ] 1.3 (ex-2.4) `GET /me/lesao` (`ATLETA`; CA20): `temLesao`, `descricaoLesao` e o último
      `CLEARANCE_REQUESTED` (tipo, `status`, data do pedido, data e observação da decisão), sem o
      corte de episódio da fila. Antes de criar, conferir se o front do atleta já recebe
      `temLesao` por outro endpoint; se sim, devolver só o pedido.
      verify: `@WebMvcTest` + `*IT` com `jwt()`.
- [ ] 1.4 Canal da observação de decisão sem pedido (CA24): o que o `GET /me/lesao` devolve (ou a
      rota que o design fixar) quando o treinador libera sem pedido do atleta. Depende de 1.3 e do
      design (0.2). verify: teste do caso "sem pedido, com observação".
- [ ] 1.5 (condicional à decisão de Open Question) `GET /api/v1/atletas/me/perfil` (`ATLETA`):
      campos do `Atleta` (objetivo, nível, dias, volume, longão) e o onboarding quando concluído
      (duração, restrições, modalidade, canal, marca/modelo), se a opção (a) for a escolhida; na
      (b), nenhum endpoint novo e o front lê o onboarding e só exibe concluído. verify:
      `@WebMvcTest` + `*IT` com `jwt()`.

## 2. Frontend: atleta

- [ ] 2.1 (ex-4.2) Escala de 4 níveis com carinhas (D10) no check-in com lesão ativa: quatro
      botões gravando 0 / 2 / 5 / 8 em `doresMusculares`, rosto em contorno (SVG inline,
      `aria-hidden`), cor do verde ao vermelho, rótulo em texto e `aria-pressed` (CA19). Estender a
      regra do inline (task 4.2c da A) para os quatro níveis: campo não editado vai com o valor
      salvo. verify: teste Vitest + `npm run lint && npm run build && npm run test:run`.
- [ ] 2.2 (ex-4.2b) Tela de espera em 3 passos (design "Atleta · aguardando o coach"), lendo
      `GET /me/lesao`: tipo do sinal no passo 1, histórico de dor "aguardando" no passo 2,
      "Nada muda no seu plano até o treinador confirmar" e o botão vermelho "A dor voltou"
      (CA20, CA5). verify: teste Vitest + gate do front.
- [ ] 2.3 (ex-4.2b) Resultado da decisão no check-in: "o treinador manteve a recuperação" /
      "o treinador liberou" e a observação (CA9, CA20), texto neutro, sem conselho clínico. O
      aviso some no próximo check-in que o atleta salvar (decidido 16/12; a leitura durável é o
      bloco do perfil, 2.4). verify: teste Vitest.
- [ ] 2.4 Perfil do atleta: bloco de lesão (CA25), no app dele (`AthleteProfilePage.tsx`): bloco
      de leitura, não aba; lê `GET /me/lesao` e mostra lesão ativa, desde quando, o pedido
      pendente ou a última decisão com a observação; sem lesão ativa, o bloco não aparece.
      Desenho visual no design (0.2).
- [ ] 2.5 Perfil do atleta: seções de leitura (CA26), na mesma página e na ordem do brief:
      identidade (nome, e-mail, assessoria, logo), "O que eu contei" (objetivo, nível, modalidade,
      dias, tempo por treino e resumo da próxima prova com link para a tela de provas; sem volume
      semanal, maior treino recente, percepção de condicionamento, restrições nem histórico de
      lesões), relógio (`IntervalsIcuConnectionCard` com marca, modelo e canal do onboarding) e
      privacidade (aceite, versão e data; aviso quando `lgpdConsentGranted = false`). Não mostrar
      dados do treinador (volume/longão do plano, fase, FC, pace, limiar). CTA "Completar meu
      perfil" quando o onboarding está em rascunho, abrindo o onboarding de 5 passos. Fonte
      conforme a Open Question de 1.5. verify: teste Vitest + gate do front.
- [ ] 2.6 Estados do perfil no design e no front: perfil incompleto, sem lesão, lesão ativa sem
      sinal, pedido pendente, decisão recente e relógio desconectado (CA25, CA26). verify:
      revisão de design + teste Vitest.

## 3. Frontend: treinador

- [ ] 3.1 (ex-4.3b) Tela "Liberação de lesão" (design "Coach · decisão de liberação"; rota nova a
      partir do Inbox), lendo `GET /{id}/lesao/liberacao`: sinal do atleta, tabela de 4 semanas,
      "Sua decisão" só leitura (efeito em texto fixo, "Ajustar temporada", observação, "Manter
      restrição", "Liberar…" com confirmação em dois passos, CA22). O card do Inbox da A passa a
      abrir esta tela. verify: testes + gate do front.

## 4. Validação

- [ ] 4.1 (ex-4.4) E2E: atleta pede liberação → tela de espera → treinador abre a tela e confirma
      em dois passos → check-in do atleta sem lesão e com o resultado da decisão.
      verify: `E2E (Playwright)` verde.
- [ ] 4.2 Homelab (leitura): `GET /{id}/lesao/liberacao` com 4 semanas e `GET /me/lesao` com o
      último pedido depois de um ciclo de recusa. Esperado: `semanas` com 4 linhas de segunda a
      domingo e `comDor`/`maiorDor` coerentes com os check-ins; `GET /me/lesao` com
      `status = DECLINED` e a observação; o check-in gravando 0 / 2 / 5 / 8 nos quatro botões.
