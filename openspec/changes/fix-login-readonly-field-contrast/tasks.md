# Tasks — fix-login-readonly-field-contrast

Repo: `menthoros-infra` (branch `fix/fix-login-readonly-field-contrast`, em worktree, a partir de `main`).
**Implementação autorizada pelo fundador em 2026-12-28** ("autorizo a implementação, rode o run"). Substitui o
`NOT_GRANTED` do `proposal.md`, que não é editado para não invalidar o DoR. Deploy não está incluído.

Medição (vale para todas as tasks): como define `proposal.md`, Critérios de aceite (texto = cor efetiva do estilo
computado; fundo = pixel do print fora dos glifos); script Playwright descartável, fora do repo; sempre com `prefers-color-scheme` `light` e `dark` (Playwright: `colorScheme`).

Ordem: 1.1 → 2.1 → 3.1 a 3.3 → 3.4 → 3.5 → PR. A 3.2 prepara o atributo que a 1.1 já usa na linha de base.

## 1. Reprodução

- [x] 1.1 Preparar o ambiente local, a partir de volume novo:
      (a) **Cuidado:** o compose fixa `container_name`, e a máquina já tem contêineres `menthoros-*` de outro projeto
      (`menthoros-db` em uso). **Nunca `down -v` nem apagar volume para destravar.** Subir com um override local, não
      commitado, que troca nomes, portas, rede e volume.
      `docker compose up -d --wait postgres` (espera o healthcheck) e `docker compose exec postgres createdb -U menthoros keycloak`, porque o
      compose cria só o banco `menthoros` (`docker-compose.yml:17,90`; pular se o banco já existe);
      (b) `docker compose up -d --build keycloak` (porta `KC_PORT`, padrão 8080);
      (c) garantir que `host.docker.internal` resolve no host (`127.0.0.1 host.docker.internal` em `/etc/hosts`);
      (d) `ENV_FILE` local com `KEYCLOAK_URL=http://host.docker.internal:8080`, `KEYCLOAK_ADMIN_USER`,
      `KEYCLOAK_ADMIN_PASSWORD` (iguais aos que o compose usa para criar o admin, `KC_ADMIN_USER` e
      `KC_ADMIN_PASSWORD`, padrão `admin`/`admin123`, `docker-compose.yml:80-81`), `KC_SMTP_USER`, `KC_SMTP_PASSWORD` (valores fictícios bastam, nenhuma task envia
      e-mail) e `SEED_PASSWORD` com 12 caracteres ou mais
      (política do realm);
      (e) `sync-realm.sh` e `seed-organization.sh`; o seed cria o usuário de teste.
      Abrir o login por `http://localhost:<KC_PORT>/realms/menthoros/account` (PKCE exige contexto seguro).
      verify: em `light`, campo somente leitura reproduzido com 1,09:1; valor em `dark` registrado; capturados, nos dois modos, o erro de senha errada
      (linha de base de A4) e o campo desabilitado de perfil, preparado como em 3.2 (linha de base de A5); nada mudou no
      CSS.
      **Feito 12-28:** ambiente isolado por compose próprio (projeto `kc-login-test`, porta 18080, `POSTGRES_DB=keycloak`),
      sem tocar nos contêineres existentes; IP da rede local no lugar de `host.docker.internal` (sem sudo). Somente
      leitura: 1,09:1 em `light`, 9,16:1 em `dark`. Desabilitado igual ao editável.

## 2. Correção

- [x] 2.1 `menthoros.css`: `--pf-v5-c-form-control--m-readonly--BackgroundColor` e regra
      `.pf-v5-c-form-control > :disabled`; anotar o contraste no cabeçalho do arquivo.
      verify: rebuild da imagem; A1 ≥ 4,5:1 sobre `#0E1B30` em `light` e `dark`.
      **Feito 12-28** (`409cb69`): 16,48:1 nos dois modos, Chromium e WebKit.
      **QA 12-28** (`33d481f`): `opacity: 1` no desabilitado; o navegador aplicava transparência (`input` no iOS,
      `select` no Chromium). 3.1 a 3.3 repetidas em Chromium e WebKit, 88 medições, 0 abaixo de 4,5:1; iOS não testado
      em aparelho. A 3.4 precisa ser refeita sobre este commit.

## 3. Verificação local

- [x] 3.1 Em Chromium e WebKit, nos dois modos, medir (A2): usuário, senha, recuperação de senha (link "esqueci a
      senha") e redefinição (ação `UPDATE_PASSWORD` no usuário de teste, sem SMTP), cada um em normal, foco e erro; e
      o somente leitura na tela de senha (este também no Firefox, A1). Autofill simulado nos campos das quatro telas (usuário, senha, recuperação e
      redefinição; fundo claro forçado mais as declarações da regra): testa a paleta, não prova que o seletor casa (isso é 3.4 e V.2).
      verify: tabela tela x estado x modo x contraste anexada aqui, todos ≥ 4,5:1.
      **Parcial 12-28:** Chromium e WebKit, `light` e `dark`, 88 medições, 0 abaixo de 4,5:1. **Falta o Firefox** (somente
      leitura), que não abre no ambiente do agente; fazer junto da 3.4.
      **Fechado 12-28** (`33d481f`): Firefox headless do Playwright 1.60.0 no homelab (Linux), `light` e `dark`,
      44 medições, 0 abaixo de 4,5:1; somente leitura 16,48:1, desabilitado 6,72:1. Autofill real segue na 3.4.

      | Estado (usuário, senha, recuperação, redefinição) | Texto / fundo | Contraste |
      |---|---|---|
      | normal, foco, erro, autofill simulado | `#f8fafc` / `#0e1b30` | 16,48 |
      | somente leitura (senha), depois | `#f8fafc` / `#0e1b30` | 16,48 |
      | desabilitado (perfil), depois | `#94a3b8` / `#0e1b30` | 6,72 |
- [x] 3.2 No realm local, criar um atributo de perfil que o usuário vê e só o admin edita, dar valor ao usuário de
      teste e pedir a ação `UPDATE_PROFILE` (A5). Atributo de texto: a regra não alcança
      radio nem checkbox; conferir e registrar que o realm não declara atributo desses tipos.
      verify: captura em `light` e `dark`; contraste ≥ 4,5:1; cor do texto do campo desabilitado diferente da do campo
      editável da mesma tela. Sem chegar à tela, a task fica aberta.
      **Feito 12-28:** 6,72:1 contra 16,48:1 do editável; nenhum atributo de perfil usa radio ou checkbox.
- [x] 3.3 Login com senha errada: mensagem de erro e foco como antes (A4).
      verify: captura antes e depois.
      **Feito 12-28:** foco em `#password` e mensagem de erro (`#fca5a5`) iguais antes e depois.
- [x] 3.4 **Manual, fundador, antes do PR:** autofill com senha salva no login local em Chrome, Safari e Firefox
      (A3, A4); nas telas de recuperação e redefinição de senha, preencher pelo gerenciador (usuário salvo, senha
      sugerida) nos mesmos navegadores (A2), registrando quando o navegador não oferecer; e a tela de 3.2 no Safari nos dois modos (A5). Se falhar, registrar no DevTools a regra e a
      propriedade vencedoras antes de mudar o CSS; mudou o CSS, repetir 3.1 a 3.3 e também a 3.4, nos três navegadores.
      verify: navegador, versão e sistema x resultado anotados aqui; A3 aprovado com ≥ 4,5:1 medido no print. Combinação que
      o navegador não oferecer fica registrada como A2 pendente e vai citada no PR.
      **12-28, relato do fundador:** "aparentemente tudo certo". Sem navegadores, telas nem contraste informados.
      **12-28, confirmação do fundador:** "Testei, tudo ok" para os quatro itens (autofill em Chrome, Safari e Firefox,
      recuperação/redefinição e `Matricula` no Safari). Versões e sistema não informados; contraste de A3 não medido em print.
- [x] 3.5 No ambiente local, ensaiar a saída rápida do `README.md` (remover `loginTheme` e sincronizar o realm).
      verify: anotado aqui se o tema padrão volta ou não; o realm versionado não muda no commit.
      **Feito 12-28:** remover a linha **não** volta ao tema padrão (o realm segue `menthoros`); `"loginTheme": ""` volta.
      A instrução do `README.md` do `menthoros-infra` está errada; corrigir fora desta change.

## Validação pós-deploy
**Estado:** VALIDATION_PENDING
Engenharia concluída: mergeado em `main` do `menthoros-infra` (`616698b`, merge direto, sem PR).
Deploy observado em 2026-12-29 04:29: `auth.menthoros.com` (produção) e `auth-develop.menthoros.com` servem o
`menthoros.css` com sha256 `b5de1d37d9153aa60f7031866b0281c9d7fd01d87e50110e793de3c3e6e5b458`, igual ao de `main`.
Contraste em produção ainda não medido.

- [ ] V.1 Produção, tema de login. Dono: fundador. Prazo: 2 dias após o merge. Redeploy do serviço Keycloak do
      Railway (manual se o merge não disparar) e registro do deploy e do commit publicado; medir pelo menos 4 horas
      depois do redeploy (cache); CSS servido com o sha256 do arquivo naquele commit, conferido também num navegador
      que já tinha visitado o login; A1 e campos de usuário e senha (normal, foco, erro) em
      modo claro e escuro.
      verify: commit publicado, sha256 servido e contrastes anotados aqui.
- [ ] V.2 Produção, tema de login. Dono: fundador. Prazo: junto de V.1. Autofill com senha salva em Chrome, Safari e
      Firefox, nos dois modos (A3, A4).
      verify: navegador x resultado anotados aqui, e se o campo de senha branco relatado foi reproduzido.
