# Spec delta: coach-sidebar-identity

> Capability: o rodapé da sidebar do treinador identifica **quem** está usando e **qual assessoria**
> está ativa, sem repetir a mesma string. Nenhum valor real de usuário é usado em teste — os nomes são
> sintéticos. A fonte dos dois valores é o contrato de `me`, que esta change não altera.
>
> **Gap:** GAP-187. **Change:** `fix-coach-sidebar-tenant-duplicate`.

## Requirement: O rodapé não repete a mesma string de nome

Quando o nome do usuário e o nome da assessoria ativa forem iguais sob o critério de normalização
decidido em `Q2`, o rodapé DEVE exibir a string uma única vez.

#### Scenario: A1 — nomes iguais exibem uma vez
- **Given** `coach.name = "Menthoros Run"` e `currentTenant.name = "Menthoros Run"`
- **When** a sidebar é renderizada
- **Then** a string `"Menthoros Run"` aparece uma única vez no rodapé

#### Scenario: A1b — igualdade normalizada
- **Given** `coach.name = "menthoros  run"` e `currentTenant.name = "Menthoros Run"`
- **When** a sidebar é renderizada com `Q2` normalizada
- **Then** as duas são tratadas como iguais e a string aparece uma única vez

## Requirement: A assessoria continua identificada quando os nomes diferem

Sendo os nomes diferentes, o rodapé DEVE continuar informando a assessoria ativa. A correção NÃO DEVE
esconder informação de quem não tem o defeito.

#### Scenario: A2 — nomes diferentes mantêm os dois papéis
- **Given** `coach.name = "Ana Souza"` e `currentTenant.name = "Assessoria Pace"`
- **When** a sidebar é renderizada
- **Then** os dois valores aparecem, distinguíveis entre si

#### Scenario: A3 — troca de tenant preservada
- **Given** um usuário com dois tenants disponíveis
- **When** ele usa o seletor no rodapé
- **Then** a troca funciona e o nome exibido acompanha o tenant ativo

#### Scenario: A4 — Sair continua por último
- **Given** a sidebar renderizada
- **When** o rodapé é inspecionado
- **Then** o botão Sair é o último elemento e está inalterado

#### Scenario: N1 — nome da assessoria ausente
- **Given** `currentTenant.name` nulo ou vazio
- **When** a sidebar é renderizada
- **Then** o rodapé não quebra e não exibe espaço vazio ambíguo

#### Scenario: N2 — nome do usuário ausente
- **Given** `coach.name` nulo ou vazio
- **When** a sidebar é renderizada
- **Then** o rodapé não quebra

#### Scenario: N4 — multi-tenant com nome igual ao do tenant ativo
- **Given** um usuário com 2+ tenants cujo nome coincide com o do tenant ativo
- **When** a sidebar é renderizada
- **Then** o seletor continua acessível e funcional

#### Scenario: N5 — sidebar colapsada
- **Given** a sidebar em modo ícone
- **When** o rodapé é renderizado
- **Then** nenhuma regressão de layout

#### Scenario: N6 — nome muito longo
- **Given** um nome acima do comprimento típico
- **When** a sidebar é renderizada em largura mínima
- **Then** o truncamento existente é preservado e não há overflow novo
