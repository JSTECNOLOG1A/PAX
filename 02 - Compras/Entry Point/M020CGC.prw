#Include "Protheus.ch"
#Include "TopConn.ch"

/*/{Protheus.doc} M020CGC
Ponto de entrada de validacao do CNPJ/CPF (A2_CGC) no cadastro de fornecedores (MATA020).

Ao incluir um fornecedor, busca na SA2 por CNPJ/CPF existente e preenche automaticamente
A2_COD e A2_LOJA. Se nao encontrar, gera o proximo codigo disponivel.

O preenchimento visual em tela e complementado pelo gatilho SX7 (U_G002A2C).
Execute U_CriaGatA2C() uma unica vez para cadastrar o gatilho.

@type        User Function
@author      Jean Oliveira
@since       29/05/2026
@version     1.0.0
@obs         Regras de busca:
             - CNPJ (14 digitos): compara raiz (8 primeiros) + filial 0001 (matriz)
             - CPF (11 digitos): compara documento completo
             - Loja (A2_LOJA): CNPJ = digitos 9-12 do documento | CPF = 01
             Pre-requisitos: A2_CGC com X3_TRIGGER = S no SX3; gatilho SX7 cadastrado.
@table       SA2, SX7, SX3
@see         U_G002A2C, U_CriaGatA2C, U_BusCodSA2

Historico de versoes:
| Versao | Data       | Autor          | Descricao                              |
|--------|------------|----------------|----------------------------------------|
| 1.0.0  | 29/05/2026 | Jean Oliveira  | Versao inicial - PE M020CGC + gatilho  |

@param PARAMIXB[1], Character, CNPJ/CPF informado (quando disponivel)
@param PARAMIXB[2], Character, Codigo do fornecedor A2_COD
@param PARAMIXB[3], Character, Loja do fornecedor A2_LOJA
@return Logical, .T. permite a operacao / .F. bloqueia
@example     Cadastrar PE M020CGC no Configurador e executar U_CriaGatA2C() uma vez
/*/
User Function M020CGC()
	Local cCnpj   := ""
	Local aFornec := {}
	Local lInclui := (Type("INCLUI") == "L" .And. INCLUI)
	Local lRet    := .T.

	If Type("PARAMIXB") == "A" .And. Len(PARAMIXB) >= 1
		cCnpj := AllTrim(PARAMIXB[1])
	Else
		cCnpj := AllTrim(M->A2_CGC)
	EndIf

	If lInclui .And. DocValido(cCnpj)
		aFornec := BusForSA2(cCnpj)
		SetA2CodLoja(aFornec[1], BusSA2LojaCnpj(cCnpj))
	EndIf

Return lRet

/*/{Protheus.doc} G002A2C
Gatilho SX7 executado na validacao do campo A2_CGC.
Preenche A2_COD com codigo existente ou proximo codigo disponivel.

@type        User Function
@author      Jean Oliveira
@since       29/05/2026
@version     1.0.0
@obs         Cadastrado na SX7 via U_CriaGatA2C(). Condicao: INCLUI.
             Regra SX7: U_G002A2C() | Campo origem: A2_CGC | Destino: A2_COD
@return      Character, Codigo do fornecedor (A2_COD)
@example     U_G002A2C()
/*/
User Function G002A2C()
	Local aFornec := {}
	Local cRet    := M->A2_COD

	If Type("INCLUI") == "L" .And. !INCLUI
		Return cRet
	EndIf

	If Empty(M->A2_CGC) .Or. !DocValido(M->A2_CGC)
		Return cRet
	EndIf

	aFornec := BusForSA2(M->A2_CGC)
	cRet    := aFornec[1]

	SetA2CodLoja(cRet, BusSA2LojaCnpj(M->A2_CGC))

Return cRet

/*/{Protheus.doc} BusCodSA2
Retorna somente o codigo do fornecedor (A2_COD) a partir do CNPJ/CPF.

@type        User Function
@author      Jean Oliveira
@since       29/05/2026
@version     1.0.0
@param       cCnpj, Character, CNPJ ou CPF do fornecedor
@return      Character, Codigo A2_COD (existente ou proximo disponivel)
@example     U_BusCodSA2("12345678000199")
/*/
User Function BusCodSA2(cCnpj)
	Local aFornec := BusForSA2(cCnpj)

Return aFornec[1]

/*/{Protheus.doc} CriaGatA2C
Cria o gatilho SX7 para preencher A2_COD automaticamente ao validar A2_CGC.
Deve ser executado uma unica vez por ambiente.

@type        User Function
@author      Jean Oliveira
@since       29/05/2026
@version     1.0.0
@obs         Apos executar, confirmar A2_CGC com X3_TRIGGER = S no SX3
             e atualizar o dicionario (SIGAMDI) se necessario.
@return      Logical, .T. se executado com sucesso
@example     U_CriaGatA2C()
/*/
User Function CriaGatA2C()
	Local lOk   := .T.
	Local nOrdem := SX7->(IndexOrd())

	DbSelectArea("SX7")
	SX7->(DbSetOrder(1))

	If !SX7->(DbSeek(PadR("A2_CGC", TamSX3("X7_CAMPO")[1]) + "001"))
		RecLock("SX7", .T.)
		SX7->X7_CAMPO   := "A2_CGC"
		SX7->X7_SEQUENC := "001"
		SX7->X7_REGRA   := "U_G002A2C()"
		SX7->X7_CDOMIN  := "A2_COD"
		SX7->X7_TIPO    := "P"
		SX7->X7_SEEK    := "N"
		SX7->X7_CONDIC  := "INCLUI"
		SX7->(MsUnlock())
		MsgInfo("Gatilho criado: A2_CGC -> A2_COD (U_G002A2C)" + CRLF + ;
			"Confirme se A2_CGC possui X3_TRIGGER = S no SX3." + CRLF + ;
			"Atualize o dicionario (SIGAMDI) se necessario.", "Gatilho SA2")
	Else
		MsgInfo("Gatilho A2_CGC -> A2_COD ja cadastrado na SX7.", "Gatilho SA2")
	EndIf

	SX7->(DbSetOrder(nOrdem))

Return lOk

/*/{Protheus.doc} SetA2CodLoja
Atualiza A2_COD e A2_LOJA na memoria (M->), no objeto MVC (oObj) e no model ativo.

@type        Static Function
@author      Jean Oliveira
@since       29/05/2026
@version     1.0.0
@param       cCod,  Character, Codigo do fornecedor (A2_COD)
@param       cLoja, Character, Loja do fornecedor (A2_LOJA)
@return      Nil
/*/
Static Function SetA2CodLoja(cCod, cLoja)
	Local oModel  := Nil
	Local oMdlSA2 := Nil

	If Empty(cCod) .And. Empty(cLoja)
		Return Nil
	EndIf

	If !Empty(cCod)
		M->A2_COD := cCod
	EndIf

	If !Empty(cLoja)
		M->A2_LOJA := cLoja
	EndIf

	If Type("oObj") == "O" .And. oObj != Nil
		If !Empty(cCod)
			oObj:SetValue("A2_COD", cCod)
		EndIf
		If !Empty(cLoja)
			oObj:SetValue("A2_LOJA", cLoja)
		EndIf
	EndIf

	oModel := FwModelActive()

	If ValType(oModel) == "O"
		oMdlSA2 := oModel:GetModel("SA2MASTER")

		If ValType(oMdlSA2) != "O"
			oMdlSA2 := oModel:GetModel("SA2")
		EndIf

		If ValType(oMdlSA2) == "O"
			If !Empty(cCod)
				oMdlSA2:LoadValue("A2_COD", cCod)
			EndIf
			If !Empty(cLoja)
				oMdlSA2:LoadValue("A2_LOJA", cLoja)
			EndIf
		EndIf
	EndIf

Return Nil

/*/{Protheus.doc} BusForSA2
Busca fornecedor na SA2 pelo CNPJ/CPF e retorna codigo, loja e flag de existencia.

@type        Static Function
@author      Jean Oliveira
@since       29/05/2026
@version     1.0.0
@param       cCnpj, Character, CNPJ ou CPF do fornecedor
@return      Array, {A2_COD, A2_LOJA, lExiste}
             lExiste = .T. se encontrou fornecedor cadastrado
/*/
Static Function BusForSA2(cCnpj)
	Local aArea     := GetArea()
	Local aRet      := {Space(TamSX3("A2_COD")[1]), Space(TamSX3("A2_LOJA")[1]), .F.}
	Local aChave    := {}
	Local cCnpjBus  := ""
	Local cAliasQry := GetNextAlias()
	Local nTamCod   := TamSX3("A2_COD")[1]

	Default cCnpj := ""

	If Empty(cCnpj) .And. Type("M->A2_CGC") == "C"
		cCnpj := AllTrim(M->A2_CGC)
	EndIf

	cCnpjBus := BusSA2Cnpj(cCnpj)

	If Empty(cCnpjBus)
		RestArea(aArea)
		Return aRet
	EndIf

	aChave := BusSA2Chave(cCnpjBus)

	If Select(cAliasQry) > 0
		(cAliasQry)->(DbCloseArea())
	EndIf

	If aChave[2] // CNPJ: raiz (8 digitos) + filial do CNPJ = 0001 (matriz)
		BeginSql Alias cAliasQry
			SELECT
				SA2.A2_COD,
				SA2.A2_LOJA
			FROM %Table:SA2% SA2
			WHERE SA2.%NotDel%
			AND SA2.A2_FILIAL = %Exp:xFilial("SA2")%
			AND SUBSTRING(REPLACE(REPLACE(REPLACE(RTRIM(LTRIM(SA2.A2_CGC)), '.', ''), '-', ''), '/', ''), 1, 8) = %Exp:aChave[1]%
			AND SUBSTRING(REPLACE(REPLACE(REPLACE(RTRIM(LTRIM(SA2.A2_CGC)), '.', ''), '-', ''), '/', ''), 9, 4) = '0001'
			ORDER BY SA2.A2_COD, SA2.A2_LOJA
		EndSql
	Else // CPF: compara documento completo
		BeginSql Alias cAliasQry
			SELECT
				SA2.A2_COD,
				SA2.A2_LOJA
			FROM %Table:SA2% SA2
			WHERE SA2.%NotDel%
			AND SA2.A2_FILIAL = %Exp:xFilial("SA2")%
			AND REPLACE(REPLACE(REPLACE(RTRIM(LTRIM(SA2.A2_CGC)), '.', ''), '-', ''), '/', '') = %Exp:aChave[1]%
			ORDER BY SA2.A2_COD, SA2.A2_LOJA
		EndSql
	EndIf

	DbSelectArea(cAliasQry)
	(cAliasQry)->(DbGoTop())

	If !(cAliasQry)->(Eof())
		aRet[1] := PadR(AllTrim((cAliasQry)->A2_COD), nTamCod)
		aRet[2] := PadR(AllTrim((cAliasQry)->A2_LOJA), TamSX3("A2_LOJA")[1])
		aRet[3] := .T.
	Else
		aRet[1] := BusSA2Prox()
		aRet[3] := .F.
	EndIf

	(cAliasQry)->(DbCloseArea())

	RestArea(aArea)

Return aRet

/*/{Protheus.doc} BusSA2Chave
Extrai a chave de busca do documento normalizado (sem mascara).

@type        Static Function
@author      Jean Oliveira
@since       29/05/2026
@version     1.0.0
@param       cCnpjBus, Character, Documento sem pontuacao
@return      Array, {cChave, lRaiz}
             CNPJ: cChave = 8 primeiros digitos, lRaiz = .T.
             CPF:  cChave = documento completo, lRaiz = .F.
/*/
Static Function BusSA2Chave(cCnpjBus)
	Local cChave := ""
	Local lRaiz  := .F.

	// CNPJ (14 digitos): raiz = 8 primeiros | CPF (11 digitos): documento completo
	If Len(cCnpjBus) > 11
		cChave := Left(cCnpjBus, 8)
		lRaiz  := .T.
	Else
		cChave := cCnpjBus
		lRaiz  := .F.
	EndIf

Return {cChave, lRaiz}

/*/{Protheus.doc} BusSA2LojaCnpj
Determina a loja (A2_LOJA) com base no documento informado.

@type        Static Function
@author      Jean Oliveira
@since       29/05/2026
@version     1.0.0
@param       cCnpj, Character, CNPJ ou CPF do fornecedor
@return      Character, Loja padronizada (CNPJ: digitos 9-12 | CPF: 01)
/*/
Static Function BusSA2LojaCnpj(cCnpj)
	Local cDoc     := BusSA2Cnpj(cCnpj)
	Local nTamLoja := TamSX3("A2_LOJA")[1]
	Local cLoja    := ""

	// CNPJ: loja = 4 digitos apos a raiz (pos. 9 a 12) | CPF: loja padrao 01
	If Len(cDoc) > 11
		cLoja := SubStr(cDoc, 9, 4)
	Else
		cLoja := StrZero(1, nTamLoja)
	EndIf

Return PadR(cLoja, nTamLoja)

/*/{Protheus.doc} DocValido
Valida se o documento possui tamanho minimo para processamento.

@type        Static Function
@author      Jean Oliveira
@since       29/05/2026
@version     1.0.0
@param       cCnpj, Character, CNPJ ou CPF (com ou sem mascara)
@return      Logical, .T. se CNPJ >= 8 ou CPF >= 11 digitos
/*/
Static Function DocValido(cCnpj)
	Local cDoc := BusSA2Cnpj(cCnpj)
	Local lRet := .F.

	If Len(cDoc) > 11
		lRet := (Len(cDoc) >= 8)
	Else
		lRet := (Len(cDoc) >= 11)
	EndIf

Return lRet

/*/{Protheus.doc} BusSA2Cnpj
Remove mascara (pontos, tracos e barras) do CNPJ/CPF.

@type        Static Function
@author      Jean Oliveira
@since       29/05/2026
@version     1.0.0
@param       cCnpj, Character, CNPJ ou CPF com ou sem formatacao
@return      Character, Documento apenas com digitos
/*/
Static Function BusSA2Cnpj(cCnpj)
	Local cRet := AllTrim(cCnpj)

	cRet := StrTran(cRet, ".", "")
	cRet := StrTran(cRet, "-", "")
	cRet := StrTran(cRet, "/", "")

Return AllTrim(cRet)

/*/{Protheus.doc} BusSA2Prox
Retorna o proximo codigo de fornecedor disponivel (A2_COD).

@type        Static Function
@author      Jean Oliveira
@since       29/05/2026
@version     1.0.0
@obs         Utiliza GetSXENum("SA2","A2_COD") com fallback em MAX(A2_COD)+1
@return      Character, Proximo codigo A2_COD formatado
/*/
Static Function BusSA2Prox()
	Local cCodRet   := ""
	Local cAliasQry := GetNextAlias()
	Local cQuery    := ""
	Local nTamCod   := TamSX3("A2_COD")[1]

	cCodRet := GetSXENum("SA2", "A2_COD")

	If Empty(cCodRet)
		cQuery := " SELECT MAX(A2_COD) AS A2_COD "
		cQuery += " FROM " + RetSqlName("SA2") + " SA2 "
		cQuery += " WHERE " + RetSqlCond("SA2")

		cQuery := ChangeQuery(cQuery)

		If Select(cAliasQry) > 0
			(cAliasQry)->(DbCloseArea())
		EndIf

		DbUseArea(.T., "TOPCONN", TcGenQry(,, cQuery), cAliasQry, .F., .T.)

		DbSelectArea(cAliasQry)
		(cAliasQry)->(DbGoTop())

		If Empty((cAliasQry)->A2_COD)
			cCodRet := StrZero(1, nTamCod)
		Else
			cCodRet := Soma1(AllTrim((cAliasQry)->A2_COD))
		EndIf

		(cAliasQry)->(DbCloseArea())
	EndIf

Return PadR(cCodRet, nTamCod)
