# Spec delta: coach-sidebar-identity

> Capability: o rodapé da sidebar do treinador identifica **quem** está usando e **qual assessoria**
> está ativa, com o papel de cada nome declarado por rótulo, mesmo quando os dois nomes coincidem
> (decisão D1: nada é suprimido). Nenhum valor real de usuário é usado em teste — os nomes são
> sintéticos. A fonte dos dois valores é o contrato de `me`, que esta change não altera.
>
> **Gap:** GAP-187. **Change:** `fix-coach-sidebar-tenant-duplicate`.

## Requirement: Cada nome do rodapé declara o seu papel

No modo expandido, o rodapé DEVE exibir o nome do coach sob o rótulo "Treinador" e o nome da
assessoria ativa sob o rótulo "Assessoria", sejam os nomes iguais ou não (decisão D1).

#### Scenario: A1 — nomes iguais, cada um com o seu rótulo
- **Given** `coach.name = "Menthoros Run"` e `currentTenant.name = "Menthoros Run"`
- **When** a sidebar é renderizada expandida
- **Then** "Menthoros Run" aparece sob "Treinador" e sob "Assessoria"
- **And** a associação é verificada dentro do bloco de cada um (o do coach e o gatilho do seletor)

## Requirement: A assessoria continua identificada quando os nomes diferem

Sendo os nomes diferentes, o rodapé DEVE continuar informando a assessoria ativa. A correção NÃO DEVE
esconder informação de quem não tem o defeito.

#### Scenario: A2 — nomes diferentes mantêm os dois papéis
- **Given** `coach.name = "Ana Souza"` e `currentTenant.name = "Assessoria Pace"`
- **When** a sidebar é renderizada
- **Then** os dois valores aparecem, distinguíveis entre si

#### Scenario: A3 — seletor preservado (teste controlado)
- **Given** a sidebar com `availableTenants` de dois itens e `onTenantSwitch` passados por props
  (hoje o `CoachLayout` não os passa; ligar a troca está fora de escopo)
- **When** o usuário abre o seletor e escolhe o outro tenant
- **Then** `onTenantSwitch` é chamado com o id escolhido
- **And** ao receber o novo `currentTenant`, o nome sob "Assessoria" acompanha

#### Scenario: A4 — Sair continua por último
- **Given** a sidebar renderizada
- **When** o rodapé é inspecionado
- **Then** o botão Sair é o último elemento e está inalterado

#### Scenario: N1 — nome da assessoria ausente
- **Given** `currentTenant.name` vazio (o hook já converte ausência em `''`)
- **When** a sidebar é renderizada
- **Then** o rodapé não quebra e exibe "—" sob o rótulo "Assessoria"

#### Scenario: N2 — nome do usuário ausente
- **Given** `coach.name` vazio
- **When** a sidebar é renderizada
- **Then** o rodapé não quebra e exibe "—" sob o rótulo "Treinador"

#### Scenario: N4 — seletor com opções e nome igual ao do tenant ativo (teste controlado)
- **Given** `availableTenants` e `onTenantSwitch` passados por props, e o nome do coach igual ao do
  tenant ativo
- **When** a sidebar é renderizada
- **Then** o seletor continua acessível e funcional

#### Scenario: N5 — sidebar colapsada
- **Given** a sidebar em modo ícone
- **When** o rodapé é renderizado
- **Then** nenhuma regressão de layout e nenhum rótulo é exibido (os tooltips seguem com o nome)

#### Scenario: N6 — nome muito longo
- **Given** nomes de coach e assessoria com 60 caracteres, viewport 1280×600, sidebar expandida
- **When** a sidebar é renderizada
- **Then** os nomes seguem truncados numa linha e o rodapé não se sobrepõe ao último item de navegação
