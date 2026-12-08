# Proposta — visão municipal no dashboard V2

**Situação:** proposta para avaliação (04/12/2026). Nada foi implementado, baixado ou alterado.
**Escopo:** só a V2. A V1, o ETL, as 7 tabelas aprovadas e as decisões D01–D27 não mudam.

## 1. O que já existe no projeto

**Tabela aprovada:** `data/processed/preco_semestral_municipio.csv` (D17–D20). É gerada pelo mesmo ETL das tabelas de UF e Brasil, mas não é usada pelo painel hoje.

| Item | Valor medido (somente leitura, DuckDB) |
|---|---|
| Tamanho | 1,26 MB |
| Linhas | 23.342 (semestre × município × combustível) |
| Colunas | semestre, uf_codigo_ibge, uf_sigla, municipio, produto, preco_medio, registros, postos, meses_com_dado |
| Municípios distintos | 466 (de 5.570 do país, cerca de 8%) |
| Municípios por semestre (gasolina comum) | de 358 (segundo semestre de 2024) a 461; 417 no segundo semestre de 2026 |
| Presentes nos 11 semestres (gasolina comum) | 310 de 466 |
| Municípios por UF (gasolina comum) | SP 108, MG 58, RS 37, RJ 33, BA 32 … DF 1, RR 1 |
| Linhas com menos de 10 registros | 351 |
| Linhas com 1 posto | 260 |
| Mediana de registros por linha | 150 |

**O que falta na tabela:**
- Não há **código IBGE do município**, só o nome em maiúsculas e sem acentos (ex.: `JI-PARANA`, `SANTA BARBARA D'OESTE`). Um nome se repete em duas UFs (`VALENCA`, na BA e no RJ), o que se resolve pela UF.
- Não há variação semestral por municípios comuns: esse conceito só existe nas tabelas de UF e Brasil.
- Não há alerta de cobertura por município.

**Malha:** o projeto tem só a malha das UFs (`data/raw/ibge/malha_uf_br_ibge.geojson`). Não há malha nem lista oficial de municípios.

## 2. Limitações que valem para qualquer opção

1. **A pesquisa da ANP não cobre o país inteiro.** Cerca de 92% dos municípios não têm coleta. Num mapa municipal, a maior parte do território apareceria como "não pesquisado". A legenda precisa dizer que isso é ausência de pesquisa, não ausência de mercado, e nada pode ser preenchido ou estimado (regra já vigente).
2. **Amostras pequenas.** Em vários municípios há 1 posto ou poucos registros por semestre, então o preço municipal oscila muito mais que o da UF.
3. **A presença muda ao longo do tempo.** 156 municípios não aparecem em todos os semestres. A comparação entre períodos precisa mostrar quantos meses têm dado.
4. **Sem variação oficial no nível municipal.** Compará-la com a variação por municípios comuns da UF seria enganoso.

## 3. Opções

### Opção A — painel municipal sem mapa (recomendada como 1ª etapa)
Ao selecionar uma UF, um card mostra o ranking dos municípios pesquisados naquela UF no período, com preço médio, registros, postos e meses com dado.
- **Dados:** só a tabela aprovada. Sem download nem fonte nova.
- **Cálculo:** a mesma regra R1 (preço do período = média de todos os registros, ou seja, média dos semestres ponderada por registros).
- **Avisos:** "amostra pequena" conforme um critério a definir (decisão 3 abaixo) e a cobertura em "N de M meses".
- **Assistente:** opcionalmente, uma ferramenta `consultar_municipios` só de leitura, para perguntas como "qual o município mais caro da Bahia?".
- **Esforço:** baixo. Mais 1,26 MB publicados.
- **Risco:** baixo. Não há junção com fontes externas.

### Opção B — mapa municipal coroplético (2ª etapa)
Ao aproximar uma UF, o mapa desenha os municípios dela. Os pesquisados são coloridos pelo preço; os demais aparecem hachurados como "não pesquisado pela ANP".
- **Dados novos, que precisam de aprovação:**
  1. **Lista oficial de municípios do IBGE** (API de localidades), para obter o código de 7 dígitos e ligar os nomes da tabela ANP à malha. A junção é por UF + nome normalizado e precisa de validação com meta de 100% dos 466 municípios casados. Casos não casados são listados e corrigidos manualmente, com registro.
  2. **Malhas municipais do IBGE por UF** (API de malhas v3, `intrarregiao=municipio`, na qualidade mais leve). São 27 arquivos, carregados só quando a UF é selecionada. O tamanho será medido no download e registrado no manifesto, como foi feito com a malha das UFs.
- **Armazenamento:** os arquivos brutos ficam em `data/raw/ibge/`, com SHA-256 no manifesto. A tabela de correspondência nome → código fica numa tabela auxiliar nova e validada. A tabela aprovada não é alterada.
- **Esforço:** médio.
- **Risco:** médio. Envolve a junção por nome e o peso das malhas.

### Opção C — pontos por município (alternativa à B)
Um círculo por município pesquisado, em vez de polígonos, colorido pelo preço e com tamanho pelo número de registros.
- **Vantagem:** destaca o que foi pesquisado, sem um mapa majoritariamente hachurado.
- **Custo:** também precisa de coordenadas oficiais (sede ou centroide do IBGE), ou seja, da mesma lista e da mesma junção da opção B.

## 4. Recomendação
Fazer a **opção A** primeiro: resolve "ver os municípios da UF" usando só dados aprovados. Depois, se o resultado for útil, fazer a **opção B** (ou a C), com o download do IBGE aprovado e registrado.

## 5. Decisões necessárias (do usuário)
1. **Incluir `preco_semestral_municipio` no painel V2.** Seria registrado como D28, revisão de escopo da V2; a tabela não muda.
2. **Download do IBGE** (só para a B ou a C): lista de municípios e malhas municipais por UF, nas fontes públicas oficiais, sem custo.
3. **Critério de "amostra pequena"**, que só sinaliza e nunca exclui. Por exemplo: menos de 3 postos ou menos de 10 registros no período. Hoje há 260 linhas semestrais com 1 posto e 351 com menos de 10 registros.
4. **Variação municipal:** a recomendação é não exibir. Se for exibida, seria só como "diferença entre médias", com o rótulo explícito.
5. **Ferramenta municipal no assistente:** sim ou não.

## 6. O que não muda em nenhuma opção
- ETL, as 7 tabelas aprovadas, os cálculos da tela e as regras R1–R3.
- D01–D27, a lógica dos filtros, a V1 e as funções atuais do assistente. Uma eventual ferramenta nova seria só acréscimo.
- Nenhum valor estimado, interpolado ou completado. Município sem coleta continua "não pesquisado".
- Custo zero: IBGE e ANP são fontes públicas, e os arquivos ficam estáticos no artifact.
