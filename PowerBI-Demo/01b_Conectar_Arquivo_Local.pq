// =============================================================================
// Power Query OFFLINE ? teste sem AppServer (usa demo-response.json)
// Power BI Desktop > Obter dados > Texto/CSV ou JSON do arquivo abaixo
// =============================================================================

let
    Caminho = "C:\caminho\para\Protheus\Pax\PowerBI-Demo\demo-response.json",
    Fonte = Json.Document(File.Contents(Caminho)),
    Kpis = Table.FromRecords({ Fonte[kpis] })
in
    Kpis
