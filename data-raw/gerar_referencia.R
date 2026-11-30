# Gera tests/testthat/fixtures/ref_0.14.0.rds a partir do capm 0.14.0
# ORIGINAL (versão do CRAN, antes do fork).
#
# Os resultados de referência precisam vir do pacote original, rodando num
# ambiente onde ele ainda funciona (dplyr < 1.2.0). Por isso este script
# recebe a biblioteca onde o capm 0.14.0 está instalado:
#
#   # 1. instalar o original numa biblioteca separada, com dplyr < 1.2.0
#   remotes::install_version("dplyr", "1.1.4", lib = "lib-original")
#   remotes::install_version("capm", "0.14.0", lib = "lib-original",
#                            repos = "https://cloud.r-project.org")
#   # (ou: git checkout v0.14.0 && R CMD INSTALL -l lib-original .)
#
#   # 2. a partir da raiz do repositório
#   Rscript data-raw/gerar_referencia.R lib-original
#
# Só é preciso rodar de novo ao adicionar casos em helper-cases.R.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 1) stop("uso: Rscript data-raw/gerar_referencia.R <lib-do-capm-0.14.0>")
.libPaths(c(args[1], .libPaths()))

suppressPackageStartupMessages(library(capm))
if (packageVersion("capm") != "0.14.0") {
  stop("A referência precisa ser gerada com o capm 0.14.0 original; encontrado ",
       packageVersion("capm"))
}

pdf(NULL)
source("tests/testthat/helper-cases.R")

ref <- lapply(regression_cases, function(case) {
  normalize_output(suppressWarnings(suppressMessages(case())))
})
attr(ref, "gerado_com") <- list(
  capm = as.character(packageVersion("capm")),
  dplyr = as.character(packageVersion("dplyr")),
  ggplot2 = as.character(packageVersion("ggplot2")),
  R = as.character(getRversion()),
  data = as.character(Sys.Date())
)

dir.create("tests/testthat/fixtures", showWarnings = FALSE, recursive = TRUE)
saveRDS(ref, "tests/testthat/fixtures/ref_0.14.0.rds", version = 2)
message("Referência salva com ", length(ref), " casos.")
