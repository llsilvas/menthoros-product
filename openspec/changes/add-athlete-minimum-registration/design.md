# Design — add-athlete-minimum-registration

Referências: backend `d041b35`, front `98b594f`.

## D1. Estado em uma direção

`tb_atleta`: `requires_onboarding boolean not null` e `registration_completed_at timestamptz` nulo. A migration
cria a primeira com `default false` (atletas atuais) e em seguida muda o default para `true`, de modo que um
insert que não informe a coluna, como o do backend anterior num rollback, também nasce pendente. `createAtleta`
grava `true`. Pendente = `requires_onboarding` e `registration_completed_at` nulo.

Uma função devolve os faltantes: `objetivo`, `diasDisponiveis`, `dataNascimento`, `sexo`, `pesoKg`, `alturaCm`,
`diaPreferidoLongo` (vazio ou fora dos dias) e `onboarding`. `onboarding` só conta para quem está pendente.
`pendingFields` por situação: pendente, os oito itens que faltarem; atleta anterior à regra, só os sete campos;
quem tem `registration_completed_at`, lista vazia. `registrationBlocked` é verdadeiro só para pendente. Uma única operação grava
`registration_completed_at` quando o atleta está pendente e ativo, os sete campos estão preenchidos e há perfil
de onboarding `COMPLETO` ou chamada de liberação pelo treinador. É chamada, na transação e com a linha travada, pelo `PUT`, pela
conclusão do onboarding e pela liberação. Nunca volta a nulo, então não há corrida entre edição e geração.

## D2. Liberação

`POST /api/v1/atletas/{id}/release` (`TECNICO`/`ADMIN`, `@RequireTenant`), corpo `temLesao` obrigatório e
`descricaoLesao` obrigatória quando `true`. 204; 422 com os faltantes; Atleta pendente com campo faltando recebe 422 sem gravar nada, nem a lesão. A liberação não cria `InjuryEvent`
e não se confunde com o pedido de liberação de lesão. 403 para atleta de outro tenant (`@RequireTenant`) e 404 para inativo.
`descricaoLesao` tem no máximo 1000 caracteres; o 422 usa o corpo de erro padrão, com os faltantes na mensagem.
Com lesão já ativa, `true` substitui a descrição e encerra o pedido de liberação pendente, como o reporte de lesão
(`InjuryClearanceServiceImpl.java:77-81`).
`true` **sempre** grava a lesão, com a linha travada, mesmo que o atleta já não esteja pendente; `false` nunca
altera um registro com lesão ativa. Em atleta não pendente, a operação não exige os sete campos: `true` grava a lesão e `false` responde
204 sem efeito. A operação limpa os
mesmos caches de atleta que o registro de lesão (`InjuryClearanceServiceImpl`).

## D3. Recusa visível no lote

A geração recusa o pendente com uma exceção própria, subclasse de `DomainRuleViolationException`, antes de
qualquer chamada ao modelo e **antes** de `validarEstadoAtleta`, para o pendente sem dias receber o motivo
completo. No `BatchPlanProcessor` ela vira o motivo do atleta ("Cadastro pendente: falta ...")
e não incrementa `falhasConsecutivas`. O endpoint síncrono responde 422 com a mesma mensagem.

## D4. Onboarding

- `POST .../onboarding` e `.../concluir` passam a `ATLETA`, sempre com a checagem de posse, inclusive para quem
  também tem papel de treinador. Os `GET` seguem como hoje.
- **Nível (DEC-8):** a conclusão não grava o nível do rascunho; a linha de base usa o do atleta. Saem a pergunta
  "há quanto tempo você corre" e a linha do resumo.
- **Quem prevalece (DEC-20):** a resposta do atleta. Sai a recusa da conclusão por edição posterior ao rascunho
  (`updatedAt`, `OnboardingServiceImpl.java:296-303`). O que o atleta não respondeu não é gravado, então o valor
  do treinador permanece; depois da conclusão, a edição do treinador vale como qualquer outra.
- Front: a etapa "Saúde" exige a resposta.

**Rascunhos do treinador (DEC-21).** A migration apaga, em `tb_perfil_onboarding_atleta`, as linhas com
`status='RASCUNHO'` e `preenchido_por_coach=true`; o cadastro do atleta não muda. Sem isso, um rascunho antigo do
treinador sobrescreveria o cadastro na conclusão, agora que não há recusa por `updatedAt`. Antes de apagar,
conferir as referências à tabela; o rollback não os restaura.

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
anterior ignora as colunas e o bloqueio deixa de existir enquanto ele estiver no ar, mas os atletas criados nesse
período nascem pendentes pelo default (D1) e voltam a ser bloqueados quando a versão nova retornar; atletas mínimos voltam a sair com idade `0`, e o front
anterior exige todos os campos para salvar a edição.
