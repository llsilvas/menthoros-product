# season-plan-ui

> Promovida do épico `add-season-plan-macrocycle` (2026-11-30), ajustada ao entregue pelas fatias
> `add-season-plan-*`, `season-plan-start-volume` e `add-season-recalculate-from-week`. A temporada do
> treinador vive numa aba do inbox (`/coach/inbox`), não no perfil do atleta (D6 do
> `add-season-plan-generate-tracer`). O audit consolidado de acessibilidade das três telas (seção 9 do
> épico) não rodou; aqui só o que as fatias verificaram.

## Requirements

### Requirement: Aba Temporada no inbox do treinador

O painel do atleta selecionado em `/coach/inbox` SHALL ter uma aba **Temporada**, entre **Diagnóstico** e
**Plano**. A aba SHALL ser escondida quando a leitura responde 404 com `code: SEASON_PLAN_DISABLED`; qualquer
outro erro SHALL mostrar o estado de erro.

A aba SHALL renderizar, conforme o estado:

- **carregando:** skeleton;
- **erro de leitura:** a mensagem e a ação "Tentar de novo", nunca o estado vazio;
- **sem prova-alvo:** orientação para marcar uma prova como alvo, sem mapa;
- **prova-alvo sem temporada:** a ação "Gerar temporada" (a geração é sempre manual); com o atleta em
  calibração, a ação SHALL ficar desabilitada com o motivo e a semana de calibração, consultados em
  `GET /api/v1/atletas/{atletaId}/calibracao`; se essa consulta falha, a ação fica habilitada;
- **temporada `PROPOSED`:** faixa informando que a proposta ainda não foi aprovada e não é visível ao atleta,
  com a ação "Aprovar temporada";
- **temporada `ACTIVE`:** a versão e a ação "Ajustar temporada", ou "Continuar ajuste" quando há
  `openDraftId`.

Com temporada, a aba SHALL mostrar: KPIs (total de semanas com a marca de preparação curta, dias até a
prova, fase atual com a semana, volume de pico); o mapa da temporada; os painéis de marcos e de validações
(sem alerta: "Proposta dentro dos limites"); e a tabela de semanas com Semana, Início, Fase (com descarga),
Volume, Longão e TSS.

O mapa SHALL exibir a faixa de fases sobre o volume planejado por semana, marcando a semana atual, as
descargas e os marcos. Realizado e previsto SHALL NOT aparecer no mapa.

#### Scenario: Sem prova-alvo
- **WHEN** o atleta não tem prova-alvo e o treinador abre a aba
- **THEN** vê a orientação para marcar a prova-alvo, sem mapa

#### Scenario: Prova-alvo sem temporada
- **WHEN** o atleta tem prova-alvo e nenhuma temporada
- **THEN** vê "Gerar temporada"; ao gerar, a aba mostra KPIs, a faixa de proposta, o mapa e a tabela

#### Scenario: Atleta em calibração
- **WHEN** o atleta está em calibração
- **THEN** "Gerar temporada" está desabilitada e o motivo aparece com a semana de calibração

#### Scenario: Erro de leitura
- **WHEN** a leitura da temporada falha
- **THEN** a aba mostra o erro com "Tentar de novo"

#### Scenario: Aprovação pela aba
- **WHEN** o treinador clica "Aprovar temporada" numa proposta
- **THEN** a aba passa a mostrar a temporada aprovada, sem o botão de aprovar

#### Scenario: Flag desligada
- **WHEN** a leitura responde 404 com `code: SEASON_PLAN_DISABLED`
- **THEN** a aba não aparece

---

### Requirement: Ponto de partida da proposta v1

Na proposta v1 com evidência de partida, a aba SHALL mostrar o volume de partida e a origem (mediana,
onboarding ou treinador), o volume que o motor propôs, o longão de partida e as 8 semanas usadas. A ação
"Ajustar volume e fases" SHALL abrir o formulário de parâmetros (semanas por fase, volume de partida e longão
de partida) e recalcular a proposta; o mapa e a tabela SHALL refletir os novos valores.

O texto do alerta `LONG_RUN_SHARE` SHALL explicar que o longão segue o maior treino recente do atleta.

#### Scenario: Recálculo da proposta
- **WHEN** o treinador recalcula a proposta v1 com outro volume de partida
- **THEN** a origem passa a treinador e o mapa e a tabela mostram as semanas recalculadas

---

### Requirement: Tela de ajuste da temporada (coach)

A rota `/coach/athletes/:atletaId/season/:seasonPlanId/adjust` (`CoachSeasonAdjustPage`) SHALL editar o
rascunho da próxima versão, mantendo a ativa em vigor até a aprovação.

A tela SHALL conter:

- tabela das semanas; as travadas (concluída, em andamento, da prova) SHALL ser só leitura e mostrar o
  motivo; as futuras SHALL abrir o diálogo de edição (fase, volume, TSS, longão, descarga, sessões-chave);
- em cada célula que mudou, o valor da ativa riscado ao lado do novo, e a origem da semana ("motor" ou
  "treinador");
- bloco "Parâmetros": semanas por fase (Base, Construção, Pico, Polimento) com a soma contra o total ao vivo
  e o volume de partida pré-preenchido; soma divergente SHALL desabilitar "Recalcular" e mostrar a
  diferença; "Recalcular" SHALL pedir confirmação listando as semanas que o motor regenera e avisando que as
  editadas pelo treinador ficam;
- bloco "Alterações" com o diff contra a ativa;
- as validações do rascunho;
- motivo obrigatório (até 255 caracteres): "Aprovar nova versão" SHALL ficar desabilitado sem motivo e pedir
  confirmação; "Descartar ajuste" SHALL pedir confirmação.

Erros 409 e 422 SHALL mostrar a mensagem do backend. No 409 da aprovação, a tela SHALL avisar que a ativa
mudou ou o ajuste foi fechado em outra sessão, manter o motivo digitado e oferecer "Descartar e recomeçar",
que descarta o rascunho e cria outro a partir da ativa atual.

#### Scenario: Edição de semana futura
- **WHEN** o treinador muda o volume de uma semana futura
- **THEN** a célula mostra o valor anterior riscado, a semana aparece como "treinador" e o bloco Alterações
  ganha a linha

#### Scenario: Semana travada
- **WHEN** a semana está concluída, em andamento ou é a da prova
- **THEN** a linha não é editável e mostra o motivo

#### Scenario: Soma de fases divergente
- **WHEN** a soma das semanas por fase difere do total do ciclo
- **THEN** "Recalcular" fica desabilitado e a diferença aparece

#### Scenario: Conflito de versão
- **WHEN** outra sessão aprovou uma versão e o treinador aprova o rascunho
- **THEN** vê a mensagem de conflito, o motivo continua no campo, e "Descartar e recomeçar" leva a um
  rascunho novo da ativa atual

#### Scenario: Fluxo completo (E2E)
- **WHEN** o treinador abre o ajuste, edita uma semana futura, recalcula e aprova com motivo
- **THEN** a aba Temporada mostra a nova versão

---

### Requirement: Diálogo de edição de semana com recálculo das seguintes

No diálogo de edição do ajuste, quando o treinador muda o volume e ainda não mexeu no TSS, o campo TSS SHALL
ser preenchido com `TSS original × volume novo / volume original`, arredondado; semana sem TSS ou com volume
zero SHALL NOT ser preenchida sozinha.

O diálogo SHALL oferecer "Só esta semana" (padrão, sem `followingPeakVolumeKm`) e "Recalcular as semanas
seguintes até a prova", esta só quando fase e descarga no formulário são Base, Construção ou Pico sem
descarga. Sob cada opção SHALL aparecer a consequência calculada da tabela (a semana seguinte que fica como
está, ou quantas semanas serão reescritas e quantas ficam).

Escolhido o recálculo, o campo "Volume de pico (km)" SHALL mostrar o pico atual e, quando a edição sobe o
volume, vir pré-preenchido com `volume da última semana de subida × volume novo / volume original`;
quando reduz, vazio. Pico menor que o volume digitado SHALL desabilitar o salvar com mensagem no campo.

Depois de salvar, se o pico alcançado ficar 0,5 km ou mais abaixo do pedido, a tela SHALL avisar que o limite
de rampa ou uma semana editada segurou a curva. O recálculo ancorado SHALL estar disponível na tela só no
ajuste; na proposta v1, só pela API.

#### Scenario: TSS acompanha o volume
- **WHEN** a semana tem 13,0 km e TSS 122 e o treinador digita volume 20,0
- **THEN** o campo TSS mostra 188 e é esse o valor enviado

#### Scenario: TSS digitado à mão
- **WHEN** o treinador digita TSS 150 e depois muda o volume
- **THEN** o TSS continua 150

#### Scenario: Pico sugerido
- **WHEN** o treinador escolhe recalcular, com volume 20,0 sobre 13,0 e última semana de subida em 16,2 km
- **THEN** o campo de pico mostra 24,9

#### Scenario: Aviso de pico não alcançado
- **WHEN** o pico pedido é 30,0 e a resposta alcança 26,4
- **THEN** a tela mostra o aviso; com pedido 24,2 e alcançado 24,1, não mostra

#### Scenario: Opção indisponível
- **WHEN** o formulário tem fase Polimento ou descarga marcada
- **THEN** a opção de recalcular as seguintes não aparece

---

### Requirement: Minha temporada na home do atleta

A home do atleta (`AthleteHomePage`) SHALL exibir o card "Minha temporada" quando `GET
/atletas/me/season-plan` responde 200, com: nome e data da prova-alvo, dias que faltam ("É hoje" no dia),
fase atual e até 3 próximos marcos com data. O card SHALL exibir a nota permanente "As semanas futuras são uma
previsão e podem mudar conforme seus treinos."

Com 204, erro de leitura ou resposta fora do contrato, o card SHALL NOT existir no DOM, e a home SHALL NOT ser
bloqueada por ele.

O card SHALL NOT exibir volume por semana, resumo da semana, sessões futuras nem validações. Atleta em
calibração não tem temporada (gate de geração e aprovação), então não há estado de calibração no card.

#### Scenario: Atleta com temporada ativa
- **WHEN** o atleta tem temporada `ACTIVE` e abre a home
- **THEN** vê a prova-alvo, os dias que faltam, a fase atual, os próximos marcos e a nota de previsão

#### Scenario: Atleta sem temporada aprovada
- **WHEN** a leitura responde 204
- **THEN** o card não existe no DOM

---

### Requirement: Acessibilidade das telas de temporada

O mapa da temporada SHALL ter alternativa textual (`role="img"` com o número de semanas, o volume de pico, a
semana atual, as descargas e os marcos), com o gráfico em `aria-hidden`; a tabela de semanas SHALL ser a alternativa completa.

As tabelas de semanas da aba e da tela de ajuste SHALL rolar horizontalmente dentro do próprio contêiner, sem
quebrar o layout da página. Listas de marcos e validações SHALL ser listas com rótulo acessível.

#### Scenario: Mapa com leitor de tela
- **WHEN** um leitor de tela encontra o mapa da temporada
- **THEN** recebe a descrição textual do mapa

#### Scenario: Tela estreita
- **WHEN** a aba ou a tela de ajuste é aberta em largura de telefone
- **THEN** a tabela de semanas rola horizontalmente no próprio contêiner
