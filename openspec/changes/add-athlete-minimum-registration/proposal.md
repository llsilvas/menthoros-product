**Tamanho:** M · **Trilha:** Full
**Iniciativa:** nenhuma — pedido do fundador a partir de um caso real de cadastro
**Gaps:** nenhum
**Decisões:** DEC-1, DEC-2, DEC-8 e DEC-11 (2026-12-27)

## Why

O treinador só consegue cadastrar um atleta preenchendo nome, nascimento, sexo, peso, altura, objetivo, nível,
dias e dia do treino longo (`AtletaDialog.tsx`, `validateForm`, front `98b594f`). Parte disso só o atleta sabe e
o treinador nem sempre tem na hora.

## What Changes

1. **Cadastro mínimo.** O treinador cria o atleta com nome e e-mail. O resto é opcional e pode ser completado
   por ele depois.
2. **Pendência visível.** Enquanto faltar objetivo ou dias, a carteira marca "Cadastro pendente" e lista o que
   falta.
3. **Sem valor inventado.** A geração de plano é recusada listando tudo o que falta.
4. **Nível.** Não informado, começa como `INICIANTE`.

## Decisões do fundador

- **DEC-1:** nome e e-mail são os únicos obrigatórios; o resto fica pendente e visível.
- **DEC-2:** sem valor provisório para objetivo ou dias; geração bloqueada até existirem.
- **DEC-8:** nível não informado começa como `INICIANTE`.
- **DEC-11:** a change foi dividida. O atleta completar o próprio cadastro pelo onboarding, o conflito com o
  treinador, a divergência e o estado do convite são de `add-athlete-self-completion`. Até ela, quem completa é
  o treinador; a parte "o atleta completa" da DEC-1 fica adiada.

## Premissas conferidas (backend `d041b35`, front `98b594f`)

- `AtletaInputDto`: objetivo, nível, dias e `temLesao` são obrigatórios só no grupo `OnCreate`, acionado pelo
  `POST`; e-mail é opcional; `objetivo` tem `@Pattern` que recusa texto em branco.
- `Atleta.objetivo` é `nullable = false` na entidade; a coluna é `NOT NULL` em produção (leitura do CPO, não
  reconferida). `nivelExperiencia` também.
- `createAtleta` é o único lugar que cria atleta a partir de entrada do usuário (`AtletaServiceImpl`).
- A geração semanal passa por `PlanGenerationContextLoader.validarEstadoAtleta`, que falha um campo por vez.
- A temporada (`SeasonPlanServiceImpl.generate`) parte da prova alvo e não usa objetivo nem dias.
- `AtletaOutputDto.idade` é `int`; `Atleta.getIdade()` devolve nulo sem nascimento.
- A conclusão do onboarding copia objetivo, nível, dias e volume do rascunho mesmo nulos, por cima do atleta
  (`OnboardingServiceImpl.concluirOnboarding`).

Quem é afetado: treinador (`TECNICO`/`ADMIN`) em `/coach/athletes`; `ADMIN` também em `/atletas`, mesmo diálogo.

## Critérios de aceite

- **CA1:** Dado um treinador, quando cria um atleta só com nome e e-mail e a caixa de lesão desmarcada, então o
  cadastro é aceito, objetivo e dias ficam vazios e o nível fica `INICIANTE`.
- **CA2:** Dado um `POST` sem e-mail, então a API responde 400. A edição continua sem exigir e-mail.
- **CA3:** Dado um atleta sem objetivo ou dias, então a carteira mostra "Cadastro pendente" com o que falta; a
  marca some quando o treinador preenche os dois.
- **CA4:** Dado um atleta sem objetivo e sem dias, quando o treinador gera o plano semanal, então a recusa (422)
  cita os dois e nenhum campo é gravado.
- **CA5:** Dado um atleta mínimo, quando carteira, perfil do treinador, `/atletas` e a Home do treinador são
  abertos, então os vazios aparecem como "—" ou "não informado", a idade não aparece como 0 e nada falha.
- **CA6:** Dado um atleta mínimo com atividade registrada, quando a carga é calculada, então o cálculo termina.
- **CA7:** Dado um atleta com objetivo e dias, quando uma conclusão de onboarding chega sem eles, então os
  valores gravados permanecem.
- **CA8:** Dado um atleta mínimo, quando o treinador edita e salva só o objetivo, então o `PUT` leva só o
  objetivo e o nome, e o salvamento é aceito.

## Non-goals

- O atleta completar os próprios dados, conflito, divergência e estado do convite (`add-athlete-self-completion`).
- Link de convite por WhatsApp (`add-athlete-invite-whatsapp-link`).
- Valores provisórios; bloqueio da temporada; importação por CSV.
- Limpar um valor já preenchido pela edição (o `PUT` preserva o que não vai).

## Capabilities

- **Nova:** `athlete-minimum-registration`.

## Impact

- **Repos:** backend e front. **Schema:** `tb_atleta.objetivo` passa a aceitar nulo.
- **API:** `POST /api/v1/atletas` exige e-mail e deixa de exigir objetivo, nível e dias; carteira ganha
  `pendingFields`; `idade` pode ser nula.

## Métrica de sucesso

Tempo do treinador para cadastrar um atleta, cronometrado antes e depois do deploy.

## Riscos e mitigações

| Risco | Mitigação |
|---|---|
| Atletas ficam pendentes e ninguém completa | Marca na carteira; contagem 14 dias após o deploy (V3) |
| Sem nascimento, as zonas usam FC máxima 180 (`Atleta.getFcMaximaCalculada`) | Risco aceito; já é possível pela API |
| Sem dia do treino longo, o prompt usa sábado | Risco aceito; já é o comportamento atual |
| E-mail é único entre assessorias e agora é obrigatório | Duplicado segue respondendo 409, como hoje |

## Open Questions & Assumptions

- Premissa: o `NOT NULL` de produção em `objetivo` sai com a migration; `DROP NOT NULL` é seguro também onde a
  coluna já aceita nulo.
