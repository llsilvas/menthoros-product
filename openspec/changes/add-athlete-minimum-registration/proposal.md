**Tamanho:** M · **Trilha:** Full
**Iniciativa:** nenhuma — pedido do fundador a partir de um caso real de cadastro
**Gaps:** nenhum
**Decisões:** DEC-1, DEC-2, DEC-8, DEC-11 a DEC-15 (2026-12-27)

## Why

O treinador só consegue cadastrar um atleta preenchendo nome, nascimento, sexo, peso, altura, objetivo, nível,
dias e dia do treino longo (`AtletaDialog.tsx`, `validateForm`, front `98b594f`), e nada garante que o atleta
passou pelo onboarding antes de receber treino.

## What Changes

1. **Cadastro mínimo.** O treinador cria o atleta com nome e e-mail.
2. **Cadastro pendente.** Atleta novo só recebe treino com o cadastro completo e o onboarding concluído.
3. **Visibilidade.** A carteira lista o que falta; a geração, inclusive em lote, diz o que falta.
4. **Atletas atuais** recebem só o aviso, sem bloqueio.

## Decisões do fundador

- **DEC-1:** o treinador cadastra com o que tem; nome e e-mail bastam, e o e-mail é obrigatório.
- **DEC-2:** sem valor provisório para objetivo ou dias.
- **DEC-8:** nível é só do treinador; não informado, começa como `INICIANTE`.
- **DEC-11:** o preenchimento pelo atleta é a change `add-athlete-self-completion`; **as duas vão para produção na
  mesma promoção**.
- **DEC-12:** atleta com cadastro pendente não recebe treino. Completo = objetivo, dias, nascimento, sexo, peso,
  altura, dia do treino longo e onboarding concluído (que exige o relógio e a resposta sobre lesão).
- **DEC-13:** o onboarding concluído pelo treinador no lugar do atleta vale.
- **DEC-14:** a regra vale para atletas criados depois do deploy; os atuais só são avisados.
- **DEC-15:** atleta sem relógio marca "Outro".

## Premissas conferidas (backend `d041b35`, front `98b594f`)

- `AtletaInputDto`: objetivo, nível, dias e `temLesao` são obrigatórios só no grupo `OnCreate`, acionado pelo
  `POST`; e-mail é opcional; `objetivo` tem `@Pattern` que recusa texto em branco.
- `createAtleta` é o único lugar que cria atleta a partir de entrada do usuário.
- `PlanoSemanal` novo só nasce em `PlanGenerationPersister`; inclusão manual, prova e ações do atleta atuam sobre
  plano existente. Bloquear a geração impede o atleta de receber treino.
- A geração vai pelo lote, inclusive para um atleta (`usePlanoSemanal.ts`); `BatchPlanProcessor` troca a mensagem
  de regra por uma genérica e conta a recusa para o corte de três falhas seguidas.
- `PlanGenerationContextLoader.validarEstadoAtleta` falha um campo por vez.
- A temporada (`SeasonPlanServiceImpl.generate`) parte da prova alvo e não cria treino.
- `Atleta.objetivo` é `nullable = false` na entidade; `V1` cria a coluna anulável, e a leitura do CPO diz que em
  produção ela é `NOT NULL` (não reconferida).
- `AtletaOutputDto.idade` é `int`.
- A conclusão do onboarding copia objetivo, nível, dias e volume do rascunho mesmo nulos.
- `Atleta.email` é único entre todas as assessorias, e a exclusão só inativa.

Quem é afetado: treinador (`TECNICO`/`ADMIN`) em `/coach/athletes`; `ADMIN` também em `/atletas`.

## Critérios de aceite

- **CA1:** criar só com nome e e-mail (`temLesao=false` no corpo) é aceito; objetivo e dias ficam vazios e o
  nível fica `INICIANTE`.
- **CA2:** `POST` sem e-mail responde 400; a edição não passa a exigir e-mail.
- **CA3:** a carteira mostra "Cadastro pendente" com o que falta, incluindo o onboarding; a marca some quando
  nada falta.
- **CA4:** atleta novo pendente não ganha plano semanal: a geração individual e em lote recusa listando tudo o que
  falta, e nenhum plano nem treino é gravado.
- **CA5:** num lote com três ou mais pendentes e outros completos, os completos são gerados.
- **CA6:** atleta anterior ao deploy com campos ou onboarding faltando gera plano como hoje e aparece com aviso.
- **CA7:** carteira, perfil, `/atletas` e Home do treinador abrem com atleta mínimo; vazios aparecem como "—",
  idade não aparece como 0 e o cálculo de carga de atividade termina.
- **CA8:** conclusão de onboarding sem objetivo, nível, dias ou volume não apaga os gravados.
- **CA9:** o treinador edita e salva um único campo de um atleta mínimo, e o `PUT` leva só esse campo e o nome.

## Non-goals

- Atleta completar os próprios dados e ser levado a isso (`add-athlete-self-completion`).
- Convite pelo WhatsApp; bloqueio da temporada; importação por CSV; limpar valor já preenchido.

## Capabilities

- **Nova:** `athlete-minimum-registration`.

## Impact

Backend e front. Schema: `tb_atleta.objetivo` anulável e `tb_atleta.requires_onboarding`. API: `POST` de atleta,
`pendingFields` na carteira, `idade` anulável.

## Métrica de sucesso

Tempo do treinador para cadastrar um atleta, antes e depois; atletas novos ainda pendentes 14 dias após o deploy.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Atleta novo fica sem treino esperando o onboarding | Lista do que falta; o treinador pode completar e concluir por ele (DEC-13) |
| Entre as duas entregas o atleta não tem como preencher tudo | Sobem juntas (DEC-11) |
| Atleta que já passou por outra assessoria não pode ser cadastrado com o mesmo e-mail (409) | Aceito; change própria se ocorrer |
| Atletas atuais sem nascimento seguem com FC máxima estimada (180 no cálculo, 190 no card de zonas) | Aceito; aviso na carteira |

## Open Questions & Assumptions

- Premissa: `DROP NOT NULL` é seguro onde a coluna já é anulável.
