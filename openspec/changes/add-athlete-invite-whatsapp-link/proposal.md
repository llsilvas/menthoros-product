> **Estacionada** em 2026-12-27 (DEC-19). Retomar só se o e-mail de convite se mostrar um problema no piloto.

# add-athlete-invite-whatsapp-link

**Tamanho:** S · **Trilha:** Full
**Iniciativa:** nenhuma — pedido do fundador em 2026-12-27
**Gaps:** nenhum

Full por tocar os dois repos, mudar contrato de API e mexer na prova de posse do e-mail no aceite.

## Why

O convite do atleta sai só por e-mail. O treinador conversa com o atleta pelo WhatsApp e precisa mandar o link por lá, inclusive quando o e-mail não chega.

## What Changes

- Novo `POST /api/v1/atletas/{id}/convite/link`: emite um convite e devolve o link, sem enviar e-mail.
- Carteira: ação que gera o link, com "Copiar link" e "Abrir WhatsApp".
- No aceite de convite por link o e-mail é o do cadastro, travado, e a senha é criada por um link enviado a ele.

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

- CA1 — Atleta com e-mail e sem conta: o treinador recebe link e validade, nenhum e-mail é enviado e o convite
  aberto anterior é invalidado.
- CA2 — Atleta com conta, sem e-mail ou de outra assessoria: 409 (`ATLETA_JA_VINCULADO`), 422 ou recusa de tenant.
- CA3 — Aceite de convite por link: a página não pede senha nem deixa trocar o e-mail; a conta nasce sem senha,
  com e-mail não verificado, e o Keycloak envia o e-mail de criar senha e verificar.
- CA4 — Aceite de convite por link com outro e-mail no corpo é recusado (422 `INVITE_EMAIL_LOCKED`) sem consumir o
  convite.
- CA5 — Aceite de convite por e-mail segue como hoje.
- CA6 — O diálogo copia ou abre no WhatsApp o mesmo link devolvido pela API.
- CA7 — Com um aceite em andamento, nova emissão responde 409; um aceite cujo convite foi invalidado não vincula a
  conta.

## Métrica de sucesso

Atletas convidados por link que criam a conta em até 48 h, contados pelo fundador no piloto.

## Open Questions & Assumptions

- Decisão do fundador (2026-12-27): versão segura, com e-mail travado e senha pelo e-mail; o WhatsApp substitui só
  o primeiro aviso. Implementada depois do cadastro mínimo.
- Risco aceito: quem receber o link vê nome e e-mail do atleta e pode consumir o convite; não consegue entrar, e o
  atleta conclui pelo próprio e-mail ou por "esqueci a senha".
