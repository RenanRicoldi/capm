# capm: fork de manutenção

<!-- badges: start -->
[![R-CMD-check](https://github.com/RenanRicoldi/capm/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/RenanRicoldi/capm/actions/workflows/R-CMD-check.yaml)
<!-- badges: end -->

Fork do pacote [`capm`](https://cran.r-project.org/package=capm)
(*Companion Animal Population Management*), de Oswaldo Santos Baquero (USP),
com contribuições de Marcos Amaku e Fernando Ferreira.

O `capm` reúne funções de cálculo de tamanho de amostra, seleção de unidades
amostrais, estimação com desenhos complexos, pirâmides populacionais, fluxo
de imigração, modelos de dinâmica populacional (IASA, SI, TC) e análise de
sensibilidade para o manejo populacional de cães e gatos.

O CRAN arquivou o pacote em 2025-05-01 a pedido do mantenedor. A última
versão publicada (0.14.0, de 2019) não funciona mais com as versões atuais do
R e do dplyr. Este fork corrige isso sem mudar nenhum cálculo.

## Instalação

```r
# install.packages("pak")
pak::pak("RenanRicoldi/capm")
```

ou

```r
# install.packages("remotes")
remotes::install_github("RenanRicoldi/capm")
```

O nome do pacote continua `capm`, então os scripts existentes com
`library(capm)` não precisam mudar.

Para travar a versão num projeto, use [renv](https://rstudio.github.io/renv/):

```r
renv::init()
renv::install("RenanRicoldi/capm")      # ou "RenanRicoldi/capm@<commit>" para fixar uma versão
renv::snapshot()
```

## O que mudou em relação ao 0.14.0

| Problema no 0.14.0 | Onde quebrava | Correção |
|---|---|---|
| `select_()` e `group_by_()` são *defunct* no dplyr ≥ 1.2.0 | `FreqTab`, `PlotImmigrationFlow` | `select(all_of())` e `group_by(across(all_of()))` |
| `if (class(x) == ...)` dá erro no R ≥ 4.2 quando `x` tem mais de uma classe | `CalculatePopChange` com saída de `CalculateGlobalSens` | `inherits()` (também em `PlotModels`, `DesignSurvey`, `CalculateStratifiedSampleSize`, `MapkmlPSU`) |
| `if()` sobre vetor de tamanho 3 | `CalculatePopChange(..., ratio = FALSE)` com saída de `CalculateGlobalSens` | condição usa a média |
| `aes_string()`, `size` em linhas e `..count..` estão *deprecated* no ggplot2 | `PlotModels`, `PlotLocalSens`, `PlotPopPyramid` (avisos) | `aes(.data[[...]])`, `linewidth`, `after_stat(count)` |

Detalhes no [NEWS](NEWS). O histórico do git começa pelas versões publicadas
no CRAN (0.3 a 0.14.0, a partir de [cran/capm](https://github.com/cran/capm)),
então `git diff 44f662f` (commit "version 0.14.0") mostra exatamente o que
o fork alterou.

## Testes e CI

`tests/testthat/` tem dois conjuntos de testes:

- **Regressão** (`test-regressao.R`): 28 casos cobrindo as funções do pacote.
  Os resultados de referência (`fixtures/ref_0.14.0.rds`) foram gerados pelo
  **capm 0.14.0 original** num ambiente em que ele ainda funcionava. Se uma
  mudança no fork ou uma atualização de dependência alterar algum número, o
  teste falha.
- **Correções** (`test-correcoes.R`): os trechos que davam erro no original
  e por isso não têm referência do CRAN.

O workflow [`R-CMD-check`](.github/workflows/R-CMD-check.yaml) roda
`R CMD check` (com os testes) em Linux, macOS e Windows, no R *release*,
*devel* e *oldrel*, sempre com as versões mais novas das dependências do
CRAN:

- a cada push na `main` e em todo pull request;
- **todo dia 1º do mês**, mesmo sem mudanças no código. É isso que avisa
  quando uma atualização de dplyr, ggplot2, sf, survey etc. quebrar algo;
- manualmente, em *Actions → R-CMD-check → Run workflow*.

Quando a execução mensal falha, o workflow abre uma issue com o rótulo
`ci-quebrado` (ou comenta na que já estiver aberta), com o link para o log.
O Dependabot mantém as versões das actions atualizadas.

### Rodar os testes localmente

```r
devtools::test()     # só os testes
devtools::check()    # R CMD check completo
```

### Adicionar um caso de regressão

1. Acrescente o caso em `tests/testthat/helper-cases.R`.
2. Regenere a referência com o capm 0.14.0 original (instruções no topo de
   `data-raw/gerar_referencia.R`).
3. Confira com `git diff` que os casos antigos não mudaram.

Para uma função cujo comportamento original estava errado, escreva o teste em
`test-correcoes.R`, com o valor esperado calculado à parte.

## Licença e créditos

GPL (≥ 2), a mesma do pacote original. Autoria das funções: Oswaldo Santos
Baquero, Marcos Amaku e Fernando Ferreira. Para citar o pacote:
`citation("capm")`.

Referências:

- Baquero OS et al. (2018). Companion animal demography and population
  management in Pinhais, Brazil. *Preventive Veterinary Medicine*.
  doi:10.1016/j.prevetmed.2018.07.006
- Baquero OS et al. (2016). *Preventive Veterinary Medicine*.
  doi:10.1016/j.prevetmed.2015.11.009
