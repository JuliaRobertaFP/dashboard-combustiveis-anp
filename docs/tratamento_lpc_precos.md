# Consolidação do LPC e tabelas de preço — tratamento, resultados e pendências

**Situação:** APROVADO em 03/12/2026 (D17–D20). As pendências da seção 6 foram decididas; ver "Resolução" no fim.
**Base:** especificação v2.1, decisões D04, D06, D08 e D13.
**Scripts:**
- `scripts/16_investigar_lpc_qualidade.sql`: investigação, somente leitura.
- `scripts/17_consolidar_lpc_precos.sql`: consolidação e tabelas.
- `scripts/18_validar_tabelas_preco.sql`: validações.

## 1. Investigação: linhas em branco e duplicadas

### 1.1 As 1.477 linhas em branco
- **Onde:** todas em `mensal/2023/precos-diesel-gnv-01.csv` (jan/2023), da linha 21.963 à 23.439, ou seja, as 1.477 últimas linhas do arquivo.
- **O que são:** as 16 colunas estão vazias; a linha tem só os separadores `;;;;;;;;;;;;;;;`. Não há posto, produto, data nem preço.
- **Causa provável:** sobras de formatação da exportação do arquivo (linhas vazias de planilha incluídas no CSV). Elas aparecem só no fim do arquivo, depois do último registro.
- **Regra T1:** não são registros, então não são carregadas na base. Ficam registradas em `qualidade/lpc_linhas_vazias.csv` (arquivo, quantidade, intervalo de linhas). O arquivo original não foi alterado.

### 1.2 As 16 duplicadas
Correção: as duplicadas **não estão em jan/2023**. A soma anterior dos dois problemas dava essa impressão.

| Arquivo | Postos | Datas | Cópias excedentes |
|---|---|---|---|
| `mensal/2024/precos-gasolina-etanol-06.csv` | Barra Mansa/RJ (CNPJ 03.328.588/0001-03) e Brusque/SC (03.796.423/0001-58) | 10/06/2024 e 12/06/2024 | 8 |
| `mensal/2024/precos-diesel-gnv-06.csv` | Barra Mansa/RJ, só GNV | 10/06/2024 e 12/06/2024 | 2 (GNV, fora do escopo) |
| `mensal/2026/02-cados-abertos-preco-gasolina-etanol.csv` | Santa Maria/RS (07.663.077/0001-90) | 16/02/2026 e 18/02/2026 | 4 |
| `mensal/2026/02-dados-abertos-precos-diesel-gnv.csv` | Santa Maria/RS | 16/02/2026 e 18/02/2026 | 2 |

- **Padrão:** a mesma coleta (posto, produto, data, preço) aparece duas vezes, em linhas consecutivas ou quase, nas mesmas datas, enquanto as outras coletas do mês desse posto aparecem uma vez só.
- **Causa provável:** lançamento duplicado da mesma coleta no arquivo publicado. Não há cópia da mesma linha entre arquivos diferentes.
- **Regra T4:** aplica a regra já aprovada na especificação ("remover duplicidades exatas") **sem apagar nada**:
  - a 1ª ocorrência entra no cálculo;
  - as cópias idênticas excedentes ficam na base com `incluido_no_calculo = "nao: copia identica..."`;
  - todas estão em `qualidade/lpc_duplicadas_exatas.csv`, com arquivo e linha.
  - No escopo dos 5 produtos são 14 cópias excedentes. As outras 2 são de GNV, que não é carregado.

### 1.3 Achado relacionado: o mesmo posto com dois preços no mesmo dia
- **Caso:** Taubaté/SP (CNPJ 00.008.226/0001-39), em 10 e 12/06/2024. Gasolina comum aparece a R$ 5,48 e a R$ 5,65; a aditivada, a R$ 5,59 e a R$ 5,77. São 8 registros, nas mesmas datas das duplicadas acima.
- **Interpretação:** não são cópias idênticas e não há base para escolher um dos dois preços.
- **Regra T6:** mantidos no cálculo, sinalizados e registrados em `qualidade/lpc_conflitos_mesmo_posto_dia.csv`. O impacto é desprezível: 8 em 4,38 milhões de registros.

## 2. Regras de tratamento aplicadas

| Regra | O que faz | Registros |
|---|---|---:|
| — | Linhas lidas (95 arquivos, sem cabeçalho) | 4.704.689 |
| T1 | Linhas totalmente vazias: não são registros (log) | −1.477 |
| T2 | Coleta fora de 01/10/2021–31/10/2026 (jul–set/2021 do `ca-2021-02`): não carregadas | −230.203 |
| T3 | GNV (D06): não carregado | −91.829 |
| — | **Base consolidada** (`lpc_registros.parquet`, todos os registros com flags) | **4.381.180** |
| T4 | Cópia idêntica excedente: fica na base, fora do cálculo | 14 |
| T5 | Preço nulo, não numérico ou ≤ 0; unidade ≠ R$/litro; UF sem código IBGE: fora do cálculo | 0 (regra codificada, nenhum caso) |
| T6 | Mesmo posto, produto e dia com preços diferentes: só alerta | 8 |
| T7 | Preço atípico (< 0,5× ou > 2× a mediana de UF, mês e produto): só alerta | 1 (Diesel S500 a R$ 3,14, São Paulo/SP, 26/09/2022; mediana R$ 6,79) |
| — | **Registros válidos usados no cálculo** | **4.381.166** |

Normalizações:
- CNPJ só com dígitos (`cnpj_normalizado`); um posto é identificado pelo CNPJ.
- UF e município em maiúsculas e sem espaços nas pontas. Nenhum município tem grafia variante.
- Data dd/mm/aaaa convertida para data.
- Preço com vírgula convertido para número.
- Produtos rotulados como: Gasolina comum (GASOLINA), Gasolina aditivada, Etanol hidratado (ETANOL), Diesel S500 (DIESEL) e Diesel S10.

Verificações de origem, todas sem ocorrência:
- data inválida;
- data fora do mês do arquivo mensal;
- preço inválido;
- registro sem CNPJ, município ou UF;
- unidade diferente de R$/litro nos 5 produtos.

## 3. Método de cálculo

- **Preço médio:** média simples dos registros válidos do período, **por produto** (nunca entre produtos), sem ponderação por volume. Postos com mais coletas no período pesam mais, como define a especificação ("média simples dos registros válidos").
- **Postos:** número de CNPJs distintos. **Municípios:** pares UF + município distintos.
- **Variação semestral com municípios comuns:**
  - Para o produto P, o semestre S e o semestre anterior S−1, os municípios comuns são os que têm ao menos um registro válido de P nos dois semestres, dentro da abrangência (Brasil ou a UF).
  - Fórmula: variação = (média simples dos registros de S nos municípios comuns ÷ média simples dos registros de S−1 nos mesmos municípios) − 1.
  - Só entre semestres completos consecutivos. 2S2021, 1S2022 e 2S2026 aparecem como "Variação não comparável".
  - As tabelas mostram também o número de municípios comuns e os dois preços médios usados.
- **Cobertura:**
  - A grade é completa: 61 meses × 27 UFs × 5 produtos.
  - Combinação sem coleta: aparece como "Sem coleta no mês", sem preço e nunca com zero.
  - **Alerta "Cobertura reduzida"** quando os postos ou os municípios do mês ficam abaixo de **90%** da mediana mensal da mesma combinação (UF × produto, ou Brasil × produto) no período. Nenhum período é ocultado (ver pendência 1).

## 4. Tabelas geradas

| Arquivo | Granularidade | Registros | Período |
|---|---|---:|---|
| `lpc_registros.parquet` | registro de coleta, com flags e origem (arquivo e linha) | 4.381.180 | 01/10/2021–31/10/2026 |
| `preco_mensal_municipio.csv` | mês × município × produto | 121.265 | 2021-10 a 2026-10 |
| `preco_mensal_uf.csv` | mês × UF × produto | 8.226 | 2021-10 a 2026-10 |
| `preco_mensal_brasil.csv` | mês × produto | 305 | 2021-10 a 2026-10 |
| `preco_semestral_municipio.csv` | semestre × município × produto | 23.342 | 2S2021 a 2S2026 |
| `preco_semestral_uf.csv` | semestre × UF × produto, com variação por municípios comuns | 1.484 | 2S2021 a 2S2026 |
| `preco_semestral_brasil.csv` | semestre × produto, com variação por municípios comuns | 55 | 2S2021 a 2S2026 |
| `cobertura_mensal_uf.csv` | mês × UF × produto (grade completa) | 8.235 | 2021-10 a 2026-10 |
| `cobertura_mensal_brasil.csv` | mês × produto | 305 | 2021-10 a 2026-10 |
| `qualidade/lpc_log_tratamento.csv` | contagem por etapa e regra | 13 | — |
| `qualidade/lpc_linhas_vazias.csv`, `lpc_duplicadas_exatas.csv`, `lpc_conflitos_mesmo_posto_dia.csv`, `lpc_precos_atipicos.csv` | logs por caso | 1 / 28 / 8 / 1 | — |
| `qualidade/validacoes_preco.csv` | verificações P01–P32 | 32 | — |

Notas sobre as contagens:
- `preco_mensal_uf` tem 8.226 linhas e não 8.235, porque 9 combinações não tiveram coleta (AP Diesel S500: 7 meses; AP Etanol: 1; SE Diesel S500: 1).
- `preco_semestral_uf` tem 1.484 linhas e não 1.485, porque o AP não teve Diesel S500 em um semestre inteiro.
- 466 municípios distintos aparecem no período.

## 5. Problemas e limitações

1. **Cobertura variável:**
   - O número de municípios (gasolina comum, Brasil) varia de 200 (out/2022) a 461.
   - Desde jul/2024 a amostra fica estruturalmente menor: 351–417 municípios, contra cerca de 460 em 2023.
   - A variação com municípios comuns neutraliza o efeito de composição na variação semestral, mas o **nível** do preço médio de cada semestre continua refletindo a amostra do período.
2. **UFs com poucos municípios:**
   - Em 91 das 1.080 variações por UF há só 1 município comum, e em 228 há de 2 a 4.
   - O DF sempre tem 1 município (Brasília). O AP tem 1 ou 2 em vários semestres.
   - A variação é calculada e mostra a quantidade de municípios comuns, mas não há regra de aviso (ver pendência 2).
3. **Diesel S500 em queda estrutural de oferta:** o número de postos que vendem S500 cai ao longo do período. Por isso há alertas de cobertura em meses como jun e jul/2025, nov/2025 e jan/2026, que indicam mudança de mercado e não falha da pesquisa.
4. **Correspondência DIESEL = S500:** segue a nota técnica do LPC e a classificação já registrada. O arquivo não traz o teor de enxofre na linha.
5. **Causas inferidas:** as linhas em branco, as duplicadas e o conflito de Taubaté são explicados a partir dos dados. Não há confirmação documental da ANP.
6. **Preço atípico:** o registro de R$ 3,14 (Diesel S500, São Paulo/SP, 26/09/2022) entrou no cálculo. O efeito na média mensal de SP é desprezível, mas o caso fica para sua decisão (ver pendência 3).

## 6. Pendências para aprovação (nenhuma aplicada como decisão definitiva)

1. **Limite do alerta de cobertura (90% da mediana):**
   - Gerei as tabelas com 90%, porque é o limite que reproduz os três períodos da auditoria: out–dez/2022, jul–dez/2024 e ago–out/2025. Também marca jan/2023, com 364 municípios.
   - Com 80%, ficavam de fora jul–dez/2024 e out/2025.
   - No Brasil, com qualquer produto, os meses alertados são: 2022-10 a 2023-01, 2024-07 a 2024-12, 2025-06 a 2025-11 e 2026-01.
2. **Aviso de baixa comparabilidade por UF:** proposta de mostrar aviso quando a variação de uma UF se baseia em menos de 3 municípios comuns. Sem ocultar o valor.
3. **Preço atípico:** manter só como alerta (situação atual) ou tirar do cálculo os registros abaixo de 0,5× ou acima de 2× a mediana de UF, mês e produto. Hoje isso afetaria 1 registro.

## Resolução das pendências (03/12/2026)
1. **Cobertura 90%:** aprovado (D17).
   - A mediana de referência é calculada separadamente por UF e produto, sobre os meses com coleta. Ajuste aplicado na aprovação: antes, os meses sem coleta entravam na mediana como zero; isso afetava só AP Diesel S500, AP Etanol e SE Diesel S500.
   - O alerta só sinaliza.
   - Resultado: 3.030 de 8.235 combinações mês × UF × produto têm "Cobertura reduzida", e 9 estão "Sem coleta no mês".
2. **Menos de 3 municípios comuns:** aprovado (D18). A coluna `aviso_comparabilidade` está preenchida em 168 das 1.080 variações por UF calculadas. Nenhuma variação Brasil recebeu o aviso.
3. **Preço atípico:** fica no cálculo, apenas sinalizado (D19). O registro de R$ 3,14 foi mantido.

Validações após o ajuste: P01–P36, com 30 OK e 6 informativas.