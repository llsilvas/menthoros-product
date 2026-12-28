# Design — add-athlete-self-completion

Referências: backend `d041b35`, front `98b594f`. Pendência, faltantes, liberação e autoria do onboarding são os da
change de origem.

## D1. Rascunho guarda só o que o atleta respondeu

`GET /api/v1/atletas/{id}/onboarding/current-data` (dono, `TECNICO`, `ADMIN`; `@RequireTenant` e posse) devolve os
valores gravados no atleta. A tela exibe o rascunho sobre esses valores e **envia no `POST` só o que o atleta
alterou**; o resto vai nulo. Como só o atleta escreve e a resposta dele prevalece, não há controle de versão. A
conclusão grava, campo a campo, apenas o que o rascunho tem, e valida o resultado (cadastro + rascunho).

## D2. Campos novos

`data_nascimento`, `sexo`, `peso_kg`, `altura_cm`, `dia_preferido_longo` e `coach_divergences jsonb`, anuláveis.
Passo "Você": nascimento, sexo, peso, altura. "Rotina": dia do treino longo, entre os dias marcados. Peso e altura
com os limites do `AtletaInputDto`; nascimento no passado, idade de 5 a 100 anos. Enums trafegam no formato que o
cliente já normaliza, com teste de salvar e retomar.

## D3. Conclusão

A exigência dos sete campos vale só para atleta pendente. Salvar e concluir travam a linha do atleta, recusam
`INATIVO` com 404 e, com perfil `COMPLETO`, respondem 409 `ONBOARDING_ALREADY_COMPLETED`. Depois de concluir, a
tela mostra o estado concluído.

## D4. Guarda de rota

`/users/me` devolve `registrationPending` para `ATLETA` pendente. Pendente em `/athlete/home`, `/athlete/plan` ou
`/athlete/workout/today` vai para o onboarding; se `/me` falhar, mostra erro com "tentar novamente". Depois de
concluir, o front relê `/me` antes de navegar.

## D5. Divergência

Na conclusão, objetivo e dias respondidos diferentes de um valor gravado entram em `coach_divergences` (`field`,
`previousValue`, `athleteValue`). O `PUT` do atleta que muda o campo limpa o aviso dele;
`POST /api/v1/atletas/{id}/onboarding/divergences/ack` (`TECNICO`, `ADMIN`; `@RequireTenant`) limpa todos. O
perfil do treinador mostra as divergências e `maiorTreinoRecenteKm` junto do nível.

## D6. Convite e exclusão

Carteira, só para pendentes e em lote: `hasAccess` (atleta com usuário vinculado), `inviteSentAt`,
`inviteExpiresAt`. Precedência: tem acesso ("aguardando preenchimento"); sem envio; expirado; aguardando aceite.
`deleteAtleta` anula os campos de D2 na mesma transação.

## Deploy e rollback

Backend antes do front, junto com a change de origem. Rollback: front e depois backend; o front anterior não
coleta os campos novos, a conclusão do pendente responde 422 e o treinador completa no cadastro e libera.
