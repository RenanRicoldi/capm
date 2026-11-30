# Compara os resultados da versão atual com os do capm 0.14.0 original.
# Veja helper-cases.R e data-raw/gerar_referencia.R.

ref <- readRDS(test_path("fixtures", "ref_0.14.0.rds"))

test_that("todos os casos têm referência", {
  expect_setequal(names(regression_cases), names(ref))
})

for (case_name in names(regression_cases)) {
  test_that(paste("resultado igual ao capm 0.14.0:", case_name), {
    grDevices::pdf(NULL)
    on.exit(grDevices::dev.off(), add = TRUE)
    atual <- normalize_output(regression_cases[[case_name]]())
    expect_equal(atual, ref[[case_name]], tolerance = 1e-8,
                 ignore_attr = TRUE)
  })
}
