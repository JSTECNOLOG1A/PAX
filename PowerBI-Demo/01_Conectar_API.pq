// =============================================================================
// Power Query (M) ? Demo: Protheus REST -> Power BI
// Cole em: Power BI Desktop > Transformar dados > Nova consulta > Consulta nula
// Substitua a URL base pela do seu AppServer (HTTPS + usu?rio/senha Basic se aplic?vel)
// =============================================================================

let
    BaseUrl = "https://SEU_APPSERVER/rest/APIDemoDash/dashboard",

    // Autentica??o Basic (ajuste usu?rio/senha do REST Protheus)
    Credenciais = [
        #"Authorization" = "Basic " & Binary.ToText(
            Text.ToBinary("usuario:senha"),
            BinaryEncoding.Base64
        )
    ],

    Fonte = Web.Contents(
        BaseUrl,
        [ Headers = Credenciais, Timeout = #duration(0, 2, 0, 0) ]
    ),

    Json = Json.Document(Fonte),

    // Expande KPIs para tabela de uma linha
    Kpis = Table.FromRecords({ Json[kpis] }),
    KpisTipado = Table.TransformColumnTypes(Kpis, {
        {"pedidosAbertos", Int64.Type},
        {"valorPedidos", Currency.Type},
        {"ticketMedio", Currency.Type},
        {"pctAtrasoEntrega", type number},
        {"leadTimeMedioDias", type number},
        {"fornecedoresAtivos", Int64.Type}
    }),

    PorFilial = Table.FromRecords(Json[porFilial]),
    PorFilialTipado = Table.TransformColumnTypes(PorFilial, {
        {"filial", type text},
        {"pedidos", Int64.Type},
        {"valor", Currency.Type},
        {"atrasoPct", type number}
    }),

    Evolucao = Table.FromRecords(Json[evolucaoMensal]),
    EvolucaoTipada = Table.TransformColumnTypes(Evolucao, {
        {"anoMes", type text},
        {"pedidos", Int64.Type},
        {"valor", Currency.Type}
    }),

    TopForn = Table.FromRecords(Json[topFornecedores]),
    TopFornTipado = Table.TransformColumnTypes(TopForn, {
        {"fornecedor", type text},
        {"valor", Currency.Type},
        {"pedidos", Int64.Type}
    })
in
    KpisTipado

// Dica: duplique esta consulta e altere o ?ltimo "in" para PorFilialTipado,
// EvolucaoTipada ou TopFornTipado ? cada uma vira uma tabela no modelo.
