# M020CGC ? Valida??o de CNPJ/CPF no Cadastro de Fornecedores

| Campo        | Valor                                      |
|--------------|--------------------------------------------|
| **Arquivo**  | `M020CGC.prw`                              |
| **Vers?o**   | 1.0.0                                      |
| **Autor**    | Jean Oliveira                              |
| **Data**     | 29/05/2026                                 |
| **M?dulo**   | Compras? Cadastro de Fornecedores (MATA020)|
| **Tipo**     | Ponto de Entrada + Gatilho SX7             |

---

## Objetivo

Automatizar o preenchimento de **A2_COD** (c?digo) e **A2_LOJA** (loja) no cadastro de fornecedores com base no **CNPJ/CPF** informado em **A2_CGC**, evitando duplicidade e agilizando inclus?es.

---

## Instala??o

### 1. Compilar e publicar o fonte

Compilar `M020CGC.prw` no ambiente Protheus (Pax).

### 2. Cadastrar o Ponto de Entrada

| Campo   | Valor     |
|---------|-----------|
| Ponto   | `M020CGC` |
| Programa| `U_M020CGC` |
| M?dulo  | MATA020   |

### 3. Criar o gatilho SX7 (uma vez por ambiente)

Executar no Protheus:

```
U_CriaGatA2C()
```

Isso cadastra na **SX7**:

| Campo SX7   | Valor          |
|-------------|----------------|
| X7_CAMPO    | A2_CGC         |
| X7_SEQUENC  | 001            |
| X7_REGRA    | U_G002A2C()    |
| X7_CDOMIN   | A2_COD         |
| X7_TIPO     | P              |
| X7_SEEK     | N              |
| X7_CONDIC   | INCLUI         |

### 4. Confirmar dicion?rio (SX3)

Verificar se o campo **A2_CGC** possui **X3_TRIGGER = S** no SX3. Atualizar via **SIGAMDI** se necess?rio.

---

## Regras de neg?cio

### Busca por CNPJ (14 d?gitos)

- Normaliza o documento (remove `.`, `-`, `/`)
- Compara a **raiz** (8 primeiros d?gitos)
- Filtra filial **0001** (matriz) no CNPJ
- Se encontrar: reutiliza **A2_COD** e **A2_LOJA** existentes
- Se n?o encontrar: gera pr?ximo **A2_COD** dispon?vel

### Busca por CPF (11 d?gitos)

- Compara o **documento completo**
- Loja padr?o: **01**
- Se encontrar: reutiliza c?digo existente
- Se n?o encontrar: gera pr?ximo **A2_COD**

### Determina??o da loja (A2_LOJA)

| Tipo   | Regra                              |
|--------|------------------------------------|
| CNPJ   | D?gitos 9 a 12 do documento        |
| CPF    | `01` (StrZero conforme tamanho SX3)|

---

## Fun??es expostas

| Fun??o           | Tipo  | Descri??o                                      |
|------------------|-------|------------------------------------------------|
| `U_M020CGC`      | PE    | Ponto de entrada na valida??o do A2_CGC        |
| `U_G002A2C`      | SX7   | Gatilho que preenche A2_COD na valida??o       |
| `U_CriaGatA2C`   | Setup | Cria o gatilho SX7 (executar uma vez)          |
| `U_BusCodSA2`    | API   | Retorna apenas o A2_COD para um CNPJ/CPF       |

### Fun??es internas (Static)

| Fun??o           | Descri??o                                           |
|------------------|-----------------------------------------------------|
| `SetA2CodLoja`   | Atualiza A2_COD/A2_LOJA em M->, oObj e model MVC   |
| `BusForSA2`      | Busca fornecedor; retorna `{cod, loja, lExiste}`   |
| `BusSA2Chave`    | Extrai chave de busca (raiz CNPJ ou CPF completo)  |
| `BusSA2LojaCnpj` | Calcula A2_LOJA a partir do documento              |
| `DocValido`      | Valida tamanho m?nimo do documento                  |
| `BusSA2Cnpj`     | Remove m?scara do CNPJ/CPF                          |
| `BusSA2Prox`     | Pr?ximo A2_COD via GetSXENum ou MAX+1               |

---

## Fluxo de execu??o

```mermaid
flowchart TD
    A[Usu?rio informa A2_CGC] --> B{Inclus?o?}
    B -->|N?o| Z[Fim - sem altera??o]
    B -->|Sim| C{Documento v?lido?}
    C -->|N?o| Z
    C -->|Sim| D[BusForSA2 - consulta SA2]
    D --> E{Encontrou fornecedor?}
    E -->|Sim| F[Reutiliza A2_COD e A2_LOJA]
    E -->|N?o| G[Gera pr?ximo A2_COD via BusSA2Prox]
    F --> H[SetA2CodLoja - atualiza tela/MVC]
    G --> H
    H --> I[Gatilho U_G002A2C complementa A2_COD na SX7]
```

---

## Par?metros do Ponto de Entrada

| PARAMIXB | Conte?do              |
|----------|-----------------------|
| [1]      | CNPJ/CPF informado    |
| [2]      | A2_COD                |
| [3]      | A2_LOJA               |

**Retorno:** `.T.` permite a opera??o | `.F.` bloqueia

---

## Hist?rico de vers?es

| Vers?o | Data       | Autor         | Descri??o                             |
|--------|------------|---------------|---------------------------------------|
| 1.0.0  | 29/05/2026 | Jean Oliveira | Vers?o inicial ? PE M020CGC + gatilho |

---

## Observa??es t?cnicas

- Compat?vel com cadastro MVC (MATA020): atualiza `FwModelActive()` nos models `SA2MASTER` ou `SA2`
- Utiliza **TopConnect** (`BeginSql`) para consulta na SA2
- Numera??o de c?digo via `GetSXENum("SA2","A2_COD")` com fallback `MAX(A2_COD) + 1`
- O PE sempre retorna `.T.` ? a valida??o bloqueante deve ser tratada em outro PE se necess?rio
