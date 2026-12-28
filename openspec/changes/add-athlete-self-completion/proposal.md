# add-athlete-self-completion

**Tamanho:** M · **Trilha:** Full
**Iniciativa:** nenhuma — pedido do fundador a partir de um caso real de cadastro
**Gaps:** nenhum
**Decisões:** DEC-3, DEC-7, DEC-9, DEC-10, DEC-12, DEC-16 a DEC-18, DEC-20 (2026-12-27)
**Origem:** add-athlete-minimum-registration

**Depende de:** `add-athlete-minimum-registration` (pendência, bloqueio, liberação, onboarding só do atleta,
lesão obrigatória, fim da recusa por `updatedAt`). As duas sobem juntas (DEC-11).

## Why

Atleta com cadastro pendente não recebe treino, mas o onboarding não coleta nascimento, sexo, peso, altura nem
dia do treino longo, e nada leva o atleta até ele.

## What Changes

1. O atleta pendente é levado ao onboarding.
2. O onboarding mostra o que o treinador já preencheu e coleta os campos que faltam.
3. A conclusão do atleta pendente exige o cadastro completo.
4. O que o atleta mudar em relação ao treinador aparece como divergência; o treinador vê o maior treino recente.
5. A carteira mostra o estado do convite junto da pendência.

## Decisões do fundador

- **DEC-3 e DEC-20:** em objetivo e dias vale a resposta do atleta, e o treinador vê o que divergiu.
- **DEC-7:** o aviso de divergência some quando o treinador altera o campo ou confirma que viu.
- **DEC-9:** o maior treino recente é mostrado ao treinador.
- **DEC-10:** o atleta não refaz um onboarding concluído.
- **DEC-12:** completo = objetivo, dias, nascimento, sexo, peso, altura e dia do treino longo, mais o onboarding
  (marca do relógio, "Outro" sem relógio) ou a liberação do treinador.
- **DEC-17:** só o atleta escreve no onboarding.

## Premissas conferidas (backend `d041b35`, front `98b594f`)

- O rascunho é salvo por `POST /api/v1/atletas/{id}/onboarding` e substitui o rascunho inteiro; aceita nulo em
  todos os campos espelhados.
- A conclusão exige só a marca do relógio.
- `AtletaInputDto` limita peso (até 300) e altura (100 a 250); `dataNascimento` é `String` sem limites.
- A exclusão do atleta é lógica, só limpa os textos de lesão do rascunho, e o onboarding não checa `INATIVO`.
- O link para o onboarding do atleta depende de `Usuario.onboardingConcluido`, que é o wizard do treinador.

## Critérios de aceite

- **CA1:** atleta pendente que entra é levado ao onboarding; Hoje, Plano e Treino de hoje redirecionam para lá.
- **CA2:** a tela mostra os valores do cadastro, exceto lesão, que começa em branco; o que o atleta nunca alterou
  não é enviado no rascunho, e o que respondeu antes é preservado ao retomar.
- **CA3:** a conclusão de atleta pendente sem qualquer item da DEC-12 (contando cadastro e rascunho), ou com o
  dia longo fora dos dias, responde 422 listando o que falta, sem gravar; com tudo, grava e a pendência acaba.
- **CA4:** campo que o atleta não respondeu mantém o valor do treinador, inclusive quando alterado durante o
  preenchimento.
- **CA5:** objetivo ou dias informados pelo atleta diferentes do gravado passam a valer e aparecem como
  divergência; o aviso de um campo some quando o treinador altera o campo ou confirma.
- **CA6:** quem tem onboarding concluído e tenta salvar ou concluir recebe 409 `ONBOARDING_ALREADY_COMPLETED`.
- **CA7:** o treinador vê o maior treino recente informado ou "não informado".
- **CA8:** a carteira mostra, para o pendente: aguardando preenchimento, não convidado, convite expirado ou
  aguardando aceite.
- **CA9:** excluir o atleta apaga do rascunho nascimento, sexo, peso, altura e divergências, e depois disso
  salvar ou concluir responde 404.
- **CA10:** peso e altura fora dos limites do cadastro, ou nascimento futuro ou de idade fora de 5 a 100 anos,
  são recusados.
- **CA11:** atleta anterior à regra conclui o onboarding sem ser obrigado a preencher os campos novos.

## Non-goals

- Edição de dados pessoais no perfil do atleta; cobrança automática do pendente; refazer onboarding;
  preenchimento pelo treinador.

## Capabilities

- **Nova:** `athlete-self-completion`.

## Impact

Backend e front; colunas novas em `tb_perfil_onboarding_atleta`.

## Métrica de sucesso

Fração dos atletas novos que concluem o onboarding em até 48 h do primeiro envio do convite; meta inicial de 50%.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Atleta não sabe peso ou altura e trava | O treinador completa no cadastro e libera |
| Atleta não recebe o e-mail do convite | Estado do convite na carteira; reenvio; liberação |
| Resposta do atleta substitui o que o treinador definiu | Divergência visível; o treinador corrige no cadastro |
| Rollback | O front anterior não coleta os campos novos; o treinador completa e libera |
