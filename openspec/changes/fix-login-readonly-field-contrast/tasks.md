# Tasks — fix-login-readonly-field-contrast

Repo: `menthoros-infra` (branch `fix/fix-login-readonly-field-contrast`, em worktree, a partir de `main`).
**Implementação não autorizada** (`IMPLEMENTATION_AUTHORIZATION = NOT_GRANTED`).

## 1. Reprodução

- [ ] 1.1 Subir o Keycloak local com a imagem do `docker/Dockerfile.keycloak`, sincronizar o realm e rodar
      `keycloak/seed-organization.sh` para obter o login em dois passos.
      verify: campo somente leitura reproduzido com 1,09:1 antes de qualquer mudança no CSS.

## 2. Correção

- [ ] 2.1 `menthoros.css`: remapear `--pf-v5-global--disabled-color--100/200/300` para a paleta escura e anotar o
      contraste no cabeçalho do arquivo.
      verify: rebuild da imagem; A1 ≥ 4,5:1 por estilo computado e pixel; botão de envio durante o submit legível.

## 3. Verificação local

- [ ] 3.1 Medir usuário, senha, recuperação e redefinição de senha em normal, foco, erro, autofill (simulado) e
      somente leitura (A2), em Chromium e WebKit.
      verify: tabela estado x contraste anexada aqui, todos ≥ 4,5:1.
- [ ] 3.2 Percorrer as demais telas alcançáveis (atualização de senha e de perfil, seletor de idioma) e medir campos
      somente leitura e desabilitados (A5).
      verify: tela x contraste anexado aqui; tela não alcançada fica registrada com o motivo.
- [ ] 3.3 Login com senha errada: mensagem de erro e foco como antes (A4).
      verify: captura antes e depois.

## Validação pós-deploy

- [ ] V.1 Produção, tema de login: CSS servido com o sha256 do `main`; A1 medido no passo 2.
- [ ] V.2 Produção, tema de login: autofill real com senha salva em Chromium, WebKit/Safari e Firefox (A2, A3, A4).
      Se falhar, a change reabre: separar a regra `:autofill` da `:-webkit-autofill` e repetir.
