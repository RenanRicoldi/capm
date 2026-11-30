# Testes dos trechos que davam erro no capm 0.14.0 original e, por isso,
# não têm referência gerada pelo pacote do CRAN.

test_that("FreqTab funciona com dplyr >= 1.2 (sem verbos com underscore)", {
  data("dogs", package = "capm", envir = environment())
  tab <- FreqTab(dogs, c("sex", "sterilized"))
  expect_equal(sum(tab$Count), nrow(na.omit(dogs[, c("sex", "sterilized")])))
  expect_equal(names(tab), c("sex", "sterilized", "Count", "Proportion"))
})

test_that("PlotImmigrationFlow roda (usa FreqTab internamente)", {
  data("dogs", package = "capm", envir = environment())
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off(), add = TRUE)
  expect_no_error(
    PlotImmigrationFlow(dogs, "acquisition_city", "Pinhais", n.sources = 3)
  )
})

test_that("CalculatePopChange aceita a saída de CalculateGlobalSens (R >= 4.2)", {
  sol <- iasa_point()
  data("dogs", package = "capm", envir = environment())
  pars <- GetDataIASA(dogs, destination.label = "Pinhais",
                      total.estimate = 50444)$pars
  set.seed(1)
  glob <- CalculateGlobalSens(model.out = sol, ranges = SetRanges(pars = pars),
                              sensv = "n2", all = TRUE)

  t2 <- glob[glob$x == 15, c("q05", "Mean", "q95")]
  t1 <- glob[glob$x == 0, "Mean"]

  razao <- round(t2 / t1, 2)
  expect_equal(
    as.character(CalculatePopChange(glob, variable = "N1", t1 = 0, t2 = 15)),
    paste0("At t2, N1 will be ", razao[2], " (", razao[1], " - ", razao[3],
           ") times N1 at t1.")
  )

  dif <- abs(round(t2 - t1, 2))
  expect_equal(
    CalculatePopChange(glob, variable = "N1", t1 = 0, t2 = 15, ratio = FALSE),
    paste0("A t2, N1 will change by ", dif[2], " (", dif[1], " - ", dif[3],
           "), when compared to t1")
  )
})

test_that("PlotModels rejeita objetos que não são capmModels", {
  expect_error(PlotModels(data.frame(a = 1), variable = "n"),
               "capmModels")
})
