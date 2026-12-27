# add-athlete-invite-whatsapp-link

**Tamanho:** S · **Trilha:** Full
**Iniciativa:** nenhuma — pedido do fundador em 2026-12-27
**Gaps:** nenhum

Full por tocar os dois repos, mudar contrato de API e mexer na prova de posse do e-mail no aceite.

## Why

O convite do atleta sai só por e-mail. O treinador conversa com o atleta pelo WhatsApp e precisa mandar o link por lá, inclusive quando o e-mail não chega.

## What Changes

- Novo `POST /api/v1/atletas/{id}/convite/link`: emite um convite e devolve o link, sem enviar e-mail.
- Carteira do treinador: ação que gera o link, com "Copiar link" e "Abrir WhatsApp".
- Aceite de convite emitido por link não marca o e-mail como verificado; a consulta do convite informa isso à página.

## Non-goals

- Telefone no cadastro do atleta e envio para um número específico.
- Envio automático pela API do WhatsApp.
- Convidar atleta sem e-mail (a conta continua sendo criada por e-mail).
- Estado do convite na carteira (pertence a `add-athlete-minimum-registration`).

## Premissas conferidas (backend `d041b35`, front `98b594f`)

- `POST /{id}/convite` exige `TECNICO`/`ADMIN` e `@RequireTenant`, recusa atleta vinculado (409) e sem e-mail (422) — `AtletaController`, `AthleteInviteServiceImpl.invite`.
- Só o SHA-256 do token é persistido (`InviteToken`): um link antigo não pode ser recuperado.
- A emissão invalida o convite aberto anterior; há no máximo um por atleta.
- `sentAt` só é gravado depois que o e-mail é aceito pelo SMTP (`invite`). Convite sem `sentAt` é o emitido e não enviado.
- `aceitar` marca o e-mail como verificado quando ele é igual ao do convite, porque o link só chegava por e-mail.
- O realm tem `verifyEmail: true` (`menthoros-infra/keycloak/menthoros-realm.json`).
- O atleta não tem campo de telefone.

## Critérios de aceite

- CA1 — Given atleta com e-mail e sem conta, when o treinador gera o link, then recebe o link e a validade, nenhum e-mail é enviado e o convite aberto anterior é invalidado.
- CA2 — Given atleta com conta, sem e-mail ou de outra assessoria, when o treinador gera o link, then recebe 409 (`ATLETA_JA_VINCULADO`), 422 ou a recusa de tenant, como no convite por e-mail.
- CA3 — Given convite gerado por link, when o atleta aceita com o e-mail sugerido, then a conta nasce com e-mail não verificado e o e-mail de verificação é enviado.
- CA4 — Given convite enviado por e-mail, when o atleta aceita com o mesmo e-mail, then a conta nasce verificada (comportamento atual).
- CA5 — Given convite gerado por link, when o atleta termina o cadastro, then a página informa que o e-mail de verificação foi enviado.
- CA6 — Given o diálogo do link, when o treinador copia ou abre o WhatsApp, then o texto leva o mesmo link devolvido pela API.

## Métrica de sucesso

Atletas convidados que criam a conta em até 48 h, contados no piloto pelo fundador (hoje sem canal alternativo ao e-mail). Verificada na validação pós-deploy.

## Open Questions & Assumptions

- Decisão do fundador (2026-12-27): conta criada por link copiado exige verificação de e-mail.
- Risco aceito: quem receber o link vê nome e e-mail do atleta e pode iniciar o cadastro; sem acesso à caixa de e-mail, não conclui o primeiro login.
- Premissa: se o Keycloak não conseguir enviar a verificação, o aceite falha e o convite é reaberto (compensação existente).
