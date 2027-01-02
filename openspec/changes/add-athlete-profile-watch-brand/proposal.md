# Atleta declara o relógio no Perfil e o card Garmin aparece sem refazer o onboarding

**Tamanho:** M · **Trilha:** Full
**Iniciativa:** nenhuma — pedido do fundador a partir de um caso real de atleta que não conseguia conectar o Garmin
**Gaps:** nenhum
**Decisões:** DEC-1 (fundador, 2027-01-02, sessão WebUI): expor a marca do relógio no Perfil (ou tornar o card Garmin visível a partir da declaração do relógio/canal), sem depender do rascunho de onboarding — "importante, faça isso" ao handoff proposto
**Evidências:** HND-garmin-card-sem-marca-20270102 (`menthoros-brain/10-Product/Engineering Handoffs/sem-iniciativa/`); EV-20270102-546, EV-20270102-547, EV-20270102-548; origem no GAP-196 (não declarado em `Gaps:` porque change sem iniciativa não pode declarar gap)

Trilha Full: toca os dois repos e cria contrato de API.

## Why

O card de conexão do Perfil só é o do Garmin com a flag do Garmin direto ligada **e** marca `GARMIN` no
perfil de onboarding. Atleta sem perfil de onboarding não tem onde declarar o relógio e vê sempre o card
do intervals.icu. Em produção (leitura de 2027-01-02, evidência do handoff, não conferível pelo código):
11 atletas ativos, 4 com perfil (todos `GARMIN`), 7 sem perfil. O caso que originou o pedido é um desses 7.

Sem o canal conectado não entra o dado executado nem a conciliação que o treinador usa.

## Premissas conferidas no código (front `d68aae3`, backend `ccbfe82`)

- Card: `AthleteProfilePage.tsx:17-19,35` — confirmado.
- Marca vem do rascunho; sem perfil o GET devolve 204: `useAthleteWatchBrand.ts:28-31`, `OnboardingController.java:80-85` — confirmado.
- Perfil não tem campo de relógio: `AthleteProfilePage.tsx:35-48` — confirmado.
- Quem é afetado: papel `ATLETA`, rota `/athlete/profile` (`App.tsx:143,152`) — confirmado.
- `/athlete/onboarding` segue alcançável por qualquer `ATLETA` (`App.tsx:154`) — confirmado.
- Conectar Garmin desativa o intervals.icu e pausa o Strava: `GarminConnectionServiceImpl.java:69-77` — confirmado.
- O backend não exige marca para autorizar o Garmin: a marca só escolhe o card no front.

Correções ao handoff:

1. **O atleta sem perfil não fica "sem card"**: fica com o card do intervals.icu, desconectado. O que falta é o card do Garmin (afeta a leitura de A8).
2. **O treinador já vê a marca do relógio** (`CoachAthleteProfileServiceImpl.java:217-222`, `CoachWatchLine.tsx`). A marca declarada no Perfil passa a aparecer para ele sem exibição nova; só o texto "(informado no onboarding, não confirmado)" (`CoachWatchLine.tsx:93`) deixa de ser verdade e muda para "informado pelo atleta, não confirmado".
3. **`POST /onboarding` não serve para gravar só a marca**: sobrescreve todos os campos do rascunho (`OnboardingServiceImpl.java:229-245`) e, com a flag ligada, recusa marca `GARMIN` com canal diferente de `GARMIN` (`:410-413`). Precisa de endpoint próprio.

## What Changes

- **Backend:** `PUT /api/v1/atletas/{atletaId}/relogio` (só o próprio atleta) grava apenas a marca no perfil de onboarding, criando a linha em `RASCUNHO` se não existir. Sem migration.
- **Frontend:** seletor de marca no card de conexão do Perfil; trocar a marca troca o card na hora.
- **Frontend:** o card do Garmin desconectado avisa que conectar desliga o intervals.icu e pausa o Strava; o treinador passa a ler "informado pelo atleta".
- **Frontend:** o guia sem marca deixa de mandar o atleta "informar no onboarding".

## Capabilities

- `athlete-watch-brand` (nova)
- `watch-connection-guide` (modificada: guia no perfil do atleta)

## Critérios de aceite

- **A1** — GIVEN um `ATLETA` sem perfil de onboarding, WHEN abre o Perfil, THEN vê o campo para declarar ou alterar a marca do relógio, sem abrir o onboarding.
- **A2** — GIVEN flag do Garmin direto ligada, WHEN o atleta declara `GARMIN`, THEN o Perfil mostra o card do Garmin com "Conectar Garmin", e o atleta conclui a conexão pelo Garmin Connect.
- **A3** — GIVEN uma marca declarada, WHEN o atleta sai e volta ao app, THEN a marca continua lá; e objetivo, nível, dias, volume e lesão do cadastro (`Atleta` e rascunho) são iguais aos de antes.
- **A4** — GIVEN um canal ativo, WHEN o atleta declara `GARMIN`, THEN nenhuma linha de integração muda; WHEN depois conecta o Garmin, THEN o intervals.icu é desativado e o Strava pausado, como hoje.
- **A5** — GIVEN marca diferente de `GARMIN` ou nenhuma marca, WHEN o atleta abre o Perfil, THEN vê o card do intervals.icu e pode alterar a marca. (O caso "Garmin conectado e marca trocada" está na pergunta Q3.)
- **A6** — GIVEN flag do Garmin direto desligada, WHEN o atleta abre o Perfil com qualquer marca, THEN vê o card do intervals.icu, sem card nem oferta de conexão direta Garmin. "Garmin" segue aparecendo como opção de marca e no guia via intervals.icu (ver Q5).
- **A7** — GIVEN perfil de onboarding `COMPLETO`, WHEN o atleta abre o Perfil, THEN vê o card do próprio relógio como hoje, sem refazer o onboarding.
- **A8** — GIVEN atleta sem perfil de onboarding e com o intervals.icu inativo, flag ligada, WHEN declara `GARMIN`, THEN o card do Garmin aparece e a conexão é possível.

## Não-objetivos

Mudar o onboarding; novos canais (COROS, Apple, Polar, Suunto etc.); refazer a tela de Perfil além do
seletor; alterar a flag do Garmin direto; desconectar ou trocar de canal direto pelo Perfil; nova exibição
do relógio ao treinador; mudar o uso da marca no Confidence Scorer.

## Métrica de sucesso

Atletas ativos com o card do próprio relógio visível no Perfil: linha de base 4 de 11 (2027-01-02).
Alvo: o caso de origem conecta o Garmin com a leitura de atividades autorizada (`activityExport`) e o
treinador vê ao menos uma atividade dele. A rotina do treinador não muda; o ganho é receber o executado e a
conciliação desses atletas.

## Open Questions & Assumptions

Perguntas do handoff (respondem: fundador). O design assume a recomendação; nenhuma é critério de aceite.

- **Q1** — Campo no Perfil ou seletor dentro do card de conexão? Recomendação: no card, com as marcas do onboarding.
- **Q2** — A marca declarada sem onboarding vale como prior do Confidence Scorer? Recomendação: sim. Gravando no perfil de onboarding, já vale sem código novo (`OnboardingServiceImpl.java:499`); responder "não" exigiria separar o armazenamento.
- **Q3** — Trocar a marca com Garmin conectado desconecta ou pede confirmação? Recomendação do handoff: pede
  confirmação e não desconecta. **Há um buraco:** por A5 o card vira intervals.icu e o atleta perde o botão
  de desconectar o Garmin que continua ativo. Recomendação revista (revisão de produto): com Garmin ativo,
  o card continua o do Garmin, o seletor fica desabilitado com "desconecte para trocar de relógio", sem
  diálogo; vira exceção escrita em A5. **Bloqueia a task 2.3.**
- **Q4** — Mostrar motivo do último erro de sync ou histórico de conexões? Recomendação: fora desta change. (Hoje o card já mostra `ultimoErro` de conexão ativa.)
- **Q5** (nova) — A6 do handoff diz que o card "não menciona Garmin" com a flag desligada, mas o guia do intervals.icu já cita Garmin hoje. Assumido: A6 trata da conexão direta.

Hipóteses do handoff, não medidas:

- Os 7 atletas sem perfil não têm relógio declarado; não se sabe qual usam nem quantos precisam do canal Garmin.
- O acesso ao onboarding pela rota é um contorno não descoberto; uso real não medido.

## Riscos e mitigações

- **Aba antiga do onboarding** pode sobrescrever a marca salva no Perfil (`POST` grava o formulário inteiro). Aceito: o último que salva vence, como já é hoje no rascunho; sem controle de versão.
- **Escrita concorrente** na criação da linha (unique `(atleta_id, tenant_id)`): uma requisição falha; repetir é seguro. O front mostra o erro e mantém o valor gravado.
- **Perfil só com marca pode ser concluído** pelo onboarding: já é possível hoje com um rascunho só com marca (`OnboardingServiceImpl.java:292-299`); a change não cria caminho novo na tela.
- **Card troca e o canal ativo some da tela** (intervals.icu ativo, atleta declara `GARMIN`, cancela o consentimento): o intervals.icu segue ativo; o atleta recupera os controles voltando a marca. O aviso no card do Garmin diz o que conectar faz.

Revisões de 2027-01-02: produto (`product-reviewer`, Refine) e adversarial (Codex, NO-GO para o texto anterior). Achados incorporados aqui, no design, nas tasks e na spec; o texto revisado não passou por nova rodada.
