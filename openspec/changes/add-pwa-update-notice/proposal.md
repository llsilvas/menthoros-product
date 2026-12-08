**Tamanho:** M · **Trilha:** Full (reclassificada de S · Fast em 2026-12-07, decisão PWA-D13; ver "Reclassificação")
**Iniciativa:** nenhuma — correção operacional nascida de um incidente de entrega (2026-11-05), sem iniciativa no G5
**Gaps:** nenhum
**Decisões:** PWA-D11 a PWA-D28 (fundador, 2026-12-07) e PWA-D29 (fundador, 2026-12-08)
**Evidências:** `menthoros-brain/10-Product/Engineering Workflow/R10-Agentic Delivery Readiness/30-Execution Receipt - Piloto Operacional.md` e a pasta `30-evidencias-piloto-add-pwa-update-notice/`

## Why

O front é um PWA (`vite-plugin-pwa`, `registerType: 'prompt'`). Depois de um deploy, o service
worker novo fica **em espera** e o antigo continua servindo o bundle precacheado; a versão nova só
ativa quando todas as abas do app são fechadas. Reload comum não resolve.

Aconteceu em 2026-11-05: o PR #194 (`coach-editar-treino-aprovado`) estava em `develop` e publicado,
mas o treinador não via o lápis nem o chip "Aprovado" na aba Plano da Caixa de entrada. Foram
necessários diagnóstico no banco e no bundle publicado para concluir que era cache do service
worker. Treinador costuma deixar a aba aberta o dia todo, então toda entrega de front fica
invisível até um cold start que ele não sabe que precisa fazer.

O `prompt` foi escolhido de propósito: um reload automático no meio do fluxo PKCE perderia o
`state`, e no meio de um formulário perderia o que foi digitado. Esta change mantém a garantia e a
torna verdadeira também entre abas: **nenhuma aba recarrega sem um clique nela mesma.**

## What Changes

- **Aviso de versão nova** (Snackbar MUI no topo, não modal), com o texto de PWA-D18: título
  "Nova versão disponível", mensagem "Salve o que estiver fazendo. A atualização recarregará esta
  página.", ações **Agora não** e **Atualizar**, nesta ordem. Montado no `ProtectedRoute`, depois dos
  gates de sessão: não existe em rota pública, no callback OIDC, nem enquanto a sessão é verificada.
- **Observação do service worker pela API nativa**, no lugar do cliente do plugin
  (`virtual:pwa-register`). O cliente do plugin recarrega toda aba que viu o aviso, não funciona na
  aba de primeira visita e deixa de avisar depois do primeiro deploy (`design.md`, D1–D4).
- **Regra única de reload (PWA-D24):** uma aba só recarrega quando há, ao mesmo tempo, uma
  intenção explícita de atualização registrada **nela** (um clique válido) e uma condição
  verificável de ativação da versão nova. Eventos repetidos ou concorrentes não causam segundo
  reload.
- **Só a aba que clicou recarrega**, e só depois que o service worker novo ativou. As outras abas
  não recarregam e voltam a mostrar o aviso; nelas, "Atualizar" recarrega direto.
- **"Agora não"** dispensa o aviso até a próxima mudança de estado: novo deploy, ativação por outra
  aba, reload da aba, ou falha de uma atualização pedida.
- **Falha de atualização:** se o service worker não ativar em 15 s, o aviso informa e permite tentar
  de novo. Sem reload.
- **Recuperação na tela de erro** (PWA-D12): a `ErrorPage` ganha "Recarregar a página", para a aba
  que ficou com JS antigo e falhou ao carregar um chunk. Não depende do `ProtectedRoute` nem do
  aviso.
- **Checagem periódica** (`registration.update()` a cada 60 min) para abas abertas o dia todo.
- **Identidade de build** em `<html data-build>` (`VITE_BUILD_ID`, padrão `local`), para o E2E
  provar qual versão cada aba carregou. Em produção o valor fica `local`; a validação pós-deploy
  usa o hash do `index-*.js`.
- **E2E de atualização real** com duas builds distinguíveis na mesma origem.
- Vale para treinador e atleta (mesmo app, mesmo service worker).

**Fora de escopo:** `autoUpdate` e `clientsClaim`; reload forçado ou automático, inclusive em falha
de chunk; changelog/"o que mudou"; mudar o precache, `navigateFallbackDenylist` ou `runtimeCaching`;
reformular o tratamento de erros; mover o aviso ou redesenhá-lo; aviso em dev (o service worker só
registra em `PROD`); preencher `VITE_BUILD_ID` no CI/Railway; remover a dependência `workbox-window`.

## Capabilities

### New Capabilities
- `pwa-app-update`: aviso de versão nova, atualização por aba e recuperação de aba incompatível
  (`specs/pwa-app-update/spec.md`).

### Modified Capabilities
<!-- Nenhuma. -->

## Critérios de aceite

Os requisitos e cenários normativos estão em `specs/pwa-app-update/spec.md`. Cada critério abaixo
aponta o nível de teste que o verifica (`design.md`, "Distribuição dos cenários").

1. Primeira instalação do service worker não mostra aviso em nenhum momento, da instalação à
   ativação. *(unitário, E2E)*
2. Dada uma versão nova em espera e a aba em rota autenticada, o aviso aparece com o título
   "Nova versão disponível", a mensagem "Salve o que estiver fazendo. A atualização recarregará
   esta página." e as ações "Agora não" e "Atualizar", nesta ordem — também na aba que nunca teve
   controller. *(unitário, componente, E2E)*
3. Em rota pública, no callback OIDC ou com a sessão em verificação, o aviso não é montado; ao
   entrar em rota autenticada, aparece. *(componente)*
**Regra de reload (PWA-D24), de que os critérios 4 a 10c são casos:** a aba recarrega somente
quando coexistem (i) uma intenção explícita de atualização registrada localmente — um clique em
"Atualizar" nesta aba, ainda dentro do prazo — e (ii) uma condição verificável de ativação da versão
nova — um worker classificado como versão nova em `activated`. Sem as duas, não há reload. Com as
duas, há exatamente um.

4. "Atualizar" numa aba com versão em espera envia `SKIP_WAITING` uma vez e recarrega **essa** aba
   uma única vez quando o service worker ativa; depois do reload a aba mostra a build nova e a
   sessão continua ativa — a aba volta à mesma rota autenticada, mostra dado vindo da API e não
   passa pela tela de login (`design.md`, "Sessão ativa nos testes"). *(unitário, E2E)*
5. Dadas duas abas com o aviso, quando A clica "Atualizar": B não recarrega, mantém o valor digitado
   num campo, continua na build antiga e volta a mostrar o aviso — inclusive se tinha clicado
   "Agora não". *(unitário, E2E)*
6. Na aba B desse estado, "Atualizar" recarrega direto e B passa à build nova. *(unitário, E2E)*
7. "Agora não" esconde o aviso sem recarregar. Ele reaparece somente quando: outra versão entra em
   espera; uma versão nova é ativada sem clique válido desta aba (por outra aba, ou depois de
   vencido o prazo de um clique daqui); a aba é recarregada com versão em espera; ou uma atualização
   pedida nesta aba falha. *(unitário, componente)*
8. Clique em "Atualizar" enquanto o service worker está ativando (pedido de outra aba) recarrega a
   aba uma única vez ao ativar. *(unitário)*
9. Eventos repetidos do mesmo worker não registram listener duplicado nem causam segundo reload.
   *(unitário)*
10. Se o service worker não ativar em 15 s após o clique, o aviso mostra "Não foi possível
    atualizar. Tente de novo." com os dois botões; uma ativação que chegue depois dos 15 s não
    recarrega a aba sem novo clique, qualquer que seja a ordem entre ela e o timer. *(unitário,
    componente)*
10a. Clique em "Atualizar" quando a versão em espera acabou de ser substituída por outra ainda em
    instalação não recarrega a aba na versão antiga: espera a sucessora e a ativa. *(unitário)*
10b. Se uma versão que já estava ativando termina de ativar depois de ter sido substituída como
    versão em espera, a aba só recarrega se houver clique válido nela; depois do reload o aviso da
    versão mais nova aparece. *(unitário)*
10c. Clique em "Atualizar" quando a versão em espera foi descartada sem sucessora não recarrega e
    esconde o aviso. *(unitário)*
11. Uma aba no callback OIDC, enquanto outra aba atualiza, conclui o login sem recarregar.
    *(E2E)*
11a. (PWA-D23) Enquanto o retorno do provedor de identidade é processado e o authorization code é
    trocado, nenhum controle de reload do mecanismo está na tela: nem o aviso, nem "Recarregar a
    página". O mecanismo não navega, não recarrega e não altera a URL nesse intervalo. *(componente:
    `ProtectedRoute` com a sessão em verificação não monta o aviso nem as rotas filhas; E2E: cenário
    "callback OIDC" da seção 6 de `tasks.md`, com a resposta de token retida — nenhum dos dois
    controles visível, URL inalterada e aba não recarregada; a leitura das rotas em `design.md`,
    "Fluxo OIDC", é evidência de apoio, não a verificação)*
12. Na aba com JS antigo sob o service worker novo, a falha de um chunk lazy leva à `ErrorPage`, que
    oferece "Recarregar a página" e diz que o que já foi salvo continua salvo; o clique carrega a
    build nova e a rota abre. *(componente, E2E)*
13. A `ErrorPage` de rota inexistente — por `kind="not-found"` ou por erro 404 de rota — não mostra
    "Recarregar a página". *(componente)*
14. Com o service worker registrado, `registration.update()` é chamado a cada 60 min; sem
    `registration`, nenhum intervalo é criado. *(unitário)*
15. No build de dev (`PROD === false`) nenhum service worker é registrado e o aviso nunca aparece.
    *(inspeção: a guarda `import.meta.env.PROD` de `src/main.tsx` não muda nesta change)*
16. O aviso tem `role="status"`, não rouba o foco e seus dois botões são alcançáveis por teclado.
    *(componente)*
16a. Com um diálogo modal aberto, o aviso não rompe o focus trap do diálogo (o foco não sai dele
    por Tab); fechado o diálogo com o aviso ainda pendente, os dois botões voltam a receber foco.
    *(componente)*
16b. O clique em "Recarregar a página" recarrega uma vez; a tela de erro nunca recarrega sozinha,
    então uma falha que se repita depois do reload volta à mesma tela, sem ciclo. *(componente)*
17. O E2E existente `tests/e2e/pwa/service-worker.spec.ts` e a suíte de auth seguem verdes.

## Métrica de sucesso

Tempo entre o merge de um PR de front em `develop` e o treinador ver a mudança: hoje depende de ele
fechar todas as abas (horas a dias); alvo, no máximo um clique depois da próxima checagem (até
60 min). Verificação: no primeiro deploy de front posterior a esta change, a aba aberta mostra o
aviso sem fechar o app (item 8.1, na seção "Validação pós-deploy" de `tasks.md`).

O sinal é esse smoke manual, uma vez, mais os testes automatizados. Quantos treinadores clicam
"Atualizar" e quantos clicam "Agora não" **não** é medido, e nenhuma métrica de adoção é inferida:
não há telemetria dessa interação e esta change não adiciona instrumentação (PWA-D21).

Contra-métrica: zero reload sem clique na própria aba (critérios 5, 10 e 11).

## Riscos e rollback

Detalhados em `design.md`. Resumo:

- "Atualizar" descarta formulário não salvo **da aba que clicou**. O texto do aviso pede para
  salvar antes e o clique é a confirmação; "Agora não" adia.
- **Risco residual, não eliminado:** uma aba incompatível que caia na tela de erro por falha de
  chunk perde o formulário que estava aberto nela, sem ter clicado em nada. A recuperação devolve o
  app, **não** os dados não salvos. A tela diz que o que foi salvo continua salvo e oferece o
  reload. Persistência de formulários está fora desta change (PWA-D19).
- **Limitação aceita (PWA-D19, ampliada em PWA-D22):** a aba em que a ativação da versão nova
  acontece durante a janela de carregamento e inicialização da aplicação pode ficar sem aviso até o
  próximo deploy ou reload. A janela não tem duração fixa. É risco residual, **não critério de
  aceite**: não tem teste próprio. As garantias que valem nessa aba são as dos critérios gerais e
  são testadas — nenhum reload sem clique, recuperação pela tela de erro, nenhum ciclo de erro e
  reload. Ressalva apontada na revisão de 2026-12-08: a tela de erro cobre a falha de um chunk
  lazy; se nessa janela faltar o próprio bundle principal, o app não monta e a saída é o reload do
  navegador (`design.md`, "Limite conhecido").
- O custo de tempo do segundo build no E2E não foi medido; será medido na execução (task 3.1), sem
  limite fixado de antemão.
- A autenticação de duas abas sob service worker controlando foi medida em sonda (2026-12-08), não
  ainda pelo harness definitivo (task 3.3).
- Se a validação em iPhone (item 8.2) falhar: abrir change de correção. Reverter só se o defeito
  for reload sem clique ou perda de dados; aviso que não aparece no iOS equivale ao comportamento
  de hoje.
- Uma aba que não recarregou fica com JS antigo sob o service worker novo e pode falhar ao abrir um
  chunk lazy. O aviso reaparece nela na hora e a tela de erro tem recuperação por clique. Não é
  aceito como defeito sem saída (PWA-D14): as duas saídas existem e são testadas.
- Safari/iOS e PWA instalado não são exercitados no E2E (só Chromium).
- Rollback: reverter o PR. Sem migração, sem contrato de API, sem estado persistido. A versão
  republicada depois do rollback chega aos clientes pelo mesmo mecanismo (PWA-D25): é descoberta
  como versão nova, anunciada pelo aviso e aplicada por clique. Quem já roda o código desta change
  recebe o aviso; quem ainda roda código anterior recebe a versão revertida no próximo cold start,
  como hoje. O rollback não força reload em ninguém.

## Reclassificação

De **S · Fast** para **M · Full** (PWA-D13). O critério do `config.yaml` que se aplica é "incerteza
de design": dois DoR e uma revisão pré-PR mostraram que o ciclo de vida do service worker entre
abas não era entendido. O alcance também cresceu — máquina de estados própria no lugar do cliente
do plugin, `ErrorPage`, configuração do Playwright, fixtures de auth e um harness de duas builds
(cerca de uma dúzia de arquivos, um repositório).

**Mantida como uma change só.** As três partes (aviso, atualização por aba, recuperação) não são
entregáveis em separado sem reintroduzir um defeito recusado em PWA-D14: o aviso sem a regra por
aba perde dados; a regra por aba sem a recuperação deixa a aba incompatível sem saída. O que foi
separado: melhorias visuais do Snackbar (PWA-D16), registradas em `design.md`.

## Open Questions & Assumptions

**Histórico (preservado):**
- DoR 1 (2026-12-07): NOT READY. A implementação seguiu mesmo assim — bypass registrado no piloto
  R10 e em R10-ENG-017. Não é reclassificado como READY.
- Revisão pré-PR: Codex reprovou spec e diff; reload sem clique entre abas reproduzido.
- DoR 2 (spec `f96bca0f`): NOT READY nos dois revisores; quatro Major do Codex.
- As tasks 1.1–1.6 e os commits `9f2aeb0` e `e158992` do front ficam como estão; as seções 2 a 7 de
  `tasks.md` constroem sobre eles.

**Premissas verificadas** (`design.md`, "Evidências"):
- O callback OIDC cai na raiz (`/?code=…`), rota pública; por isso o aviso mora no `ProtectedRoute`.
- O `sw.js` é servido com `Cache-Control: no-cache` (`docker/nginx.conf.template`); `/assets/` é
  imutável e responde 404 para arquivo inexistente.
- O `sw.js` gerado trata `SKIP_WAITING` e não usa `clientsClaim`.
- A aba sem controller recebe `updatefound`/`statechange`, ativa o worker com `SKIP_WAITING` e
  carrega a build nova após reload (sonda no Chromium).
- A sessão sobrevive a reload (`tests/e2e/auth/login.spec.ts`).
- Com o service worker controlando, em duas abas do mesmo contexto na origem 5176, o `page.route`
  intercepta o `/auth` e o `/token` do IdP e as chamadas de `/api`, e a tela autenticada mostra o
  dado mockado depois do reload; nenhuma resposta de `/api` veio do service worker. O
  `context.route` se comporta igual (sondas no Chromium, 2026-12-08).

**Limite conhecido:** uma aba em que outra aba conclui a ativação da versão nova durante a janela de
carregamento e inicialização da aplicação fica sem aviso até o próximo deploy ou reload (`design.md`,
"Limite conhecido"). A janela não tem duração fixa: vai do início da carga do documento até o app
registrar o service worker. A recuperação pela tela de erro vale para ela. Aceito em PWA-D19 e
ampliado em PWA-D22.

**Premissas não verificadas:**
- Comportamento em Safari/iOS e no PWA instalado — só na validação pós-deploy.
- O custo de tempo do segundo build no E2E — medido na task 3.1.

**Decidido pelo fundador em 2026-12-07 (nada em aberto):**
- **PWA-D17 — APPROVED.** Validação pós-deploy: responsável, o fundador; no primeiro deploy de front
  subsequente, com prazo máximo de 14 dias corridos após o merge. Sem deploy nesse período,
  registrar o impedimento e pedir reavaliação do prazo. Não fazer deploy em produção só para cumprir
  o prazo. A task fica pendente até haver evidência.
- **PWA-D18 — APPROVED_WITH_ADJUSTMENT.** Texto do aviso: título "Nova versão disponível"; mensagem
  "Salve o que estiver fazendo. A atualização recarregará esta página."; ações, nesta ordem,
  "Agora não" e "Atualizar".
- **PWA-D19 — ACCEPTED_WITH_LIMITATIONS.** Aceita a limitação da janela de carga, sob as condições:
  sem reload involuntário; preservar a aba funcionando sempre que possível; recuperação disponível
  em caso de incompatibilidade; sem ciclo de erro e reload. Sem infraestrutura de persistência de
  formulários nesta change.
- **PWA-D20 — APPROVED.** O gerenciamento de foco de um diálogo modal tem precedência sobre o aviso.
  O focus trap não é rompido; o aviso não é alcançável por teclado enquanto o modal está aberto e
  volta a ser acessível quando ele fecha, se ainda estiver pendente.
- **PWA-D21 — ACCEPTED.** Sem telemetria da interação com o aviso e sem instrumentação nesta change.
  A validação é por testes automatizados e smoke manual; nenhuma métrica de adoção é inferida.
- **PWA-D22 — ACCEPTED_WITH_LIMITATIONS.** O aceite de PWA-D19 vale para toda a janela de
  carregamento e inicialização da aplicação, sem duração fixa, e não só para o instante da ativação.
  Condições mantidas: sem reload involuntário, recuperação acessível, sem ciclo de erro e reload,
  risco residual de perda de dados não salvos registrado.
- **PWA-D23 — APPROVED.** Critério explícito para o fluxo OIDC (critério 11a). A propriedade já é
  garantida pela arquitetura existente; a evidência está em `design.md`, "Fluxo OIDC". Nenhum código
  novo para isso.
- **PWA-D24 — APPROVED.** Regra normativa única de reload: intenção local explícita mais condição
  verificável de ativação; sem reload duplicado.
- **PWA-D25 — APPROVED.** Versão republicada após rollback segue o mesmo mecanismo de descoberta,
  aviso e atualização voluntária.
- **PWA-D26 — APPROVED.** A verificação da task 2.1 distingue identidade do service worker,
  identidade declarada pelo bundle e versão efetivamente executada.
- **PWA-D27 — APPROVED.** Checagem periódica de 60 minutos, sem jitter.
- **PWA-D28 — APPROVED.** Reavaliação do Codex sobre `1c8b2c56` cancelada antes de rodar; nova
  avaliação só sobre a baseline consolidada.
- **PWA-D29 — ACCEPTED_WITH_LIMITATIONS (2026-12-08).** `VITE_BUILD_ID` não é preenchido no
  CI/Railway nesta change. Em produção `data-build` vale `local` em toda build e não distingue
  versões: a prova de versão carregada por `data-build` vale só para o E2E. Em ambiente publicado a
  versão é comprovada pelo hash do `index-*.js` carregado pela aba (validação pós-deploy 8.1 e 8.2).
