options(priorsense.plot_help_text = FALSE)

eight_schools_example <- example_powerscale_model("eight_schools")

ps <- powerscale_sequence(eight_schools_example$draws, length = 3)

test_that("diagnostic plots give no errors", {
  expect_error(
    powerscale_plot_ecdf(
      ps,
      variable = c("mu", "tau")
    ),
    NA
  )
  expect_error(
    powerscale_plot_dens(
      x = ps,
      variable = c("mu", "tau")
    ),
    NA
  )
  expect_error(
    powerscale_plot_quantities(
      ps,
      variable = c("mu", "tau")
    ),
    NA
  )
})

test_that("plots contain expected data", {
  psq <- powerscale_plot_quantities(
    ps,
    variable = c("mu"),
    quantity = c("quantile", "mean"),
    quantity_args = list(probs = c(0.1, 0.9))
  )
  expect_equal(
    colnames(psq$data),
    c(
      "variable",
      ".powerscale_alpha",
      "pareto_k_threshold",
      "pareto_k",
      "component",
      "quantity",
      "value",
      "id",
      "pareto_k_value"
    )
  )

  expect_equal(
    unique(psq$data$quantity),
    c("q10", "q90", "mean", "cjs_dist")
  )
})


test_that("pagination of plots works as expected", {
  expect_length(
    powerscale_plot_quantities(
      ps,
      variables_per_page = 1
    ),
    18
  )

  expect_length(
    powerscale_plot_quantities(
      ps,
      variables_per_page = 2
    ),
    9
  )

  expect_length(
    powerscale_plot_quantities(
      ps,
      variables_per_page = Inf
    ),
    1
  )
})

prior_layers <- function(p) {
  which(vapply(
    p$layers,
    function(layer) "thickness" %in% names(layer$mapping),
    logical(1)
  ))
}

prior_panels <- function(p) {
  built <- ggplot2::ggplot_build(p)
  layer_data <- built$data[[prior_layers(p)]]
  panels <- built$layout$layout
  panels[panels$PANEL %in% unique(layer_data$PANEL), c("component", "variable")]
}

eight_schools_priors <- data.frame(
  variable = c("mu", "tau"),
  prior = c("normal(0, 5)", "normal(0, 5)")
)

test_that("powerscale_plot_dens draws the prior in every panel", {
  p <- powerscale_plot_dens(
    ps,
    variable = c("mu", "tau"),
    prior = eight_schools_priors
  )
  expect_length(prior_layers(p), 1)
  expect_equal(nrow(prior_panels(p)), 4)
})

test_that("prior does not change the x-axis limits", {
  with_prior <- ggplot2::ggplot_build(
    powerscale_plot_dens(
      ps,
      variable = c("mu", "tau"),
      prior = eight_schools_priors
    )
  )
  without_prior <- ggplot2::ggplot_build(
    powerscale_plot_dens(ps, variable = c("mu", "tau"))
  )
  x_ranges <- function(built) {
    lapply(built$layout$panel_params, function(pp) pp$x.range)
  }
  expect_equal(x_ranges(with_prior), x_ranges(without_prior))
})

test_that("prior for an unknown variable gives an error", {
  expect_error(
    powerscale_plot_dens(
      ps,
      variable = c("mu", "tau"),
      prior = data.frame(variable = "sigam", prior = "normal(0, 1)")
    ),
    "sigam"
  )
})

test_that("flat priors are skipped with a warning", {
  flat <- data.frame(
    variable = c("mu", "tau"),
    prior = c("normal(0, 5)", "")
  )
  expect_warning(
    p <- powerscale_plot_dens(ps, variable = c("mu", "tau"), prior = flat),
    "tau"
  )
  expect_equal(unique(prior_panels(p)$variable), "mu")
})

test_that("a misspelled prior distribution gives a clear error", {
  expect_error(
    powerscale_plot_dens(
      ps,
      variable = c("mu", "tau"),
      prior = data.frame(variable = "mu", prior = "nromal(0, 5)")
    ),
    "could not be read: nromal(0, 5)",
    fixed = TRUE
  )
})

test_that("discrete priors are skipped with one warning", {
  discrete <- data.frame(
    variable = c("mu", "tau"),
    prior = c("poisson(3)", "normal(0, 5)")
  )
  expect_warning(
    p <- powerscale_plot_dens(ps, variable = c("mu", "tau"), prior = discrete),
    "discrete or invalid prior: mu"
  )
  expect_equal(unique(prior_panels(p)$variable), "tau")
})

test_that("distributional priors give the same plot as strings", {
  from_dist <- data.frame(variable = c("mu", "tau"))
  from_dist$prior <- distributional::dist_normal(0, 5)
  p_string <- powerscale_plot_dens(
    ps,
    variable = c("mu", "tau"),
    prior = eight_schools_priors
  )
  p_dist <- powerscale_plot_dens(
    ps,
    variable = c("mu", "tau"),
    prior = from_dist
  )
  expect_equal(
    ggplot2::layer_data(p_dist, prior_layers(p_dist)),
    ggplot2::layer_data(p_string, prior_layers(p_string))
  )
})

test_that("prior is passed through the default method", {
  p <- powerscale_plot_dens(
    eight_schools_example$draws,
    variable = c("mu", "tau"),
    prior = eight_schools_priors
  )
  expect_equal(nrow(prior_panels(p)), 4)
})

test_that("plots without prior have no prior layer", {
  p <- powerscale_plot_dens(ps, variable = c("mu", "tau"))
  expect_length(prior_layers(p), 0)
})


#' @srrstats {EA6.1} vdiffr used for all types of plots
ps_normal <- powerscale_sequence(example_powerscale_model()$draws)

vdiffr::expect_doppelganger(
  "Normal model density plot",
  powerscale_plot_dens(ps_normal)
)


vdiffr::expect_doppelganger(
  "Normal model ecdf plot",
  powerscale_plot_ecdf(ps_normal)
)

vdiffr::expect_doppelganger(
  "Normal model quantities plot",
  powerscale_plot_quantities(ps_normal)
)
