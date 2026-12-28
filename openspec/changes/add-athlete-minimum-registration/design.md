# Design — add-athlete-minimum-registration

Referências: backend `d041b35`, front `98b594f`.

## D1. Estado em uma direção

`tb_atleta`: `requires_onboarding boolean not null default false` (`createAtleta` grava `true`) e
`registration_completed_at timestamptz` nulo. Pendente = `requires_onboarding` e `registration_completed_at` nulo.

Uma função devolve os faltantes: `objetivo`, `diasDisponiveis`, `dataNascimento`, `sexo`, `pesoKg`, `alturaCm`,
`diaPreferidoLongo` (vazio ou fora dos dias) e `onboarding`. Uma única operação grava
`registration_completed_at` quando o atleta está pendente e ativo, os sete campos estão preenchidos e há perfil
de onboarding `COMPLETO` ou pedido de liberação. É chamada, na transação e com a linha travada, pelo `PUT`, pela
conclusão do onboarding e pela liberação. Nunca volta a nulo, então não há corrida entre edição e geração.

## D2. Liberação

`POST /api/v1/atletas/{id}/release` (`TECNICO`/`ADMIN`, `@RequireTenant`), corpo `temLesao` obrigatório e
`descricaoLesao` obrigatória quando `true`. 204; 422 com os faltantes; 404 para inativo ou de outro tenant.
`true` grava a lesão; `false` não altera um registro com lesão ativa. Atleta não pendente: 204 sem efeito.

## D3. Recusa visível no lote

A geração recusa o pendente com uma exceção própria, subclasse de `DomainRuleViolationException`, antes de
qualquer chamada ao modelo. No `BatchPlanProcessor` ela vira o motivo do atleta ("Cadastro pendente: falta ...")
e não incrementa `falhasConsecutivas`. O endpoint síncrono responde 422 com a mesma mensagem.

## D4. Onboarding

- `POST .../onboarding` e `.../concluir` passam a `ATLETA`. Os `GET` seguem como hoje.
- Sai o botão do perfil do atleta e a rota do treinador.
- Conclusão: para atleta pendente, `temLesao` nulo no rascunho é 422. Objetivo, nível, dias, volume e campos de
  lesão só são gravados quando o rascunho os tem; lesão ativa continua intocada. Dias que excluam o dia longo o
  limpam, como no `PUT`.
- Front: a etapa "Saúde" exige a resposta.

## D5. Contrato

- No `OnCreate`: saem objetivo, nível e dias; entra `@NotBlank` em `email`; `temLesao` permanece.
- `createAtleta` grava `INICIANTE` quando o nível vem nulo.
- Texto em branco em objetivo continua recusado; o front omite o campo vazio.
- `idade` passa a `Integer`. Carteira: `pendingFields` e `registrationBlocked`, sem consulta por atleta.

## D6. Front

- Tipos com campos opcionais; criação e edição omitem vazios (`""`, `[]`, `NaN`).
- Diálogo: criação exige nome e e-mail (e descrição, se marcar lesão); edição exige nome. Nível pré-selecionado em
  "Iniciante" na criação.
- Carteira: "Cadastro pendente" com o que falta, e a ação "Liberar para treino" (diálogo com "Há lesão?") quando
  só falta `onboarding`. Atletas atuais: "Cadastro incompleto", sem ação.
- Telas mostram "—" para vazios.

## D7. Banco, deploy e rollback

Migration com o próximo número livre: `DROP NOT NULL` em `objetivo` e as duas colunas. A entidade perde
`nullable = false` em `objetivo`.

Publicar em produção junto com `add-athlete-self-completion`, backend antes do front. Na janela, o front antigo
recebe 400 ao criar sem e-mail e 403 no onboarding pelo treinador. Rollback: front e depois backend; o backend
anterior ignora as colunas, o bloqueio deixa de existir, atletas mínimos voltam a sair com idade `0`, e o front
anterior exige todos os campos para salvar a edição.
