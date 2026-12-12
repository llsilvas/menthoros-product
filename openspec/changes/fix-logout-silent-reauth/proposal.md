# Proposal: fix-logout-silent-reauth

**Tamanho:** S · **Trilha:** Full — **não** por tamanho, mas por incerteza de desenho: a premissa
central do gap é `CANDIDATE` e depende de um desfecho que ninguém mediu (a sessão do Keycloak
sobrevive ao `end_session`?). Se o único critério fosse linhas de código, seria `XS · Fast`. A trilha
Full existe para o DoR fechar a premissa antes de escrever, não depois.
**Iniciativa:** nenhuma — fix corretivo, fora do portfólio ratificado do G5
**Gaps:** GAP-186 (P2 · CANDIDATE · BROKEN · MEDIUM · `SINGLE_ROUTE_JUSTIFIED`)
**Evidências:** EV-20261211-525
**Fonte canônica do gap:** `menthoros-brain` ›
`10-Product/Audits/menthoros-as-is/atleta/05-Gap Register.csv`
**Change irmã:** `fix-logout-redirect-to-login` (GAP-185)

## Status

- Proposta inicial (2026-12-11) — aguardando DoR em `/menthoros-workflow:implement init`.
- **`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`.**
- **Declaração de acoplamento, para o DoR decidir e não descobrir no merge:** GAP-185 e GAP-186 são
  o mesmo mecanismo visto de dois ângulos. O destino do logout é a raiz; a raiz dispara restauração
  silenciosa. Corrigir só o destino resolve o sintoma visual e deixa a reabertura de pé. Corrigir só
  a restauração deixa o usuário caindo na landing. Por isso esta change **depende** da irmã e existe
  separada por decisão do fundador. Se o DoR concluir que devem ser uma só, esta proposal é absorvida
  e os critérios de aceite migram — está dito aqui, em vez de aparecer como trabalho duplicado.
- Gap **não** fecha no merge, e não fecha também sem a medição do bloco 0.

## Problema

Depois do logout, o app volta para a raiz (`/`), e a raiz inicializa o `AuthProvider`, que tenta
restaurar sessão silenciosamente com `userManager.signinRedirect({ prompt: 'none' })`
(`AuthProvider.tsx:147-152`). A guarda contra laço é uma marca em `sessionStorage`
(`userManager.ts:83`, `menthoros:restauracao-tentada`).

`limparUsuario()` (`session.ts:47`) apenas anula a referência em memória — **não** remove a marca do
`sessionStorage` e **não** fala com o provedor. Então, se a sessão do Keycloak sobreviveu ao
`end_session` (ou se o `end_session` não chegou a executar), o retorno para a raiz reautentica o
usuário **sem pedir senha**.

É exatamente o sintoma relatado: "cliquei em Sair e continuei dentro".

O que está medido e o que não está: o **mecanismo** foi medido em código — `prompt=none` na raiz,
marca em `sessionStorage`, `limparUsuario` que não limpa a marca. O **desfecho** não foi medido,
porque exige sessão autenticada real e o teste de credencial não está autorizado. É por isso que o
gap é `CANDIDATE` e não `CONFIRMED`.

## Escopo

- Medir o desfecho com conta sintética em `develop` (bloco 0). Sem essa medição, nada é implementado.
- Limpar a marca de restauração no logout.
- Impedir `prompt=none` no retorno de um logout que o próprio app iniciou.
- Teste de fluxo como evidência, não apenas teste unitário da marca.

## Fora de escopo

- **Não** altera o destino do pós-logout (é a change irmã).
- **Não** implementa `end_session` próprio nem revogação de token no provedor.
- **Não** altera a renovação silenciosa de token (`signinSilent`), que é mecanismo diferente e
  continua necessária enquanto a sessão for válida.
- **Não** mexe no fluxo de convite nem no `ProtectedRoute`.
- **Não** declara que o logout "falha": o que se investiga é se ele é **desfeito**.

## Decisões de desenho a fechar no DoR

- **D1 — Como impedir a reabertura.** Marca explícita de "retorno de logout" consumida uma vez, ou
  checagem de referrer/`state` do provedor. A marca é o mecanismo que o código já usa; o `state` é
  mais fiel ao provedor.
- **D2 — Ciclo de vida da marca.** Quando a marca é criada, quando é consumida e quando é
  descartada — incluindo o caso de logout que falha antes do redirect.
- **D3 — Consolidar com GAP-185?** Decisão do DoR, com a consequência declarada acima.

## Critérios de aceite

- **A1.** O bloco 0 mediu o desfecho e o resultado está registrado com commit, ambiente e data —
  `REABRE` ou `NAO_REABRE`. Se `NAO_REABRE`, esta change é reescopada ou encerrada, e GAP-186 muda de
  estado em vez de virar código sem defeito.
- **A2.** Após logout, a marca de restauração não existe mais no `sessionStorage`.
- **A3.** No retorno de logout, nenhuma chamada `prompt=none` é feita.
- **A4.** A restauração silenciosa continua funcionando no primeiro carregamento normal do app —
  nenhuma regressão para o usuário que apenas reabriu a aba.
- **A5.** Teste de fluxo com conta sintética prova o comportamento ponta a ponta em `develop`.
- **A6.** Nenhuma alteração em `signinSilent` nem no `ProtectedRoute`.

## Cenários negativos

- **N1.** Logout com falha de rede antes do redirect: a marca não fica presa impedindo restauração
  legítima depois.
- **N2.** Duas abas abertas, logout em uma: a outra não reautentica nem fica num estado ambíguo.
- **N3.** Usuário faz logout e login de novo imediatamente: o login novo funciona na primeira
  tentativa, sem consumir a marca de logout.
- **N4.** Sessão do provedor já expirada no momento do logout: nenhum erro visível, destino correto.
- **N5.** `sessionStorage` indisponível: sem laço de navegação, destino correto.
- **N6.** PWA instalado reaberto offline depois do logout: cai no login.

## Riscos

- **R1.** O maior risco desta change é escrever código para um defeito que não existe. Mitigação: A1
  bloqueia a implementação atrás da medição.
- **R2.** Limpar a marca no lugar errado quebra a restauração legítima e transforma todo carregamento
  em novo login — regressão pior que o defeito. Mitigação: A4.
- **R3.** Consolidação tardia com a change irmã gera retrabalho. Mitigação: D3 decidida no DoR.
