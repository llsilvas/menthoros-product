> **Desatualizado:** precisa ser refeito conforme DEC-16 a DEC-18 de `add-athlete-minimum-registration` (pendência em
> uma direção, sem rascunho compartilhado, lesão obrigatória). Não implementar.

# add-athlete-self-completion

**Tamanho:** L · **Trilha:** Full
**Iniciativa:** nenhuma — pedido do fundador a partir de um caso real de cadastro
**Gaps:** nenhum
**Decisões:** DEC-3, DEC-4, DEC-7, DEC-9 a DEC-15 (2026-12-27)
**Origem:** add-athlete-minimum-registration

**Depende de:** `add-athlete-minimum-registration` (pendência, bloqueio, contrato). Produção na mesma promoção.

## Why

Atleta com cadastro pendente não recebe treino, mas o onboarding não coleta nascimento, sexo, peso, altura nem
dia do treino longo, e nada leva o atleta até ele.

## What Changes

1. O atleta pendente é levado ao onboarding.
2. O onboarding mostra o que o treinador já preencheu e coleta os campos que faltam.
3. A conclusão exige o cadastro completo.
4. O atleta não vê o nível; o treinador vê o maior treino recente como apoio.
5. O que o atleta mudar em relação ao treinador aparece como divergência.
6. A carteira mostra o estado do convite junto da pendência.

## Decisões do fundador

- **DEC-3:** em objetivo e dias vale o do atleta, e o treinador vê o que divergiu.
- **DEC-4 e DEC-12:** concluir exige objetivo, dias, relógio, nascimento, sexo, peso, altura e dia do treino longo.
- **DEC-7:** o aviso de divergência some quando o treinador altera o campo ou confirma que viu.
- **DEC-9:** o maior treino recente é mostrado ao treinador.
- **DEC-10:** o atleta não refaz um onboarding concluído.
- **DEC-13:** o treinador pode concluir no lugar do atleta. **DEC-15:** sem relógio, "Outro".

## Premissas conferidas (backend `d041b35`, front `98b594f`)

- Rotas do onboarding: `/athlete/onboarding` e `/coach/athletes/:atletaId/onboarding`, mesma página (`App.tsx`).
- `salvarRascunho` substitui o rascunho inteiro, para treinador e atleta, sem controle de versão.
- O rascunho aceita nulo em todos os campos espelhados.
- A conclusão exige só a marca do relógio e usa `updatedAt` para recusar (409).
- A exclusão do atleta é lógica e só limpa os textos de lesão do rascunho.
- O link para o onboarding do atleta depende de `Usuario.onboardingConcluido`, que é o wizard do treinador.

## Critérios de aceite

- **CA1:** atleta pendente que entra é levado ao onboarding; Hoje, Plano e Treino de hoje redirecionam para lá.
- **CA2:** a tela mostra os valores do cadastro, e o que ninguém tocou não é enviado no rascunho.
- **CA3:** a conclusão sem qualquer item da DEC-12 (contando cadastro e rascunho) responde 422 listando o que
  falta, sem gravar; com tudo, grava e o atleta deixa de ser pendente.
- **CA4:** campo que o treinador alterou durante o preenchimento e o atleta não tocou mantém o valor do
  treinador.
- **CA5:** objetivo ou dias informados pelo atleta diferentes do gravado passam a valer e aparecem como
  divergência; o aviso de um campo some quando o treinador o altera, pelo cadastro ou pelo onboarding, ou
  confirma.
- **CA6:** duas pessoas salvando o mesmo rascunho: a segunda recebe 409 `DRAFT_CHANGED` e nada é perdido.
- **CA7:** atleta com onboarding concluído e sem pendência que tenta salvar ou concluir recebe 409
  `ONBOARDING_ALREADY_COMPLETED`.
- **CA8:** o atleta não vê nem altera o nível; o treinador vê o maior treino recente ou "não informado".
- **CA9:** a carteira mostra, para o pendente: aguardando preenchimento, não convidado, convite expirado ou
  aguardando aceite.
- **CA10:** excluir o atleta apaga do rascunho nascimento, sexo, peso, altura e divergências.
- **CA11:** peso, altura e nascimento fora dos limites do cadastro são recusados no rascunho.

## Non-goals

- Edição de dados pessoais no perfil do atleta; cobrança automática do pendente; refazer onboarding.

## Capabilities

- **Nova:** `athlete-self-completion`.

## Impact

Backend e front; colunas novas em `tb_perfil_onboarding_atleta` e `registration_completed_at`,
`registration_completed_by` em `tb_atleta`.

## Métrica de sucesso

Fração dos atletas novos que concluem pelo próprio punho em até 48 h do envio do convite.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Atleta não sabe peso ou altura e trava | O treinador completa e conclui por ele |
| Atleta não recebe o e-mail do convite | Estado do convite na carteira; reenvio |
| Rollback do front deixa o atleta sem como preencher | O treinador completa no cadastro e conclui por ele |

## Open Questions & Assumptions

- Premissa de trabalho, a confirmar com o fundador: o atleta **não** é avisado de que o treinador mudou um campo
  durante o preenchimento. Campo não tocado segue o treinador; campo tocado vale o do atleta e o treinador vê.
  Substitui a tela de conflito prevista antes.
