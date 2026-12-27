# Tasks — add-athlete-invite-whatsapp-link

Backend antes do front. Gates: backend `./mvnw clean verify`; front `npm run lint && npm run build && npm run test:run`.

## 1. Backend

- [ ] 1.1 `POST /{id}/convite/link` com as mesmas guardas do `/convite`, sem e-mail (CA1, CA2)
  - verify: testes de service e de controller, incluindo tenant alheio e papel ATLETA
- [ ] 1.2 `aceitar` só marca verificado com `sentAt` preenchido; consulta devolve `verificacaoDeEmailPendente` (CA3, CA4)
  - verify: testes de service para convite com e sem `sentAt`

## 2. Frontend

- [ ] 2.1 Ação na carteira: confirmação, diálogo com link, copiar e abrir WhatsApp, erros 409 e 422 (CA6)
  - verify: testes de `CoachAthletesPage`
- [ ] 2.2 Página de aceite avisa a verificação quando o convite veio por link (CA5)
  - verify: teste de `AceiteConviteAtleta`

## Validação pós-deploy

- [ ] V1 (fundador, até 7 dias após o deploy) Gerar link no ambiente de testes, abrir pelo WhatsApp, criar a conta e concluir a verificação de e-mail
- [ ] V2 (fundador, 30 dias) Contar convidados por link que criaram conta em até 48 h
