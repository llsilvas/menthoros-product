# Proposal: block-invite-for-linked-athlete

**Tamanho:** S · **Trilha:** Fast (backend + uma mensagem no front; sem schema; um `code` novo no corpo do 409 da emissão)
**Iniciativa:** nenhuma — correção de incidente de produção de 2026-12-24, sem INI do g5
**Gaps:** nenhum
**Decisões:** a guarda de vínculo vem antes da checagem de e-mail: atleta vinculado sem e-mail recebe 409, não 422 (fundador delegou ao DoR, 2026-12-24) · o 409 de vínculo carrega `code` `ATLETA_JA_VINCULADO` (padrão `DomainConflictCodeException`, o front decide pelo `code`, nunca pela `message`) · a corrida entre emissão e aceite é risco aceito, sem lock
**Evidências:** incidente de 2026-12-24 — convite reenviado em 2026-12-20 a atleta que já tinha conta (consulta somente leitura em produção: `tb_atleta.usuario_id` preenchido, convite novo aberto e não aceito)

## Status

- Proposta em 2026-12-24. **`IMPLEMENTATION_AUTHORIZATION = GRANTED`** (fundador, 2026-12-24). Premissas conferidas em `develop`: backend `a58f08a`, front `21a39dc`.
- DoR: rodada 1 NOT READY (spec-reviewer 2 Major, Codex 5 Major), rodada 2 NOT READY só no Codex (2 Major, ambos confirmados no código), **rodada 3 READY nos dois** sobre `d99cd137`
  (spec-reviewer e Codex `codex exec`, 2026-12-24). Minor com destino: janela de 7 x 30 dias e qualificação da métrica pelo vínculo lido na emissão -> task V.2;
  fixture de coach autenticado do E2E -> task 2.3.

## Problema

`AthleteInviteServiceImpl.invite` (`AthleteInviteServiceImpl.java:~107`) valida tenant, e-mail e
assessoria, mas **não olha `atleta.getUsuario()`**. O treinador (`TECNICO`/`ADMIN`,
`POST /api/v1/atletas/{id}/convite`, `AtletaController.java:159`) consegue reenviar convite a atleta
que já tem conta; o item "Enviar convite" aparece para toda linha do roster
(`CoachAthletesPage.tsx:531`). `invite()` tem um único chamador (`AtletaServiceImpl.gerarConvite`, `:325`).

Quem recusa é o `aceitar` (`AthleteInviteServiceImpl.java:~189`, "Este atleta já está vinculado a uma
conta"), tarde: o e-mail já saiu e o convite anterior já foi invalidado. A atleta clica no link em vez
de usar o login e fica sem entender o erro. No incidente, a Carla Oliveira recebeu o convite
reenviado em 2026-12-20 mesmo tendo conta desde 2026-09-07.

No front, qualquer status diferente de 422 vira "Não foi possível enviar o convite."
(`CoachAthletesPage.tsx:259-261`). E o 409 já existe em `invite()` para outro caso, a corrida de duas
emissões (`AthleteInviteServiceImpl.java:143`, sem `code`), então o front não pode tratar todo 409 como "já tem conta".

## Escopo

1. **Backend:** `invite()` lança `DomainConflictCodeException("ATLETA_JA_VINCULADO", MENSAGEM)` quando
   `atleta.getUsuario() != null`. A guarda fica logo depois de carregar o atleta no tenant (o 404 de outro tenant
   vem antes) e **antes** da checagem de e-mail, da busca da assessoria, da invalidação do convite anterior, da
   gravação e do envio. Registra `log.warn` com `atletaId` e `tenantId`, sem e-mail.
   `MENSAGEM` = `Este atleta já tem conta de acesso; ele deve entrar pelo login, não por um novo convite`.
2. **Front:** `confirmarConvite` decide pelo `code` do corpo do erro. Com `ATLETA_JA_VINCULADO`, mostra
   `<nome> já tem conta de acesso. Peça para entrar pelo login; um novo convite não é necessário.` Os outros erros
   (inclusive o 409 de corrida, sem `code`) seguem como hoje.

## Fora de escopo

- Esconder "Enviar convite" para atleta com conta: exige campo novo no DTO do roster (muda contrato da
  API, sobe para Full). Follow-up se o 409 se mostrar insuficiente.
- Serializar emissão e aceite por atleta (lock). A classe é deliberadamente sem `@Transactional` por causa do e-mail
  fora de transação. Ver Open Questions.
- Recuperar acesso de atleta vinculada: `verify-forgot-password-flow` e `add-self-service-password-reset`. A mensagem
  desta change não depende delas.

## Critérios de aceite

| # | Critério | Verificação |
|---|---|---|
| `B1` | **Given** atleta com `usuario` vinculado, **When** o treinador envia convite, **Then** 409 com `code` `ATLETA_JA_VINCULADO`, nenhum e-mail enviado, nenhum convite gravado e o convite aberto anterior (se houver) continua aberto | teste de service + teste HTTP do controller (status e corpo) |
| `B1b` | **Given** atleta vinculado e sem e-mail, **When** o treinador envia convite, **Then** 409 (não 422) | teste de service |
| `B2` | **Given** atleta sem `usuario`, **When** o treinador envia convite, **Then** o comportamento atual se mantém (invalida o anterior, grava, envia) | testes existentes de `AthleteInviteServiceImplInviteTest` seguem verdes |
| `B3` | **Given** atleta de outro tenant ou inexistente, **Then** 404, antes da checagem de vínculo | teste de service + teste HTTP |
| `B4` | **Given** erro 409 com `code` `ATLETA_JA_VINCULADO`, **When** o treinador confirma o convite no roster, **Then** vê exatamente `<nome> já tem conta de acesso. Peça para entrar pelo login; um novo convite não é necessário.` | teste de componente com `ApiError` real + E2E |
| `B5` | **Given** erro 409 sem `code` (corrida de emissão), **Then** o roster mostra a mensagem genérica de hoje, não a de conta | teste de componente |

## Métrica de sucesso

Nenhum atleta já vinculado recebe e-mail de convite. Não existe timestamp do vínculo para provar isso por SQL: o
vínculo nasce no `aceitar` e também no primeiro acesso (`UsuarioSyncServiceImpl.vincularAtletaSeNecessario`, por e-mail), e
o `Usuario.created_at` não marca nenhum dos dois. A evidência é, portanto, a recusa observável: o `log.warn` da guarda
(contagem de recusas, informativa, sem meta) e a ausência de queixa de link inútil em 30 dias.

## Open Questions & Assumptions

- **Corrida emissão x aceite, risco aceito:** a guarda é leitura sem lock. Se um `aceitar` terminar entre a leitura e
  o e-mail, sai um link que o `aceitar` recusa depois com "já vinculado". O sintoma é o do incidente, numa janela de
  milissegundos.
- **Corrida já existente em `aceitar`, fora desta change:** `aceitar` relê o atleta com lock mas faz
  `setUsuario(usuario)` sem revalidar `getUsuario() == null` (`AthleteInviteServiceImpl.java:~245`). Dois tokens do
  mesmo atleta aceitos em paralelo (reemissão no meio de um aceite) podem criar dois usuários no Keycloak e o segundo
  sobrescrever o vínculo. Esta change não a cria nem a corrige; a guarda só tira a reemissão para atleta já vinculado.
  Tratamento: change própria (revalidar sob lock e compensar o usuário do Keycloak), a abrir pelo fundador.
- Corrigido em relação ao rascunho: convite aberto remanescente depois de vínculo não nasce só de SQL; o primeiro
  acesso (`UsuarioSyncServiceImpl`) e a corrida acima também o produzem. O `aceitar` recusa o vínculo duplicado, então o
  convite aberto é inofensivo e expira.
- Assumido: "vinculado" é `tb_atleta.usuario_id` não nulo, o mesmo critério do `aceitar`. Atleta INATIVO com
  `usuario` também é recusado (é o caso da Carla durante a inativação).
