#' Simulate outcomes from dibble to make a tibble
#' 
#' Simulates outcomes from all distributions in the dataset to make an "expanded" data
#' set that can be intepreted by ggplot2. This can be used to debug ggdibbler plots, or
#' used to make an uncertainty visualisation for a geom that doesn't exist. If
#' (and only if) you are implementing a ggdibbler version of a ggplot stat
#' extension, you should use dibble_to_tibble instead.
#' 
#' 
#' @importFrom dplyr mutate across all_of
#' @importFrom distributional generate is_distribution
#' @importFrom tibble rowid_to_column
#' @importFrom tidyr unnest_longer
#' @param data Distribution dataset to expand into samples
#' @param times A parameter used to control the number of values sampled from 
#' each distribution.
#' @param seed Set the seed for the layers random draw, allows you to get the
#' same draw from repeated sample_expand calls
#' @param params the params argument for the stat function
#' sample_expand(uncertain_mpg, times=10)
#' @returns A data frame of resampled values from the input distributions
#' @export
sample_expand <- function(data, times=10, seed=NULL){ 
  # Check for at least one distribution vector
  distcols <- get_dist_cols(data)
  if(length(distcols)==0) return(data |> dplyr::mutate(drawID=as.factor(1)))
  
  # set seed if not null
  if(!is.null(seed)) set.seed(seed)
  # Sample from distribution variables
  data_out <- data |>
    tibble::as_tibble()|>
    # get sample and convert to tidy format
    dplyr::mutate(dplyr::across(dplyr::all_of(distcols), ~ distributional::generate(.x, times = times))) |>
    tidyr::unnest_longer(dplyr::all_of(distcols)) 
  
  # are the distributional columns still lists?
  if (!all(sapply(data_out[distcols], rlang::is_atomic)))
    data_out <- data_out |>
    tidyr::unnest_longer(col=dplyr::all_of(distcols), simplify = TRUE)
  
  data_out |>
    # get drawID for grouping later
    tibble::rowid_to_column(var = "drawID") |>
    dplyr::mutate(drawID = as.factor(drawID%%times + 1))
}

#' @keywords internal
# Internal function that fixes the grouping and interacts it with drawID
adjust_grouping <- function(data, discretedists){
  # convert all variables into factors
  factor_data <- data |>
    # make sure all discrete distributions are factors (and)
    dplyr::mutate(dplyr::across(dplyr::all_of(discretedists), as.factor),
                  group = as.factor(group)) 
  # get original group for positioning later
  ogroup <- c("group", discretedists)
  data$ogroup <- as.numeric(interaction(factor_data[,ogroup]))
  
  # get interact group with drawID for actual groups we will use
  intvars <- c(ogroup, "drawID")
  data$group <- as.numeric(interaction(factor_data[,intvars]))
  
  # convert to data frame for weight warning
  as.data.frame(data)
  }


#' @keywords internal
get_dist_cols <- function(data){
  names(data)[sapply(data, distributional::is_distribution)]
}

#' @keywords internal
get_discrete_cols <- function(data){
  a <- names(data)[sapply(data, is_discrete)]
  b <- names(data)[sapply(data, is_mapped_discrete)]
  c(a,b)
}

#' @export
#' @rdname sample_expand
dibble_to_tibble <- function(data, params) {
  # return data if deterministic
  distcols <- get_dist_cols(data)
  if(length(distcols)==0) {
    return(
      data |>
        dplyr::mutate(
          drawID = as.factor(1),
          ogroup = as.numeric(as.factor(group))
        ) |>
        as.data.frame()
    )
  }
  
  # expand data
  data <- sample_expand(data, params$times, params$seed) 
  
  # check for discrete distribution columns for group adjust
  discretecols <- get_discrete_cols(data)
  
  # check for transformed discrete
  
  
  discretedists <- discretecols[which(get_discrete_cols(data)  %in% distcols)]
  if(length(discretedists)==0) discretedists = NULL
  
  # If discrete distribution, then fix grouping
  adjust_grouping(data, discretedists)
}

