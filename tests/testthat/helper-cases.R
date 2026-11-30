# Compara um resultado com a referência.
#   - textos, fatores e lógicos: idênticos;
#   - números: diferença máxima <= rel * (maior valor absoluto da referência).
# A tolerância relativa à escala do objeto absorve ruído numérico de
# integradores e diferenças finitas (deSolve/FME), que muda na 7ª-8ª casa
# entre versões, mas acusa qualquer mudança real de cálculo.
expect_same_result <- function(atual, ref, rel = 1e-6) {
  pick <- function(x, classes) {
    out <- rapply(list(x), function(v) v, classes = classes, how = "unlist")
    if (is.null(out)) vector() else out
  }
  num_classes <- c("numeric", "integer", "double")
  chr_classes <- c("character", "logical", "factor")

  testthat::expect_identical(pick(atual, chr_classes), pick(ref, chr_classes))

  na <- as.numeric(pick(atual, num_classes))
  nr <- as.numeric(pick(ref, num_classes))
  names(na) <- names(pick(atual, num_classes))
  names(nr) <- names(pick(ref, num_classes))
  testthat::expect_identical(names(na), names(nr))
  testthat::expect_identical(is.na(na), is.na(nr))
  ok <- !is.na(nr)
  escala <- max(abs(nr[ok]), 1)
  dif <- if (any(ok)) max(abs(na[ok] - nr[ok])) else 0
  testthat::expect_lte(dif, rel * escala,
                       label = sprintf("diferença máxima (%g)", dif),
                       expected.label = sprintf("tolerância (%g)", rel * escala))
}

# Casos de regressão do capm.
#
# Cada caso é uma função sem argumentos que roda código do capm e devolve um
# valor. O mesmo arquivo é usado em dois lugares:
#   - data-raw/gerar_referencia.R roda os casos com o capm 0.14.0 ORIGINAL
#     (CRAN) e salva os resultados em tests/testthat/fixtures/ref_0.14.0.rds;
#   - tests/testthat/test-regressao.R roda os casos com a versão atual do
#     pacote e compara com a referência.
# Assim, qualquer mudança no fork que altere um resultado numérico faz o CI
# falhar.
#
# Ao adicionar um caso aqui, regenere a referência (veja data-raw/).

# Converte saídas em estruturas simples e comparáveis entre versões de
# dplyr/tibble/ggplot2.
normalize_output <- function(x) {
  # Funções (ex.: o modelo guardado em objetos capmModels) não são comparadas:
  # carregam srcref e ambientes que variam conforme a instalação.
  if (is.function(x) || is.environment(x)) return(NULL)
  if (inherits(x, "ggplot")) {
    layers <- ggplot2::ggplot_build(x)$data
    return(lapply(layers, function(d) {
      cols <- intersect(c("x", "y", "xmin", "xmax", "ymin", "ymax"), names(d))
      normalize_output(as.data.frame(d)[, cols, drop = FALSE])
    }))
  }
  if (is.data.frame(x)) {
    x <- as.data.frame(x, stringsAsFactors = FALSE)
    x[] <- lapply(x, function(col) {
      if (is.factor(col)) return(as.character(col))
      if (is.numeric(col)) return(as.numeric(col))
      col
    })
    rownames(x) <- NULL
    return(x)
  }
  if (is.list(x)) return(lapply(unclass(x), normalize_output))
  if (is.factor(x)) return(as.character(x))
  if (is.numeric(x)) return(as.numeric(x))
  unclass(x)
}

iasa_point <- function() {
  data("dogs", package = "capm", envir = environment())
  dogs_iasa <- GetDataIASA(dogs, destination.label = "Pinhais",
                           total.estimate = 50444)
  SolveIASA(pars = dogs_iasa$pars, init = dogs_iasa$init, time = 0:15,
            alpha.owned = TRUE, method = "rk4")
}

regression_cases <- list(

  # ---- Tabelas de frequência -------------------------------------------
  freqtab_1var = function() {
    data("dogs", package = "capm", envir = environment())
    FreqTab(dogs, "sex")
  },
  freqtab_2var = function() {
    data("dogs", package = "capm", envir = environment())
    FreqTab(dogs, c("sex", "sterilized"))
  },
  freqtab_indices_com_na = function() {
    data("dogs", package = "capm", envir = environment())
    FreqTab(dogs, c(2, 3), use.na = TRUE)
  },
  freqtab_crescente = function() {
    data("dogs", package = "capm", envir = environment())
    FreqTab(dogs, "sex", decreasing = FALSE)
  },
  freqtab_vetor = function() {
    data("dogs", package = "capm", envir = environment())
    FreqTab(dogs$sex)
  },

  # ---- Tamanho de amostra ----------------------------------------------
  amostra_simples_piloto = function() {
    set.seed(1)
    CalculateSimpleSampleSize(x = rpois(50, 0.8), N = 10000,
                              conf.level = 0.95, error = 0.1)
  },
  amostra_simples_variancia = function() {
    CalculateSimpleSampleSize(x = 1.2, N = 10000, conf.level = 0.95,
                              error = 0.1)
  },
  amostra_estratificada_piloto = function() {
    set.seed(1)
    strata <- rep(c("rural", "urban"), c(100, 9900))
    pilot <- data.frame(c(rpois(5, 1.3), rpois(45, 0.8)),
                        rep(c("rural", "urban"), c(5, 45)))
    CalculateStratifiedSampleSize(strata, pilot)
  },
  amostra_estratificada_matriz = function() {
    str_n <- c(rural = 100, urban = 9900)
    str_mean <- c(rural = 1.4, urban = 0.98)
    str_var <- c(rural = 1.48, urban = 1.02)
    CalculateStratifiedSampleSize(cbind(str_n, str_mean, str_var))
  },

  # ---- Seleção de unidades amostrais -----------------------------------
  sample_pps = function() {
    data("psu_ssu", package = "capm", envir = environment())
    set.seed(1)
    SamplePPS(psu.ssu = psu_ssu, psu = 10, write = FALSE)
  },
  sample_sistematica_2_estagios = function() {
    data("psu_ssu", package = "capm", envir = environment())
    set.seed(1)
    selected_psu <- SamplePPS(psu.ssu = psu_ssu, psu = 10, write = FALSE)
    SampleSystematic(selected_psu, 5, write = FALSE)
  },
  sample_sistematica_simples = function() {
    set.seed(1)
    SampleSystematic(su = 5, N = 100)
  },
  sample_sistematica_estratificada = function() {
    set.seed(1)
    SampleSystematic(su = c("urban" = 50, "rural" = 10),
                     N = c("urban" = 4000, "rural" = 150))
  },

  # ---- Estimação (survey) ----------------------------------------------
  survey_conglomerado_calibrado = function() {
    data("cluster_sample", package = "capm", envir = environment())
    data("psu_ssu", package = "capm", envir = environment())
    cs <- cluster_sample[, c("interview_id", "census_tract_id",
                             "number_of_persons", "number_of_dogs",
                             "number_of_cats")]
    design <- DesignSurvey(na.omit(cs), psu.ssu = psu_ssu,
                           psu.col = "census_tract_id",
                           ssu.col = "interview_id",
                           cal.col = "number_of_persons", cal.N = 129445)
    SummarySurvey(design, c("total", "total", "total"))
  },
  survey_simples = function() {
    data("cluster_sample", package = "capm", envir = environment())
    data("psu_ssu", package = "capm", envir = environment())
    cs <- cluster_sample[, c("number_of_persons", "number_of_dogs",
                             "number_of_cats")]
    design <- DesignSurvey(na.omit(cs), N = sum(psu_ssu$hh), cal.N = 129445)
    SummarySurvey(design, c("total", "total", "total"))
  },
  survey_estratificado = function() {
    data("cluster_sample", package = "capm", envir = environment())
    data("psu_ssu", package = "capm", envir = environment())
    cs <- cluster_sample[, c("number_of_persons", "number_of_dogs",
                             "number_of_cats")]
    cs <- na.omit(cs)
    set.seed(1)
    cs$strat <- sample(c("urban", "rural"), nrow(cs), prob = c(.95, .05),
                       replace = TRUE)
    cs$strat_size <- round(sum(psu_ssu$hh) * .95)
    cs$strat_size[cs$strat == "rural"] <- round(sum(psu_ssu$hh) * .05)
    design <- DesignSurvey(cs, N = "strat_size", strata = "strat",
                           cal.N = 129445)
    SummarySurvey(design, c("total", "total", "total"))
  },

  # ---- Modelos de dinâmica populacional --------------------------------
  get_data_iasa = function() {
    data("dogs", package = "capm", envir = environment())
    GetDataIASA(dogs, destination.label = "Pinhais", total.estimate = 50444)
  },
  solve_iasa = function() iasa_point(),
  solve_si = function() {
    SolveSI(pars = c(b = 0.245, d = 0.101, k = 98050, s = 0.048),
            init = c(n = 89137, q = 0.198), time = 0:15, dd = "b",
            im = 100, method = "rk4")
  },
  solve_si_range = function() {
    SolveSI(pars = c(b = 0.245, d = 0.101, k = 98050, s = 0.048),
            init = c(n = 89137, q = 0.198), time = 0:15, dd = "b",
            im = 100, s.range = seq(0, .4, l = 10), method = "rk4")
  },
  solve_tc = function() {
    SolveTC(pars = c(d = 1 / 6, f = 0.5, s = 0.2, z = 0.2, r = 0.8),
            init = c(n = 950, g = 50), time = 0:10, method = "rk4")
  },
  pop_change_razao = function() {
    CalculatePopChange(iasa_point(), variable = "N1", t2 = 15, t1 = 0)
  },
  pop_change_diferenca = function() {
    CalculatePopChange(iasa_point(), variable = "N1", t2 = 15, t1 = 0,
                       ratio = FALSE)
  },
  pop_change_um_tempo = function() {
    CalculatePopChange(iasa_point(), variable = "N1", t2 = 15)
  },

  # ---- Sensibilidade ---------------------------------------------------
  sens_local = function() {
    CalculateLocalSens(model.out = iasa_point(), sensv = "n2")
  },
  sens_global_combinada = function() {
    sol <- iasa_point()
    data("dogs", package = "capm", envir = environment())
    pars <- GetDataIASA(dogs, destination.label = "Pinhais",
                        total.estimate = 50444)$pars
    set.seed(1)
    CalculateGlobalSens(model.out = sol, ranges = SetRanges(pars = pars),
                        sensv = "n2", all = TRUE)
  },

  # ---- Dados por trás dos gráficos -------------------------------------
  plot_piramide = function() {
    data("dogs", package = "capm", envir = environment())
    PlotPopPyramid(dogs, age.col = "age", sex.col = "sex",
                   str.col = "sterilized")
  },
  plot_models_iasa = function() {
    PlotModels(iasa_point(), variable = "N1")
  }
)
