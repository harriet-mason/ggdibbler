# Case Study: Pacific Dataviz Challenge

``` r

library(httr2)
library(distributional)
library(ggdibbler)
library(tidyverse)
library(patchwork)
```

## Getting the data

I am using the [rainfall
anomalies](https://stats.pacificdata.org/vis?lc=en&df%5Bds%5D=SPC2&df%5Bid%5D=DF_CLIMATE_CHANGE&df%5Bag%5D=SPC&df%5Bvs%5D=1.0&av=true&dq=A.RAIN_ANOM.&pd=,&to%5BTIME_PERIOD%5D=false)
data from the official [Pacific Data Viz Challenge
datasets](https://pacificdatavizchallenge.org/#official-datasets--theme).

There are 13 climate indicators so we are going to filter for
`RAIN_ANOM` and also retain only relevant columns.

``` r

rainfall_data_complete <- read_csv("data/rainfall-anomalies-unfiltered.csv")
  
rainfall <- rainfall_data_complete %>%
filter(CLIMATE_CHANGE_INDICATORS == "RAIN_ANOM") %>%
select(code = GEO_PICT,
       country = `Pacific Island Countries and territories`,
       year = TIME_PERIOD,
       anomaly = OBS_VALUE,
       se = ERROR_VAL)

glimpse(rainfall)
#> Rows: 1,034
#> Columns: 5
#> $ code    <chr> "TK", "TK", "TK", "TK", "TK", "TK", "TK", "TK", "TK", "TK", "T…
#> $ country <chr> "Tokelau", "Tokelau", "Tokelau", "Tokelau", "Tokelau", "Tokela…
#> $ year    <dbl> 1979, 1980, 1981, 1982, 1983, 1984, 1985, 1986, 1987, 1988, 19…
#> $ anomaly <dbl> -14.2, -8.3, 6.1, -5.5, 14.7, 0.6, -6.8, 1.7, 35.4, -6.3, -9.9…
#> $ se      <dbl> 0.7, 0.8, 1.3, 1.1, 1.5, 0.9, 1.0, 1.2, 0.7, 0.8, 0.8, 1.6, 0.…
```

## Turning the estimate and SE into a distribution

``` r

set.seed(1343)
```

``` r

samoa <- rainfall |>
  filter(country == "American Samoa") %>%
  mutate(anomaly_dist = dist_normal(anomaly, se))
```

``` r

# Bars
p1 <- ggplot(samoa, aes(year, anomaly)) +
  geom_col() +
  ggtitle("ggplot2") + 
  theme_minimal()

p2 <- ggplot(samoa, aes(year, anomaly_dist)) +
  geom_col_sample() +
  ggtitle("ggdibbler") +
  theme_minimal()

p1 + p2
```

![](B_pacificvis_files/figure-html/unnamed-chunk-6-1.png)

Now as a line chart with a zero reference line (I think lines are easier
to read than the split bars above, and the “uncertainty” is easier to
see in the years where the line crosses zero)

``` r

theme_access <- theme_minimal(base_size = 16) +
  theme(plot.title.position = "plot",
        panel.grid.minor = element_blank(),
        axis.text  = element_text(size = 14),             
        axis.title = element_text(size = 15),             
        plot.title = element_text(size = 17))             

rainfall_dist <- rainfall |>
  mutate(anomaly_dist = dist_normal(anomaly, se))
```

``` r

samoa_dist <- rainfall_dist |>
  filter(country == "American Samoa")

p_line1 <- ggplot(samoa_dist, aes(x = year, y = anomaly)) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  geom_line() +
  labs(title = "ggplot2", x = NULL, y = "Rainfall anomaly (mm)") +
  theme_access 

p_line2 <- ggplot(samoa_dist, aes(x = year, y = anomaly_dist)) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  geom_line_sample(alpha = 0.2, times = 20) +
  labs(title = "ggdibbler", x = NULL, y = "Rainfall anomaly (mm)") +
  theme_access

# (p_line1 + p_line2) & coord_cartesian(ylim = c(-27, 25))

p_line1 + p_line2
```

![](B_pacificvis_files/figure-html/unnamed-chunk-8-1.png)

The plots above show `ggdibbler` helps visualise uncertainty data, but
we want to understand when the uncertainty matters.

I am going to anlayse the rainfall in 2025. I am considering countries
within 5mm of normal because they could be the close calls.

``` r

rain_2025 <- rainfall %>%
  filter(year == 2025, abs(anomaly) < 5) %>%   # keeps anomalies between −5 and +5 mm
  mutate(anomaly_dist = dist_normal(anomaly, se),
         country = fct_reorder(country, anomaly))

wet_dry <- scale_colour_manual(
  values = c(`TRUE` = "#2a4291", `FALSE` = "#de7518"),
  labels = c(`TRUE` = "Wetter", `FALSE` = "Drier"),
  name = NULL)

p1 <- ggplot(rain_2025, aes(x = anomaly, y = country)) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_point(aes(colour = anomaly > 0), size = 3) +
  geom_text(aes(x = 6, label = sprintf("SE = %.1f mm", se)),
            hjust = 1, size = 3.5, colour = "grey30") +
  wet_dry +
  labs(title = "ggplot2", x = NULL, y = NULL) +
  theme_minimal(base_size = 13)

p2 <- ggplot(rain_2025, aes(x = anomaly_dist, y = country)) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_point_sample(aes(colour = after_stat(x > 0)),
                    times = 100, alpha = 0.3, size = 3) +
  wet_dry +
  guides(colour = guide_legend(override.aes = list(alpha = 1))) +
  labs(title = "ggdibbler",
       x = "Rainfall anomaly (mm)", y = NULL) +
  theme_minimal(base_size = 13)

(p1 / p2) +
  plot_layout(guides = "collect") &
  coord_cartesian(xlim = c(-6, 6)) &
  theme(legend.position = "bottom")
```

![](B_pacificvis_files/figure-html/unnamed-chunk-9-1.png)

For Vanuatu and Fiji, the estimate is within about one standard error of
zero. The `ggplot2` plot shows a single dot for each country, so Fiji
looks wetter and Vanuatu looks drier in 2025. `ggdibbler` treats each
country’s estimate and its standard error as a distribution of possible
values, draws 100 values from it, and plots all those observations. And
Fiji and Vanuatu end up with dots on both sides of the line, so their
2025 rainfall could plausibly have gone either way.

Extrapolating to all countries, drawing 100 values from the anomaly
distribution:

[(cool tutorial by Tanya that helped me plot the arrows
btw)](https://github.com/tashapiro/tutorial-workshops)

``` r

rain_2025 <- rainfall_dist |>
  filter(year == 2025) |>
  mutate(country = fct_reorder(country, anomaly))

text_annotations <- list(
  annotate("text", x = -44, y = 16,
           label = "Close to 0: this is\nwhere visualising\nuncertainty matters",
           hjust = 0, size = 3.8, colour = "grey20"),
  annotate("curve", x = -26, y = 14.6, xend = 0.3, yend = 12.2,   # to Fiji
           curvature = 0.25, arrow = arrow(length = unit(2, "mm"))),
  annotate("curve", x = -26, y = 14.6, xend = -1.3, yend = 11,    # to Vanuatu
           curvature = 0.25, arrow = arrow(length = unit(2, "mm")))
)

p_dot1 <- ggplot(rain_2025, aes(x = anomaly, y = country)) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_point(size = 2) +
  text_annotations + 
  labs(title = "ggplot2: one estimate per country",
       x = "Rainfall anomaly (mm)", y = NULL) +
  theme_access

p_dot2 <- ggplot(rain_2025, aes(x = anomaly_dist, y = country)) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_point_sample(size = 2, alpha = 0.15, times = 100) +
  labs(title = "ggdibbler: 50 plausible values per country",
       x = "Rainfall anomaly (mm)", y = NULL) +
  theme_access

p_dot1+ p_dot2
```

![](B_pacificvis_files/figure-html/unnamed-chunk-10-1.png)

### Which years were wetter or drier?

For the `ggdibbler` version, I first turn each year’s estimate and SE
into a probability that the year was wetter than usual, and store it as
Bernoulli distribution.

The question we are trying to answer is **was the year wetter or
drier**? So I turned each distribution into the probability of “wetter”
and passed it to `ggdibbler`.

``` r

rain_recent <- rainfall_dist |>
  filter(year >= 2016) |>                          # fewer years = bigger tiles
  mutate(country     = fct_rev(country),
         p_wetter    = 1 - cdf(anomaly_dist, 0),   # chance it was wetter than normal
         wetter_dist = dist_bernoulli(p_wetter))   # a "wetter? yes/no" distribution
```

[`geom_tile_sample()`](https://harriet-mason.github.io/ggdibbler/reference/geom_tile_sample.md)
draws 20 outcomes from it, and its default `identity_dodge` position
keeps each tile in its usual place while placing the draws as thin
slices side by side inside it.

``` r

 
# Taking the top countries so that the heatmap is readable 
uncertain_countries <- rain_recent |>
  group_by(country) |>
  summarise(close_calls = sum(p_wetter > 0.05 & p_wetter < 0.95)) |>
  filter(close_calls >= 2) |>
  pull(country)

rain_uncertain <- rain_recent |>
  filter(country %in% uncertain_countries) |>
  mutate(country = fct_drop(country))              # remove empty rows

wet_dry <- scale_fill_manual(
  values = c(`TRUE` = "#2a4291", `FALSE` = "#de7518"),
  labels = c(`TRUE` = "Wetter than usual", `FALSE` = "Drier than usual"),
  name = NULL)

p_tile1 <- ggplot(rain_uncertain, aes(x = year, y = country, fill = anomaly > 0)) +
  geom_tile(colour = "white") +
  wet_dry +
  labs(title = "ggplot2", x = NULL, y = NULL) +
  theme_access

p_tile2 <- ggplot(rain_uncertain, aes(x = year, y = country)) +
  geom_tile_sample(aes(fill = wetter_dist), times = 20, alpha = 1) +
  geom_tile(fill = NA, colour = "white") +         # cell borders, same as the left panel
  wet_dry +
  guides(fill = "none") +
  labs(title = "ggdibbler", x = NULL, y = NULL) +
  theme_access

(p_tile1 + p_tile2) +
  plot_layout(guides = "collect") &
  scale_x_continuous(breaks = seq(2016, 2025, 3)) &
  theme(legend.position = "bottom")
```

![](B_pacificvis_files/figure-html/unnamed-chunk-12-1.png)
