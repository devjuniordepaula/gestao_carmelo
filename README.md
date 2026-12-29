# Gestão Carmelo

> Plataforma SaaS multi-tenant para gestão administrativa, financeira, formativa e comunitária de fraternidades.

---

## 🎯 Objetivo

O **Gestão Carmelo** nasceu para simplificar e organizar a rotina das fraternidades sem perder a beleza, a sobriedade e o cuidado com cada comunidade. O sistema oferece um ambiente seguro, isolado por fraternidade (*multi-tenant*), com controle de acesso por perfis (**Super Admin**, **Diretoria** e **Membros**), permitindo que a coordenação dedique menos tempo a planilhas e controles dispersos e mais tempo ao que realmente importa: o serviço, a formação e a vida fraterna.

---

## 🛠️ Stack Tecnológica

* **Linguagem & Runtime:** Elixir
* **Framework Web:** Phoenix & Phoenix LiveView
* **Banco de Dados & ORM:** PostgreSQL + Ecto (`Ecto.Multi` para operações atômicas)
* **Processamento em Background:** Oban
* **Estilização:** Tailwind CSS & HEEx Components
* **Segurança & Qualidade:**
  * RBAC + isolamento estrito por `tenant_id` (`Scope`)
  * Content Security Policy (CSP) e cabeçalhos seguros no `router.ex`
  * Rate limiting no login (`LoginRateLimiter`)
  * Pipeline automatizado via `cs.ps1` (`mix format`, compilação sem warnings, ExUnit, `mix sobelow`, `mix hex.audit`, `mix deps.unlock --check-unused` e checagens AST/regex)

---

## 🎨 Cores e Identidade Visual

A paleta é inspirada nos tons do hábito carmelita — transmitindo acolhimento, sobriedade, solidez e clareza:

| Token / Uso | Cor / Referência | Função |
| :--- | :--- | :--- |
| **Carmelo Dark** | Marrom escuro (`carmelo-dark`) | Sidebar, títulos principais e botões primários |
| **Carmelo Medium** | Marrom médio (`carmelo-medium`) | Hover, bordas sutis e elementos secundários |
| **Carmelo Light** | Creme / Off-white (`carmelo-light`) | Fundo geral da área de conteúdo e destaques suaves |
| **Texto Principal** | Marrom café (`#2C221E`) | Leitura confortável e alto contraste |
| **Entradas / Ativo** | Verde Esmeralda | Confirmações, pagamentos realizados e status ativos |
| **Pendente / Atenção** | Âmbar / Dourado | Mensalidades em aberto e avisos |
| **Saídas / Remoção** | Vermelho | Despesas, cancelamentos e ações destrutivas |

---

## 🧩 Temas e Padrão de Interface

* **Estrutura:** Layout com **sidebar fixa à esquerda** (em `carmelo-dark`, exibindo a fraternidade ativa, navegação principal e rodapé com usuário e logout) e **área de conteúdo clara em largura total (`w-full`)** com topo limpo.
* **Clareza e Coerência:** Cartões brancos com cantos arredondados e bordas suaves, tabelas responsivas sem rolagem horizontal desnecessária, inputs em tema claro com alto contraste e badges padronizados por contexto.
* **Tom:** Linguagem simples, acolhedora e objetiva em português.

---

## 🕊️ Espiritualidade

Mais do que um software de gestão, o **Gestão Carmelo** se inspira no carisma carmelita: a busca de Deus na oração silenciosa, a simplicidade de vida, a fraternidade e o serviço generoso.

Assim como **Santa Teresa d'Ávila**, **São João da Cruz** e **Santa Teresinha do Menino Jesus** ensinaram que as pequenas coisas feitas com amor e ordem glorificam a Deus, este projeto busca trazer organização, transparência e paz às comunidades — para que a administração seja sempre um meio silencioso a serviço da graça, e nunca um fardo.

---

Consagramos este projeto a Deus e a Nossa Senhora do Carmo.
Que toda linha de código, cada decisão tomada e cada comunidade servida por esta ferramenta sejam conduzidas sob a sua graça, proteção e maternal intercessão.

Nossa Senhora do Carmo, rogai por nós!
