# Tasks — fix-login-readonly-field-contrast

Repo: `menthoros-infra` (branch `fix/fix-login-readonly-field-contrast`, em worktree, a partir de `main`).
**Implementação não autorizada** (`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`).

Medição (vale para todas as tasks): como define `proposal.md`, Critérios de aceite (texto = cor efetiva do estilo
computado; fundo = pixel do print fora dos glifos); script Playwright descartável, fora do repo; sempre com `prefers-color-scheme` `light` e `dark` (Playwright: `colorScheme`).

## 1. Reprodução

- [ ] 1.1 Preparar o ambiente local, a partir de volume novo:
      (a) `docker compose up -d --wait postgres` (espera o healthcheck) e `docker compose exec postgres createdb -U menthoros keycloak`, porque o
      compose cria só o banco `menthoros` (`docker-compose.yml:17,90`; pular se o banco já existe);
      (b) `docker compose up -d --build keycloak` (porta `KC_PORT`, padrão 8080);
      (c) garantir que `host.docker.internal` resolve no host (`127.0.0.1 host.docker.internal` em `/etc/hosts`);
      (d) `ENV_FILE` local com `KEYCLOAK_URL=http://host.docker.internal:8080`, `KEYCLOAK_ADMIN_USER`,
      `KEYCLOAK_ADMIN_PASSWORD` (iguais aos que o compose usa para criar o admin, `KC_ADMIN_USER` e
      `KC_ADMIN_PASSWORD`, padrão `admin`/`admin123`, `docker-compose.yml:80-81`), `KC_SMTP_USER`, `KC_SMTP_PASSWORD` (valores fictícios bastam, nenhuma task envia
      e-mail) e `SEED_PASSWORD` com 12 caracteres ou mais
      (política do realm);
      (e) `sync-realm.sh` e `seed-organization.sh`; o seed cria o usuário de teste.
      Abrir o login por `/realms/menthoros/account`.
      verify: em `light`, campo somente leitura reproduzido com 1,09:1; valor em `dark` registrado; capturados, nos dois modos, o erro de senha errada
      (linha de base de A4) e o campo desabilitado de perfil, preparado como em 3.2 (linha de base de A5); nada mudou no
      CSS.

## 2. Correção

- [ ] 2.1 `menthoros.css`: `--pf-v5-c-form-control--m-readonly--BackgroundColor` e regra
      `.pf-v5-c-form-control > :disabled`; anotar o contraste no cabeçalho do arquivo.
      verify: rebuild da imagem; A1 ≥ 4,5:1 sobre `#0E1B30` em `light` e `dark`.

## 3. Verificação local

- [ ] 3.1 Em Chromium e WebKit, nos dois modos, medir (A2): usuário, senha, recuperação de senha (link "esqueci a
      senha") e redefinição (ação `UPDATE_PASSWORD` no usuário de teste, sem SMTP), cada um em normal, foco e erro; e
      o somente leitura na tela de senha (este também no Firefox, A1). Autofill simulado nos campos das quatro telas (usuário, senha, recuperação e
      redefinição; fundo claro forçado mais as declarações da regra): testa a paleta, não prova que o seletor casa (isso é 3.4 e V.2).
      verify: tabela tela x estado x modo x contraste anexada aqui, todos ≥ 4,5:1.
- [ ] 3.2 No realm local, criar um atributo de perfil que o usuário vê e só o admin edita, dar valor ao usuário de
      teste e pedir a ação `UPDATE_PROFILE` (A5).
      verify: captura em `light` e `dark`; contraste ≥ 4,5:1; cor do texto do campo desabilitado diferente da do campo
      editável da mesma tela. Sem chegar à tela, a task fica aberta.
- [ ] 3.3 Login com senha errada: mensagem de erro e foco como antes (A4).
      verify: captura antes e depois.
- [ ] 3.4 **Manual, fundador, antes do PR:** autofill com senha salva no login local em Chrome, Safari e Firefox
      (A3, A4); nas telas de recuperação e redefinição de senha, preencher pelo gerenciador (usuário salvo, senha
      sugerida) nos mesmos navegadores (A2), registrando quando o navegador não oferecer; e a tela de 3.2 no Safari nos dois modos (A5). Se falhar, registrar no DevTools a regra e a
      propriedade vencedoras antes de mudar o CSS; mudou o CSS, repetir 3.1 a 3.3 e também a 3.4, nos três navegadores.
      verify: navegador, versão e sistema x resultado anotados aqui.

## Validação pós-deploy

- [ ] V.1 Produção, tema de login. Dono: fundador. Prazo: 2 dias após o merge. Redeploy do serviço Keycloak do
      Railway (manual se o merge não disparar) e registro do deploy e do commit publicado; medir pelo menos 4 horas
      depois do redeploy (cache); CSS servido com o sha256 do arquivo naquele commit, conferido também num navegador
      que já tinha visitado o login; A1 e campos de usuário e senha (normal, foco, erro) em
      modo claro e escuro.
- [ ] V.2 Produção, tema de login. Dono: fundador. Prazo: junto de V.1. Autofill com senha salva em Chrome, Safari e
      Firefox, nos dois modos (A3, A4).
