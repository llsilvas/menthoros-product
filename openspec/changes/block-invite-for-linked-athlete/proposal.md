# Proposal: block-invite-for-linked-athlete

**Tamanho:** S · **Trilha:** Fast (backend + uma mensagem no front; sem schema, sem contrato novo; o 409 já consta no `@ApiResponses` do aceite)
**Iniciativa:** nenhuma — correção de incidente de produção de 2026-12-24, sem INI do g5
**Gaps:** nenhum
**Evidências:** incidente de 2026-12-24 — convite reenviado em 2026-12-20 a atleta que já tinha conta (consulta somente leitura em produção: `tb_atleta.usuario_id` preenchido, convite novo aberto e não aceito)

## Status

- Proposta em 2026-12-24. **`IMPLEMENTATION_AUTHORIZATION = GRANTED`** (fundador, 2026-12-24). Premissas conferidas em `develop`: backend `a58f08a`, front `21a39dc`.

## Problema

`AthleteInviteServiceImpl.invite` (`AthleteInviteServiceImpl.java:~107`) valida tenant, e-mail e
assessoria, mas **não olha `atleta.getUsuario()`**. O treinador (`TECNICO`/`ADMIN`,
`POST /api/v1/atletas/{id}/convite`, `AtletaController.java:159`) consegue reenviar convite a atleta
que já tem conta; o item "Enviar convite" aparece para toda linha do roster
(`CoachAthletesPage.tsx:531`).

Quem recusa é o `aceitar` (`AthleteInviteServiceImpl.java:~189`, "Este atleta já está vinculado a uma
conta"), tarde: o e-mail já saiu e o convite anterior já foi invalidado. A atleta clica no link em vez
de usar o login e fica sem entender o erro. No incidente, a Carla Oliveira recebeu o convite
reenviado em 2026-12-20 mesmo tendo conta desde 2026-09-07.

No front, qualquer status diferente de 422 vira "Não foi possível enviar o convite."
(`CoachAthletesPage.tsx:259-261`), então o treinador não saberia o motivo.

## Escopo

1. **Backend:** `invite()` recusa com `DomainConflictException` (409) quando `atleta.getUsuario() != null`,
   antes de invalidar convite anterior, de gravar convite e de enviar e-mail. Mensagem orientada ao
   treinador: a atleta já tem conta e deve entrar pelo login ou redefinir a senha.
2. **Front:** `confirmarConvite` traduz o 409 numa mensagem que diz o motivo e o caminho.

## Fora de escopo

- Esconder "Enviar convite" para atleta com conta: exige campo novo no DTO do roster (muda contrato da
  API, sobe para Full). Follow-up se o 409 se mostrar insuficiente.
- Invalidar convite aberto no momento em que o atleta ganha vínculo. O `aceitar` já marca o convite
  como aceito; o único convite aberto remanescente nasce de vínculo feito fora do fluxo (SQL), e a
  guarda do `invite()` impede que isso se repita pelo caminho do app.
- Fluxo "esqueci a senha" e troca de senha pelo próprio usuário: change própria
  (`add-self-service-password-reset`).

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `B1` | **Given** atleta com `usuario` vinculado, **When** o treinador envia convite, **Then** 409, nenhum e-mail enviado, nenhum convite gravado e o convite aberto anterior (se houver) continua aberto | teste de service |
| `B2` | **Given** atleta sem `usuario`, **When** o treinador envia convite, **Then** o comportamento atual se mantém (invalida o anterior, grava, envia) | teste de service (existentes seguem verdes) |
| `B3` | **Given** atleta de outro tenant ou inexistente, **Then** segue 404 antes de qualquer checagem de vínculo | teste de service |
| `B4` | **Given** o 409 no roster, **When** o treinador confirma o convite, **Then** vê a mensagem do motivo, não a genérica | teste de componente |

## Métrica de sucesso

Zero convites emitidos para atleta já vinculado (consulta: convites criados após o deploy cujo
`atleta_id` tem `tb_atleta.usuario_id` preenchido = 0). Para o treinador: some o caso em que a atleta
recebe um link inútil e o suporte vira a única saída.

## Open Questions & Assumptions

- Assumido: "vinculado" é `tb_atleta.usuario_id` não nulo, o mesmo critério do `aceitar`. Atleta INATIVO
  com `usuario` também é recusado (é o caso da Carla durante a inativação).
- Em aberto, decisão de produto: reenviar o convite a atleta vinculada que perdeu o acesso não é o
  caminho; a saída é redefinir a senha, coberta por `add-self-service-password-reset`.
