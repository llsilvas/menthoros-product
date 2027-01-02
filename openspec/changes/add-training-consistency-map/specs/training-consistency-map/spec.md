# Spec delta: training-consistency-map

## ADDED Requirements

### Requirement: Cada dia do plano tem um estado

O sistema SHALL derivar, para cada treino planejado da janela, um estado entre Feito, Parcial, Não feito, Pulo
declarado, Descanso e Planejado. Dia em semana sem plano SHALL ser Sem dados.

#### Scenario: C1 — estados
- **GIVEN** treinos vencidos: um com realizado vinculado, um parcial, um com pulo declarado e um sem registro
- **WHEN** a consistência é consultada
- **THEN** os estados são Feito, Parcial, Pulo declarado e Não feito

#### Scenario: C3 — treino que ainda não venceu
- **GIVEN** um treino de amanhã e um de hoje sem registro
- **THEN** os dois são Planejado e ficam fora do denominador

#### Scenario: N4 — atividade cancelada na origem
- **GIVEN** um treino vencido vinculado a uma atividade cancelada
- **THEN** o estado é Não feito

#### Scenario: N8 — dois treinos no mesmo dia
- **GIVEN** um treino feito e um não feito no mesmo dia
- **THEN** o dia mostra Não feito
- **AND** o total soma 1 feito de 2

### Requirement: O total fecha com os dias mostrados

Os totais SHALL ser a soma dos treinos dos dias devolvidos. Percentual SHALL ficar ausente quando não há
treino vencido.

#### Scenario: C2 — soma
- **GIVEN** uma janela de 12 semanas
- **THEN** feitos e vencidos de `totals` são iguais à soma de `weeks` e à soma dos treinos de `days`

#### Scenario: C5 — parcial vale a fração
- **GIVEN** um parcial com fração 0,25 e outro sem fração gravada
- **THEN** os dois somam 0,75 em feitos

#### Scenario: B3 — semana sem plano
- **GIVEN** uma semana sem nenhum treino planejado
- **THEN** ela não tem percentual e a tela mostra "sem dados", não 0%

### Requirement: Atividade fora do plano é avisada

Quando um dia tem atividade sem treino planejado vinculado, o sistema SHALL informar isso no dia, sem mudar o
estado nem os totais.

#### Scenario: Treino sem vínculo em dia com atividade
- **GIVEN** um treino vencido sem vínculo e uma atividade sem vínculo no mesmo dia
- **THEN** o estado continua Não feito
- **AND** o detalhe do dia diz "Há uma atividade neste dia fora do plano"

### Requirement: O atleta vê o próprio mapa

O bloco "Estou cumprindo o plano?" SHALL mostrar 12 semanas, o total, a regra de contagem e o detalhe do dia
escolhido, sem avaliar o atleta.

#### Scenario: A1 — abrir o Progresso
- **WHEN** o atleta abre o Progresso em 390 px de largura
- **THEN** vê 12 semanas sem rolagem lateral, feitos de vencidos, percentual e a regra de contagem

#### Scenario: A2 — detalhe do dia
- **WHEN** o atleta toca num dia parcial
- **THEN** o painel mostra a data, o tipo de treino, a palavra "Parcial" e o tempo feito de prescrito

#### Scenario: A3 — atleta novo
- **GIVEN** a primeira semana com plano é a anterior à atual
- **THEN** o período diz "2 de 12 semanas", as outras 10 são Sem dados
- **AND** a tela informa quando o histórico começou e quando completa 12 semanas

#### Scenario: A4 — plano não visível
- **GIVEN** uma semana cujo único plano não é visível ao atleta
- **THEN** a resposta é igual à de uma semana sem plano

#### Scenario: A5 — teclado
- **WHEN** o atleta chega ao mapa com Tab
- **THEN** o foco entra em um único dia, as setas movem por dia e por semana e Enter escolhe
- **AND** o próximo Tab sai do mapa

#### Scenario: N5 — nada venceu
- **GIVEN** um atleta sem treino vencido
- **THEN** o bloco mostra a mensagem de que nada venceu ainda, sem mapa

### Requirement: O treinador lê o padrão no perfil

O perfil SHALL ter um card de aderência com barras semanais, contadores e mapa da mesma janela, escolhida por
um único seletor.

#### Scenario: B1 — um seletor para tudo
- **WHEN** o treinador troca de 12 para 4 semanas
- **THEN** barras, contadores e mapa passam a mostrar 4 semanas

#### Scenario: B2 — contadores que fecham
- **GIVEN** 34 feitos, 12 não feitos e 2 por vir
- **THEN** o card mostra também "de 48 planejados"

#### Scenario: Leitor de tela
- **WHEN** o treinador percorre o card com leitor de tela
- **THEN** ouve, por semana, quantos treinos foram feitos e em quais dias não foram

### Requirement: O treinador compara os atletas

O sistema SHALL listar os atletas da assessoria do mais longe ao mais perto do plano em 4 semanas, com a
trajetória de 26 semanas e o mapa de 12 meses do escolhido.

#### Scenario: L1 — ordem visível
- **WHEN** o treinador abre a lista
- **THEN** a coluna de aderência tem seta e `aria-sort="ascending"`
- **AND** atleta sem treino vencido vem no fim, sem percentual

#### Scenario: L2 — escolher um atleta
- **WHEN** o treinador escolhe um atleta
- **THEN** o painel de 12 meses mostra esse atleta e o foco vai para o título do painel

#### Scenario: L3 — vindo do perfil
- **WHEN** o treinador segue "Ver 12 meses" no perfil
- **THEN** a lista abre com aquele atleta escolhido

#### Scenario: L4 — custo constante
- **GIVEN** uma assessoria com 1 atleta e outra com 30
- **THEN** o número de consultas ao banco é o mesmo

### Requirement: Isolamento de tenant e papel

As leituras SHALL respeitar o tenant e o papel de quem consulta.

#### Scenario: N1 — atleta de outra assessoria
- **WHEN** o treinador consulta um atleta de outro tenant
- **THEN** recebe 404

#### Scenario: N2 — atleta em endpoint do treinador
- **WHEN** um atleta chama a lista da assessoria
- **THEN** recebe 403

#### Scenario: N3 — intervalo inválido
- **WHEN** `semanas` é 0 ou 54
- **THEN** a resposta é 400
