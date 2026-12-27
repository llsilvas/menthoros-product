# Design — add-athlete-invite-whatsapp-link

## D1 — Endpoint separado

`POST /api/v1/atletas/{id}/convite/link` → `200 {"link": "...", "expiraEm": "..."}`. Mesmas anotações de segurança e mesmas recusas do `/convite`. O `invite` atual e o novo método compartilham validação e emissão; só o envio do e-mail difere. O link não vai para log.

## D2 — Canal pelo `sentAt`, sem migration

`aceitar`: `emailVerificado = convite.getSentAt() != null && email igual ao do convite`. Convite por link nunca tem `sentAt`. O único outro convite sem `sentAt` é o que falhou no SMTP, cujo token não chegou a ninguém. Se o `save` do `sentAt` falhar após o envio, o resultado é pedir verificação (lado seguro).

## D3 — Consulta do convite

`GET /api/public/athlete-invites/{token}` ganha `verificacaoDeEmailPendente` (`sentAt == null`). A página de aceite usa o campo no texto de ajuda e na tela de sucesso; e-mail trocado continua avisando como hoje.

## D4 — Front

Item de menu "Convidar pelo WhatsApp" na carteira. Confirmação avisa que o link anterior (inclusive o do e-mail) deixa de valer. Depois, diálogo com o link, "Copiar link" e "Abrir WhatsApp" (`https://wa.me/?text=<mensagem codificada>`, `rel="noopener noreferrer"`). Os botões são cliques próprios, para o navegador não bloquear popup nem área de transferência após a chamada assíncrona.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Link encaminhado a terceiro | E-mail nasce não verificado (D2) |
| Gerar link derruba o convite por e-mail já enviado | Aviso na confirmação |
| Rollback do backend com links abertos faria o código antigo aceitá-los como verificados | No rollback, invalidar antes os convites abertos com `sent_at` nulo |

## Deploy e rollback

Backend antes do front (contrato aditivo). Rollback: front primeiro; depois `UPDATE tb_athlete_invite SET invalidated_at = now() WHERE sent_at IS NULL AND accepted_at IS NULL AND invalidated_at IS NULL` e só então o backend. Sem migration.
