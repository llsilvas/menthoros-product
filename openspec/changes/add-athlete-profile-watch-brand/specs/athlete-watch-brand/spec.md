## ADDED Requirements

### Requirement: Declaração da marca do relógio no Perfil
O sistema SHALL permitir que o atleta declare ou altere a marca do próprio relógio no Perfil, com ou sem
onboarding. A declaração SHALL NOT alterar dados do cadastro nem conexões de integração. Ao trocar de marca,
o sistema SHALL apagar o modelo do relógio e o canal do rascunho incompatível com a marca nova. Com a flag do Garmin direto ligada e conexão Garmin ativa, o Perfil SHALL mostrar o card do
Garmin e SHALL NOT permitir trocar a marca até a desconexão.

#### Scenario: Atleta sem onboarding declara Garmin
- **WHEN** um atleta sem perfil de onboarding declara `GARMIN` e a flag do Garmin direto está ligada
- **THEN** a marca é gravada e o Perfil passa a mostrar o card do Garmin

#### Scenario: Declaração não altera o restante
- **WHEN** um atleta com onboarding completo altera a marca
- **THEN** status, objetivo, nível, dias, volume, lesão e linhas de integração permanecem iguais, e só mudam a
  marca, o modelo (apagado) e o canal incompatível (apagado)

#### Scenario: Outro atleta
- **WHEN** um atleta tenta gravar a marca de outro, ou um treinador chama o endpoint
- **THEN** o acesso é negado

#### Scenario: Flag desligada
- **WHEN** a flag do Garmin direto está desligada
- **THEN** o card é o do intervals.icu qualquer que seja a marca

#### Scenario: Canal intervals.icu ativo e marca Garmin
- **WHEN** um atleta com intervals.icu ativo declara `GARMIN` com a flag ligada
- **THEN** o card do Garmin avisa que conectar desliga o intervals.icu e pausa o Strava, e nada muda antes de
  conectar

#### Scenario: Garmin conectado
- **WHEN** um atleta com conexão Garmin ativa abre o Perfil com a flag ligada
- **THEN** vê o card do Garmin e o seletor desabilitado, com a orientação de desconectar para trocar de relógio
