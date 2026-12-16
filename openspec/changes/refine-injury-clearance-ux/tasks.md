# Tasks — refine-injury-clearance-ux

Fatia B, originada de `add-injury-clearance-flow`. Só proposal e tasks por enquanto; a spec delta
vem depois do design e do DoR. Onde a task veio da A, o número antigo está entre parênteses.

## 0. Entrada

- [ ] 0.1 Gate de fila: piloto da A (`add-injury-clearance-flow`) com uso observado. Sem isso, não
      iniciar. verify: registros do piloto (eventos de `tb_injury_event`).
- [ ] 0.2 Design das telas desta fatia (tela de espera em 3 passos, escala de 4 níveis com
      carinhas, tela "Liberação de lesão", bloco de lesão no perfil do atleta). Falta.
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
      "o treinador liberou" e a observação (CA9, CA20), texto neutro, sem conselho clínico; fechar
      por quanto tempo fica visível. verify: teste Vitest.
- [ ] 2.4 Bloco de lesão no perfil do atleta (CA25), no app dele (`AthleteProfilePage.tsx`):
      bloco de leitura, não aba (a página é placeholder e o app do atleta não tem shell de abas);
      lê `GET /me/lesao` e mostra lesão ativa, desde quando, o pedido pendente ou a última decisão
      com a observação; sem lesão ativa, o bloco não aparece. Desenho visual no design (0.2).
      verify: revisão de design + teste Vitest.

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
