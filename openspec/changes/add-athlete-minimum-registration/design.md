# Design — add-athlete-minimum-registration

Referências: backend `d041b35`, front `98b594f`.

## D1. Pendência derivada

Uma função devolve os itens faltantes, na ordem: `objetivo`, `diasDisponiveis`, `dataNascimento`, `sexo`,
`pesoKg`, `alturaCm`, `diaPreferidoLongo`, `onboarding` (sem perfil `COMPLETO`). Usam-na a carteira
(`CoachAtletaResumoDto.pendingFields` e `registrationBlocked`) e a geração. A carteira não ganha consulta por
atleta para isso.

## D2. Quem é bloqueado

`tb_atleta.requires_onboarding boolean not null default false`; `createAtleta` grava `true`. A geração recusa só
quando `requires_onboarding` e há item faltante. Para os demais, `validarEstadoAtleta` segue como hoje.

## D3. Recusa visível no lote

A recusa é uma exceção própria, subclasse de `DomainRuleViolationException`, com os itens. No
`BatchPlanProcessor` ela vira o motivo do atleta ("Cadastro pendente: falta ...") e **não** incrementa
`falhasConsecutivas`. O endpoint síncrono responde 422 com a mesma mensagem. A verificação vem antes de qualquer
chamada ao modelo.

## D4. Contrato

- No `OnCreate`: saem objetivo, nível e dias; entra `@NotBlank` em `email`; `temLesao` permanece.
- `createAtleta` grava `INICIANTE` quando o nível vem nulo.
- Texto em branco em objetivo continua recusado; o front omite o campo vazio.
- `idade` passa a `Integer`. Swagger atualizado.

## D5. Banco, deploy e rollback

Migration com o próximo número livre: `DROP NOT NULL` em `objetivo` e a coluna de D2. A entidade perde
`nullable = false` em `objetivo`.

Publicar em produção junto com `add-athlete-self-completion`, backend antes do front. Na janela, o front antigo
envia `email: ""` e recebe 400 se o campo ficar vazio. Rollback: front e depois backend; o backend anterior ignora
`requires_onboarding`, então o bloqueio deixa de existir; atletas mínimos voltam a sair com idade `0`, e o front
anterior exige todos os campos para salvar a edição.

## D6. Vazios e front

- Backend: carteira, perfil, fila de atenção, `GET /atletas`, prompt (sem "null anos") e carga.
- Tipos com campos opcionais; criação e edição omitem vazios (`""`, `[]`, `NaN`).
- Diálogo: criação exige nome e e-mail (e descrição, se marcar lesão); edição exige nome. Nível pré-selecionado em
  "Iniciante" na criação. Subtítulo diz que o treino exige o cadastro completo.
- Carteira: "Cadastro pendente" com o que falta quando bloqueado; aviso neutro "Cadastro incompleto" para os
  atuais.

## D7. Onboarding não apaga

`concluirOnboarding` só grava objetivo, nível, dias (lista não vazia) e volume quando o rascunho os tem.
