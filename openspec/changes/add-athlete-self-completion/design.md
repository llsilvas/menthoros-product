# Design — add-athlete-self-completion

Referências: backend `d041b35`, front `98b594f`.

## D1. Rascunho guarda só o que foi respondido

`GET /api/v1/atletas/{id}/onboarding/current-data` (dono, `TECNICO`, `ADMIN`; `@RequireTenant` e posse) devolve os
valores gravados no atleta. A tela exibe o rascunho sobre esses valores e **envia no rascunho só o que a pessoa
alterou**; o resto vai nulo. A conclusão grava, campo a campo, apenas o que o rascunho tem, e valida o resultado
(cadastro + rascunho). Sai a recusa por `updatedAt`. Depois de concluir, os campos espelhados do rascunho são
anulados, para uma nova conclusão pelo treinador não reaplicar respostas antigas. A lesão mantém a regra atual.

## D2. Concorrência do rascunho

Coluna `version` (`@Version`) no perfil de onboarding; devolvida no `GET` e no `PUT` do rascunho e exigida no
salvamento de um rascunho existente. Divergente: 409 `DRAFT_CHANGED`, e a tela recarrega avisando. Salvamento,
conclusão e `ack` travam a linha do atleta antes de ler o perfil.

## D3. Campos novos

`data_nascimento`, `sexo`, `peso_kg`, `altura_cm`, `dia_preferido_longo`, `coach_divergences jsonb`, anuláveis,
com os limites do `AtletaInputDto`. Passo "Você": nascimento, sexo, peso, altura. "Rotina": dia do treino longo.
Enums trafegam no formato que o cliente já normaliza, com teste de salvar e retomar.

## D4. Nível

Para `ATLETA`, a pergunta e a linha do resumo saem, as respostas não devolvem nível e o enviado é ignorado sem
apagar o do rascunho. O perfil do treinador mostra `maiorTreinoRecenteKm` junto do nível.

## D5. Guarda de rota e conclusão única

`/users/me` devolve `registrationPending` para `ATLETA` bloqueado. Pendente em `/athlete/home`, `/athlete/plan` ou
`/athlete/workout/today` vai para o onboarding; se `/me` falhar, mostra erro com "tentar novamente". Para chamador
`ATLETA`, rascunho e conclusão de perfil `COMPLETO` sem pendência: 409 `ONBOARDING_ALREADY_COMPLETED`. Perfil
`COMPLETO` com pendência pode ser salvo e concluído de novo.

## D6. Divergência

Objetivo e dias do rascunho diferentes de um valor gravado entram em `coach_divergences` (`field`,
`previousValue`, `athleteValue`), só na conclusão pelo atleta. Limpeza por campo no `PUT` e na conclusão pelo
treinador; `POST .../onboarding/divergences/ack` limpa tudo.

## D7. Convite, métrica e exclusão

Carteira, só para pendentes e em lote: `hasAccess`, `inviteSentAt`, `inviteExpiresAt`. Precedência: tem acesso;
sem convite enviado; expirado; aguardando aceite. `registration_completed_at` e `_by` (`ATHLETE`/`COACH`) são
gravados quando o atleta deixa de ser pendente. `deleteAtleta` anula os campos de D3 na mesma transação.

## Deploy e rollback

Backend antes do front, na mesma promoção da change de origem. O front anterior não envia `version`: na janela, o
salvamento de rascunho existente responde 409. Rollback: só o front; o atleta mínimo passa a ser completado pelo
treinador (cadastro e conclusão no lugar dele).
