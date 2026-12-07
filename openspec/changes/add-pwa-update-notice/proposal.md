**Tamanho:** S · **Trilha:** Fast (só front, sem contrato de API nem schema; o risco do PKCE é coberto por reload só com clique)

## Why

O front é um PWA (`vite-plugin-pwa`, `registerType: 'prompt'`, `registerSW({ immediate: true })` em
`src/main.tsx`) sem `onNeedRefresh`. Depois de um deploy, o service worker novo fica **em espera** e
o antigo continua servindo o bundle precacheado; a versão nova só ativa quando todas as abas do app
são fechadas. Reload comum não resolve.

Aconteceu em 2026-11-05: o PR #194 (`coach-editar-treino-aprovado`) estava em `develop` e publicado,
mas o treinador não via o lápis nem o chip "Aprovado" na aba Plano da Caixa de entrada. Foram
necessários diagnóstico no banco e no bundle publicado para concluir que era cache do service
worker. Treinador costuma deixar a aba aberta o dia todo, então toda entrega de front fica
invisível até um cold start que ele não sabe que precisa fazer.

O `prompt` foi escolhido de propósito (`vite.config.ts`): um reload automático no meio do fluxo
PKCE perderia o `state`. Esta change mantém essa garantia: o reload só acontece quando a pessoa
clica.

## What Changes

- Registrar `onNeedRefresh` no `registerSW` e expor o estado "versão nova disponível" para a UI.
- Aviso discreto (Snackbar MUI, sem bloquear a tela): "Nova versão disponível. Atualizar recarrega
  a página." com ação **Atualizar**. O clique chama `updateSW(true)` (skipWaiting).
- **Só a aba que clicou recarrega.** O cliente do `vite-plugin-pwa` recarrega, por padrão, toda aba
  em que o aviso disparou assim que o service worker novo assume o controle — inclusive a que
  clicou "Agora não". O `registerSW` passa a receber `onNeedReload`: a aba que clicou recarrega; as
  outras não recarregam e voltam a mostrar o aviso. Numa aba dessas, "Atualizar" recarrega direto
  (não há mais service worker em espera para ativar).
- O aviso é montado **dentro do `ProtectedRoute`**, depois do gate de sessão: só existe em rota
  autenticada. Não aparece no login (`#/auth/login`), no callback OIDC (que cai na raiz `/?code=…`,
  rota pública), nas páginas públicas, nem enquanto a sessão está sendo verificada. Sem checagem de
  hash.
- "Agora não" fecha o aviso até um novo `onNeedRefresh` (na prática, até o próximo deploy ou
  reload da aba); a versão nova continua ativando no próximo cold start, como hoje.
- Checagem periódica de atualização (`registration.update()` a cada 60 min) para abas que ficam
  abertas o dia todo, já que o navegador só reconsulta o `sw.js` em navegação.
- Vale para treinador e atleta (mesmo app, mesmo service worker).
- **Fora de escopo:** `autoUpdate`; reload forçado; changelog/"o que mudou"; mudar o precache,
  `navigateFallbackDenylist` ou `runtimeCaching`; aviso em dev (o SW só registra em `PROD`).

## Capabilities

### New Capabilities
<!-- Nenhuma spec canônica de PWA; comportamento coberto por testes e pelo E2E de service worker. -->

### Modified Capabilities
<!-- Nenhuma. -->

## Critérios de aceite

- Dado um service worker novo em espera, quando o usuário está numa rota autenticada, então aparece
  o aviso "Nova versão disponível" com o botão "Atualizar".
- Dado o aviso visível, quando o usuário clica em "Atualizar", então `updateSW(true)` é chamado uma
  vez e nenhum outro reload acontece sem clique.
- O texto do aviso diz que atualizar recarrega a página.
- Dadas duas abas autenticadas com o aviso, quando a aba A clica em "Atualizar", então a aba B
  **não recarrega** (um valor digitado num campo de B continua lá) e B mostra o aviso — também
  quando B tinha clicado "Agora não".
- Dada a aba B nesse estado (service worker novo já no controle), quando o usuário clica em
  "Atualizar" em B, então B recarrega e passa a rodar a versão nova.
- Dado um service worker novo em espera, quando o usuário está em rota pública (`#/auth/login`,
  landing) ou a sessão ainda está sendo verificada, então o aviso não aparece; ao entrar numa rota
  autenticada, ele aparece.
- Dado o aviso visível, quando o usuário clica em "Agora não", então o aviso some e não volta na
  mesma aba até um novo `onNeedRefresh`.
- Dado o service worker registrado, quando passam 60 min (fake timers no teste), então
  `registration.update()` é chamado uma vez; se o registro não devolver `registration`, nenhum
  intervalo é criado.
- Dado o clique em "Atualizar", quando a página recarrega, então a sessão é restaurada pelo mesmo
  caminho de um F5 (token em memória, restauração silenciosa) — conferido na validação pós-deploy.
- Dado o build de dev (`import.meta.env.PROD === false`), então nenhum service worker é registrado
  e o aviso nunca aparece.
- O E2E existente `tests/e2e/pwa/service-worker.spec.ts` segue verde (nada de `/api`, `/auth` ou
  `env-config.js` passa pelo SW).

## Métrica de sucesso

Tempo entre o merge de um PR de front em `develop` e o treinador ver a mudança: hoje depende de ele
fechar todas as abas (horas a dias); alvo, no máximo um clique depois da próxima checagem (até
60 min). Verificação: no próximo deploy de front, a aba aberta mostra o aviso sem fechar o app.

## Riscos e rollback

- O reload do "Atualizar" descarta formulário não salvo. Mitigação: só acontece com clique na
  própria aba, o texto do aviso avisa do reload, e "Agora não" adia.
- **Aceito (decisão do fundador, 2026-12-07):** depois que outra aba atualiza, a aba que não
  recarregou segue com o JS antigo sob o service worker novo. O precache antigo é limpo na
  ativação, então um chunk lazy ainda não carregado pode falhar nessa aba até o usuário clicar
  "Atualizar". Mitigação: o aviso reaparece nela na hora. A alternativa (recarregar todas as abas)
  é o defeito que esta correção remove: perde dado não salvo sem clique.
- Rollback: reverter o PR. Sem migração, sem contrato de API.

## Premissas e decisões

- **Corrigido no DoR (2026-12-07):** o callback OIDC **não** passa por `#/auth/` — o `redirect_uri`
  é a raiz (`oidcConfig.ts`), rota pública. Por isso o aviso mora no `ProtectedRoute`, não num teste
  de hash.
- **Decidido:** Snackbar no **topo, centralizado**, nos dois shells. Um componente só; no atleta não
  disputa com a barra inferior nem com o slot `AthleteShellBanner`.
- **Verificado:** o `sw.js` fica na raiz e cai no `location /` do nginx, servido com
  `Cache-Control: no-cache` (`docker/nginx.conf.template`); só `/assets/` é imutável. 60 min de
  intervalo, uma requisição pequena por checagem.
- **Verificado:** a sessão sobrevive a um reload — `tests/e2e/auth/login.spec.ts` já recarrega a
  página autenticada e exige que ela não volte ao login. O reload do "Atualizar" é o mesmo caminho.
- **Verificado:** o `ProtectedRoute` devolve o spinner enquanto `carregando` e redireciona sem
  sessão, antes do `Outlet`; o aviso ao lado do `Outlet` herda os dois gates.
- **Corrigido na revisão pré-PR (2026-12-07):** a premissa "reload só com clique" era falsa entre
  abas — o Codex apontou e a revisão reproduziu (aba B recarregou sem clique e perdeu o valor do
  formulário). Daí o `onNeedReload` e os dois critérios de duas abas.
- **E2E do fluxo de atualização incluído** (antes dado como inviável): a revisão pré-PR mostrou que
  uma atualização real do service worker roda no `preview` do Playwright em menos de dois minutos.
  O E2E cobre o cenário de duas abas e não pode vazar o service worker novo para os outros specs,
  que rodam em paralelo contra o mesmo `preview`. A validação pós-deploy continua necessária:
  nginx e Keycloak reais não estão no E2E.
