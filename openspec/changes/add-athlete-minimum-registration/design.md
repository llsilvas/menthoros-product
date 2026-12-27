# Design — add-athlete-minimum-registration

Referências: backend `d041b35`, front `98b594f`.

## D1. Pendência derivada

Uma função devolve os campos que faltam (`objetivo`, `diasDisponiveis`), sem coluna nem flag. Usam-na a carteira
(`CoachAtletaResumoDto.pendingFields`, lista de strings) e `validarEstadoAtleta`, que passa a juntar os faltantes
numa mensagem só. A carteira não pode ganhar uma consulta por atleta para ler os dias.

## D2. Contrato

- No `OnCreate`: saem objetivo, nível e dias; entra `@NotBlank` em `email`; `temLesao` permanece.
- `createAtleta` grava `INICIANTE` quando o nível vem nulo.
- Objetivo ausente é nulo. Texto em branco continua recusado pelo `@Pattern`; o front omite o campo vazio.
- `AtletaOutputDto.idade` passa a `Integer`.
- Swagger atualizado.

## D3. Banco, deploy e rollback

Migration com o próximo número livre: `ALTER TABLE tb_atleta ALTER COLUMN objetivo DROP NOT NULL`; a entidade
perde `nullable = false` em `objetivo`.

Backend antes do front. **Na janela entre os dois**, o front antigo envia `email: ""` quando o campo fica vazio e
passa a receber 400: o treinador precisa informar o e-mail.

Rollback: front e depois backend. A coluna fica relaxada (o backend anterior lê objetivo nulo; a geração já
recusa). Atletas mínimos permanecem: idade volta a sair como `0` e, para editar, o front anterior exige que o
treinador preencha todos os campos.

## D4. Vazios nos consumidores

- Backend: carteira, perfil do treinador, fila de atenção, `GET /atletas`, prompt do plano e carga.
- Front: `Atleta` e `CreateAtleta` com os campos opcionais; o payload de criação **omite** os vazios (hoje
  `toPayload` envia `""` e `NaN`); telas mostram "—" ou "não informado".

## D5. Diálogo

Criação: exige nome e e-mail (e a descrição, se marcar lesão). Edição: exige só o nome (e a descrição com lesão).
Os demais perdem o `*`. Na criação o nível vem pré-selecionado em "Iniciante". O subtítulo diz que o que ficar
vazio pode ser completado depois e que o plano exige objetivo e dias. A carteira mostra a marca com o que falta.

## D6. Onboarding não apaga

`concluirOnboarding` só grava objetivo, nível, dias (lista não vazia) e volume quando o rascunho os tem. Nenhuma
outra mudança no onboarding.
