# Design — add-athlete-invite-whatsapp-link

## D1 — Endpoint separado

`POST /api/v1/atletas/{id}/convite/link` → `200 {"link": "...", "expiresAt": "..."}`. Mesmas anotações de segurança e mesmas recusas do `/convite`. O `invite` atual e o novo método compartilham validação e emissão; só o envio do e-mail difere. O link não vai para log.

## D2 — Canal pelo `sentAt`, sem migration

Convite sem `sentAt` é "por link". No aceite: e-mail diferente do convite é recusado antes do claim; a senha do
corpo é ignorada (o campo passa a ser exigido só no convite por e-mail); a conta nasce sem senha e não verificada;
o gateway ganha o envio das ações `UPDATE_PASSWORD` e `VERIFY_EMAIL`. Falha no envio cai na compensação atual;
falha da própria compensação é resolvida à mão (remover o usuário no Keycloak e liberar o claim), registrada no
log. Convite cujo SMTP falhou também não tem `sentAt`, e seu token não foi entregue.

## D2b — Emissão contra aceite

Emissão (e-mail ou link) recusa com 409 quando o convite aberto foi reivindicado há menos de 5 minutos. A
transação final do aceite relê o convite e aborta, com compensação, se estiver invalidado.

## D3 — Consulta do convite

`GET /api/public/athlete-invites/{token}` ganha `passwordByEmail`. A página usa o campo para travar o e-mail,
esconder a senha e explicar, no sucesso, que o link de criar senha foi enviado. O link devolve `expiresAt`.

## D4 — Front

Item de menu "Convidar pelo WhatsApp" na carteira. As duas confirmações (e-mail e link) avisam que o link anterior deixa de valer. Resposta perdida: mensagem para gerar de novo. Depois, diálogo com o link, "Copiar link" e "Abrir WhatsApp" (`https://wa.me/?text=<mensagem codificada>`, `rel="noopener noreferrer"`). Os botões são cliques próprios, para o navegador não bloquear popup nem área de transferência após a chamada assíncrona.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Link encaminhado a terceiro | E-mail travado e senha só pelo e-mail (D2) |
| Gerar link derruba o convite por e-mail já enviado | Aviso na confirmação |
| Rollback do backend com links abertos faria o código antigo aceitá-los como verificados | No rollback, invalidar antes os convites abertos com `sent_at` nulo |

## Deploy e rollback

Backend antes do front. Rollback: front; invalidar os convites abertos sem `sent_at`; backend; repetir a
invalidação. SQL: `UPDATE tb_athlete_invite SET invalidated_at = now() WHERE sent_at IS NULL AND accepted_at IS
NULL AND invalidated_at IS NULL`. Sem migration.
