---
seq: 24
change: add-athlete-minimum-registration
gate: qa
kind: review
round: 1
reviewer: frontend-reviewer
verdict: não informado
commit: 72558fa
date: 2026-12-28
---
# Revisão frontend — add-athlete-minimum-registration (`98b594f...HEAD`)

Raiz: `/Users/leandrosilva/dev/workspace/menthoros-workspace/.worktrees/front-add-athlete-minimum-registration`

## Veredito
Nenhum achado Critical nem Important. Há 6 Minor; nenhum bloqueia o PR.

## Critical
Nenhum.

## Important
Nenhum.

## Minor

1. **Objetivo só com espaços derruba o cadastro mínimo** — `src/components/features/atleta/AtletaDialog.tsx:56-57,85`
   - `vazio()` só reconhece `''`. Com nome, e-mail e objetivo `"   "`, o `POST` leva `objetivo: "   "`, o `@Pattern` do backend recusa e o diálogo mostra "Revise os dados informados: Objetivo é obrigatório", num campo que é opcional (design D5: o front omite o vazio).
   - Fix: em `toPayload`, `objetivo: form.objetivo.trim() ? form.objetivo : ''`. Na edição, `apagou('objetivo')` também deve usar o texto aparado.

2. **"Liberar para treino" não avisa o efeito sobre lesão já registrada** — `src/features/coach/components/LiberarTreinoDialog.tsx:52,63-74`
   - Cenário: atleta criado com "Possui lesão" marcado, ainda pendente só de `onboarding`.
   - Responder "Sim" substitui a descrição gravada e cancela o pedido de liberação em aberto (`AtletaServiceImpl.liberarParaTreino`). Responder "Não" mantém a lesão (CA9), mas o toast diz só "liberado para treino". Nos dois casos o diálogo não informa que já há lesão.
   - O comportamento do servidor segue o design; falta o texto.
   - Fix: helper fixo no diálogo, por exemplo "'Não' não remove lesão já registrada; 'Sim' substitui a descrição atual". Para mostrar a lesão atual, buscar o atleta por `buscarAtletaPorId` ao abrir.

3. **Lista do que falta fica truncada na carteira (CA3)** — `src/features/coach/components/AthleteNameCell.tsx:71-75`
   - A linha usa `noWrap` numa coluna de `minWidth: 160`. Um atleta mínimo tem oito itens, e o texto corta logo depois de "falta objetivo". O restante só aparece no `title`, inacessível por toque ou teclado.
   - Fix: resumir na célula ("Cadastro pendente: 8 itens") e pôr a lista num `Tooltip` focável.

4. **Inbox mostra fase ou "Corrida" no lugar de objetivo vazio (CA13)** — `src/features/coach/adapters/coachInboxAdapters.ts:242` (renderizado em `CoachInboxPage.tsx:864`)
   - A linha não mudou no diff, mas o objetivo vazio passa a existir agora. O design D6 pede "—" para vazios.
   - Fix: `discipline: profile?.objetivo ?? '—'`, ou manter o fallback e registrar a exceção na change.
   - A idade está correta: o `0` é ocultado por `selected.age > 0`.

5. **Descrição de lesão escondida ainda vai no `POST` (anterior a este diff)** — `src/components/features/atleta/AtletaDialog.tsx:89-95`
   - Cenário: marcar "Possui lesão", digitar, desmarcar e salvar. O corpo leva `temLesao: false` com `descricaoLesao`, e `createAtleta` grava o texto (dado de saúde que o treinador desistiu de registrar). `toAlteracoes` já trata o caso na edição (linha 114); a criação não.
   - Fix: em `toPayload`, `descricaoLesao: form.temLesao ? form.descricaoLesao : ''`.

6. **Convenções e tipos**
   - `LiberarTreinoDialog.tsx:31-42` chama `AtletasService` direto no componente. O `CLAUDE.md` do front pede um hook (`useLiberarTreino`).
   - `src/types/Atleta.ts:24-28` ainda diz que o e-mail é "opcional para criar". Agora é obrigatório no `POST`; ajustar o comentário e o tipo (`email: string` em `CreateAtleta`).
   - `AtletaDialog.tsx:95`: o `as unknown as CreateAtleta` desliga a checagem do payload. Uma montagem tipada com spreads condicionais dispensa o cast.

## Segurança
- Sem segredo, `VITE_*` novo, `dangerouslySetInnerHTML` ou log de PII no diff de produção.
- O `motivo` do lote e o `message` do 422 são renderizados como texto.
- `liberarParaTreino` usa o `OpenAPI` central. No backend, o endpoint tem `@PreAuthorize`, `@RequireTenant` e busca por tenant.
- Remover a rota de onboarding do treinador não é o controle de acesso: o servidor restringe a escrita a `ATLETA`.

## Contrato conferido com o backend (`d041b35...HEAD`)
- `POST /api/v1/atletas/{id}/release`: caminho, corpo (`temLesao`, `descricaoLesao` até 1000), 204 e 422 com `message` batem.
- Os nomes de `pendingFields` batem com os rótulos do front; `registrationBlocked` bate.
- O front deixar de enviar `nivelExperiencia` no onboarding é seguro: o campo é anulável e a conclusão usa o nível do atleta.
- O motivo da recusa aparece na geração individual (que vai pelo lote) e no lote.

## Verificação executada
- `tsc -p tsconfig.app.json --noEmit`: sem erros.
- ESLint em `src/features`, `src/components/features/atleta`, `src/hooks`, `src/types`, `src/api`: sem problemas.
- Vitest em `src/features/coach`, a página de onboarding, o diálogo de atleta, `src/pages` e `src/hooks`: 1916 passaram, 0 falhas.
- Não executados: `npm run build`, a suíte Vitest completa e o Playwright. Os specs E2E foram só lidos (o de cadastro pendente) ou nem isso.
