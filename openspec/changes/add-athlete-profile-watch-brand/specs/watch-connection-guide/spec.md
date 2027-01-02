## MODIFIED Requirements

### Requirement: Guia de conexão no perfil do atleta
O card de conexão intervals.icu SHALL mostrar o guia da marca do atleta, lida do perfil de
onboarding, antes e depois de conectar, com a ação "Conectar" acima do guia. Os guias das demais
marcas SHALL ficar acessíveis sem alterar o perfil. Sem marca conhecida, o card SHALL mostrar todos
os guias fechados e orientar o atleta a escolher o relógio no próprio card.

#### Scenario: Atleta COROS não conectado
- **WHEN** o atleta com `dispositivoMarca = COROS` abre o perfil sem ter conectado
- **THEN** vê o botão "Conectar com intervals.icu" e, abaixo, o guia COROS aberto com os passos de
  Connections e do calendário "Intervals.icu Training Plan" e o aviso da janela de 7 dias

#### Scenario: Atleta sem perfil de onboarding
- **WHEN** o atleta sem perfil (ou sem marca) abre o perfil
- **THEN** vê o botão "Conectar", o seletor de marca e todos os guias fechados
