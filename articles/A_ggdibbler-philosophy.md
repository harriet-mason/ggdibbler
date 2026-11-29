# Get Started with ggdibbler

``` r

library(ggdibbler)
library(ggdist)
library(tidyverse)
library(distributional)
library(patchwork)
library(ggthemes)
library(colorspace)
library(ggdibbler)
library(tidyverse)
library(sf)
library(tidygraph)
library(ggraph)
library(fable)
library(gganimate)
library(ggridges)
library(feasts)
library(urca)
set.seed(1)
```

## What is `ggdibbler`

Uncertainty visualisation is a broad field that combines a significant
number of visualisations that are often only tangentially related. The
theory underlying this package is available in [this
paper](https://www.tandfonline.com/doi/full/10.1080/10618600.2026.2759709).
The main idea of `ggdibbler` is that we are making visualisations of
random matricies that have nice statistical properties; such as obeying
the continuous mapping theorem.

``` r


p3 <- ggplot(faithfuld, aes(waiting, eruptions)) + 
  geom_raster(aes(fill = density)) +
  theme(legend.position = "none")


p2 <- ggplot(uncertain_faithfuld, aes(waiting, eruptions)) + 
  geom_raster_sample(aes(fill = density)) +
  theme(legend.position = "none")


p1 <- ggplot(uncertain_faithfuld, aes(waiting, eruptions)) + 
  geom_raster_sample(aes(fill = density2)) +
  theme(legend.position = "none")


pv <- ggplot() +
  geom_segment(aes(x = 0, xend = 5, y = 1 ), arrow = arrow()) +
  geom_text(aes(label = expression(sigma), x = -0.2, y = 1 ), size = 10) +
  geom_text(aes(label = "0", x = 5.2, y = 1 ), size = 10) +
  geom_text(aes(label = "as the variance approaches zero", x = 2.5, y = 1.1 ), size = 6) +
  ylim(0.5,1.5) +
  theme_void()


pv / (p1 | p2 | p3 ) &
  scale_fill_viridis_c()
```

![](A_ggdibbler-philosophy_files/figure-html/unnamed-chunk-2-1.png)

Every `ggdibbler` visualisation should have a `ggdplot2` version that
represents its limiting statistic and vice versa. This is subtly
communicated in the package using the code syntax. The code of a
`ggdibbler` plot and it’s deterministic limit will be identical, except
you replace `geom_*` with `geom_*_sample`. If you feed values into
`geom_*_sample` that are deterministic (i.e. random variables with a
variance of 0) you will also get the same `ggplot2` visualisation.

``` r

p1 <- ggplot(smaller_diamonds, 
       aes(x = "", fill=clarity)) + 
  geom_bar(width =  1) + 
  scale_fill_discrete_sequential(palette = "YlGnBu") +
  theme(legend.position = "none") +
  coord_polar(theta="y") 

p2 <- ggplot(smaller_uncertain_diamonds, aes(x = "", fill=clarity)) + 
  geom_bar_sample(width =  1) + 
  scale_fill_discrete_sequential(palette = "YlGnBu") +
  theme(legend.position = "none") +
  coord_polar(theta="y") 

p1 + p2 
```

![](A_ggdibbler-philosophy_files/figure-html/unnamed-chunk-3-1.png)

## Random variables as “units” in `distributional`

Making an uncertainty visualisation in `ggdibbler` requires two very
simple steps:

1.  Quantify your uncertainty and represent it as a distribution using
    `distributional`
2.  Visualise the `distributional` data using `ggdibbler`

We will go through examples for

`ggdibbler` is entirely built upon the R package `distributional` which
allows you to store distributions in a data frame as distribution
objects. The package is the foundation of `ggdibbler` because it
perfectly embodies the concept of a random variable as a unit. The
package is also shockingly flexible and I am yet to come across a case
that cannot be represented by `distributional`. If you have uncertainty
that can quantified then it can be represented in a vector and therefore
can be visualised by `ggdibbler`.

- Bounded values? use `dist_uniform(lowerbound, upperbound)`
- Uncertain predicted classes? use `dist_categorical`
- Want to sample values from a specific vector of values (such as a
  posterior)? use `dist_sample`
- Classic empirical distribution? Go buck wild with `dist_normal`,
  `dist_poission`, and the like

There are also flexibilities that go beyond just the distribution you
choose.

- You can transform distributions using standard arithmetic (in sensible
  situations) or with `dist_transformed`
- You can make mixed distributions using `dist_mixture` and truncate
  distributions with `dist_truncated`
- You can make your own bespoke distributions (although I am not sure
  how difficult that is, I have never had to do it).
- You can even have deterministic (there is a deterministic
  distribution) and distributional objects in the same column.

To give an example of the transformations, I just ripped the code below
from one of Mitch’s talks on the package:

``` r

dist_normal(1,3)
#> <distribution[1]>
#> [1] N(1, 9)

# if transformation exists
exp(3 * (2 + dist_normal(1,3)))
#> <distribution[1]>
#> [1] lN(9, 81)

# if transformation doesn't exist uses dist_transformed
(3 * (2 + dist_normal(1,3)))^2
#> <distribution[1]>
#> [1] t(N(9, 81))
```

All of the data sets in `ggdibbler` already have the distributional
component added, but making a distribution vector is shockingly easy.
Below is an example where we make normally distributed estimates by
wrapping our typical estimate and standard error calculations in a
`dist_normal` function.

``` r

toy_temp_eg <- toy_temp |> 
  group_by(county_name) |>
  summarise(temp_dist = dist_normal(mu = mean(recorded_temp),
                                    sigma = sd(recorded_temp)/sqrt(n())))

print(head(toy_temp_eg))
#> Simple feature collection with 6 features and 2 fields
#> Geometry type: MULTIPOLYGON
#> Dimension:     XY
#> Bounding box:  xmin: 406217.2 ymin: -466551.1 xmax: 722461.8 ymax: -128604.1
#> Projected CRS: NAD27 / US National Atlas Equal Area
#> # A tibble: 6 × 3
#>   county_name    temp_dist
#>   <chr>             <dist>
#> 1 Adair County N(30, 0.82)
#> 2 Adams County    N(30, 1)
#> 3 Allamakee C…  N(26, 0.3)
#> 4 Appanoose C… N(23, 0.69)
#> 5 Audubon Cou…  N(28, 0.8)
#> 6 Benton Coun…    N(29, 2)
#> # ℹ 1 more variable: county_geometry <MULTIPOLYGON [m]>
```

Now, I could spend all day on this, but ultimately, this is not a
vignette for distributional (although they really should make one). It
is definitely worth having a play around in `distributional` to get a
feel for the package if you have never used it before.

## Basic random plots with `ggdibbler`

Some more in depth examples that use real world data can be found in the
case studies. This section offers some very simple examples that use the
fake data from the ggdibbler package.

### Working directly with model output

Some packages, such as `fable`, directly output a `distributional`
objects. In this case, you can literally just directly visualise the
distributions with zero pre-processing

``` r

forecast <- as_tsibble(sunspot.year) |> 
  model(ARIMA(value)) |> 
  forecast(h = "10 years") 

ggplot(forecast) +
  geom_line_sample(aes(x = index, y = value),
                       times=100, alpha=0.5) +
  theme_few()
```

![](A_ggdibbler-philosophy_files/figure-html/forecast-1.png)

### A basic `geom_abline`

Another very straight forward case is the visualisation of the estimates
of a simple linear regression. This example is taken from the `ggplot2`
example used for `geom_abline`.

``` r

# plot data
p <- ggplot(mtcars, aes(wt, mpg)) + geom_point() + theme_few() 
p
```

![](A_ggdibbler-philosophy_files/figure-html/abline1-1.png)

``` r

# Calculate slope and intercept of line of best fit
# get coef and standard error
summary(lm(mpg ~ wt, data = mtcars))
#> 
#> Call:
#> lm(formula = mpg ~ wt, data = mtcars)
#> 
#> Residuals:
#>     Min      1Q  Median      3Q     Max 
#> -4.5432 -2.3647 -0.1252  1.4096  6.8727 
#> 
#> Coefficients:
#>             Estimate Std. Error t value Pr(>|t|)    
#> (Intercept)  37.2851     1.8776  19.858  < 2e-16 ***
#> wt           -5.3445     0.5591  -9.559 1.29e-10 ***
#> ---
#> Signif. codes:  0 '***' 0.001 '**' 0.01 '*' 0.05 '.' 0.1 ' ' 1
#> 
#> Residual standard error: 3.046 on 30 degrees of freedom
#> Multiple R-squared:  0.7528, Adjusted R-squared:  0.7446 
#> F-statistic: 91.38 on 1 and 30 DF,  p-value: 1.294e-10
```

``` r

# ggplot, just error estimate
p1 <- p + geom_abline(intercept = 37, slope = -5)
# ggdibbler for coef AND standard error
p2 <- p + geom_abline_sample(intercept = dist_normal(37, 1.8), slope = dist_normal(-5, 0.56),
                       times=30, alpha=0.3)
p1 + p2
```

![](A_ggdibbler-philosophy_files/figure-html/abline2-1.png)

A fun aspect of this approach, is that we can simultaneously see the
impact of the variance in the intercept *and* the slope.

### A more complicated case with geom_sf

Lets work through a longer and more difficult case of uncertainty
visualisation: a spatial visualisation with an uncertain fill. This
example involves some actual data manipulation and statistical thinking.
To look at this, we are going to use one of the example data sets that
comes with `ggdibbler`,`toy_temp`.

The `toy_temp` data set is a simulated data set that represents
observations collected from citizen scientists in several counties in
Iowa. Each county has several measurements made by individual scientists
at the same time on the same day, but their exact location is not
provided to preserve anonymity.

``` r

glimpse(toy_temp)
#> Rows: 990
#> Columns: 6
#> $ county_name      <chr> "Lyon County", "Dubuque County", "Crawford County", "…
#> $ county_geometry  <MULTIPOLYGON [m]> MULTIPOLYGON (((274155.2 -1..., MULTIPOL…
#> $ county_longitude <dbl> 306173.3, 746092.2, 381255.2, 696287.1, 729905.9, 306…
#> $ county_latitude  <dbl> -172880.7, -239861.5, -318675.9, -153979.0, -280551.9…
#> $ recorded_temp    <dbl> 21.08486, 28.94271, 26.39905, 27.10343, 34.20208, 20.…
#> $ scientistID      <chr> "#74991", "#22780", "#55325", "#46379", "#84259", "#9…
```

While it is slightly difficult, we can view the individual observations
by plotting them to the centroid longitude and latitude (with a little
jitter) and drawing the counties in the background for referee.

``` r

# Plot Raw Data
ggplot(toy_temp) +
  geom_sf(aes(geometry=county_geometry), fill="white") +
  ggtitle("ggdibbler some error") +
  geom_jitter(aes(x=county_longitude, y=county_latitude, colour=recorded_temp), 
              width=5000, height =5000, alpha=0.7) +
  scale_colour_distiller(palette = "OrRd") +
  theme_map()
```

![](A_ggdibbler-philosophy_files/figure-html/sf2-1.png)

Typically, we would not visualise the data this way. A much more common
approach would be to take the average of each county and display that in
a choropleth map, displayed below.

``` r

# Mean data
toy_temp_mean <- toy_temp |> 
  group_by(county_name) |>
  summarise(temp_mean = mean(recorded_temp)) 
  
# Plot Mean Data
ggplot(toy_temp_mean) +
  ggtitle("ggdibbler some error")+
  scale_fill_distiller(palette = "OrRd") +
  geom_sf(aes(geometry=county_geometry, fill=temp_mean), colour="white") +
  theme_map()
```

![](A_ggdibbler-philosophy_files/figure-html/sf3-1.png)

This plot is fine, but it does loose a key piece of information,
specifically the understanding that this mean is an estimate. That means
that this estimate has a sampling distribution that is invisible to us
when we make this visualisation.

We can see that there is a wave like pattern in the data, but sometimes
spatial patterns are not the result of significant differences in
population, and may disappear if we were to include the variance of the
estimates. We can calculate the estimated standard error alongside the
mean.

``` r

# Mean and variance data
toy_temp_est <- toy_temp |> 
  group_by(county_name) |>
  summarise(temp_mean = mean(recorded_temp),
            temp_se = sd(recorded_temp)/sqrt(n())) 
```

Getting an estimate along with its variance is also a common format
governments supply data. Just like in our citizen scientist case, this
if often done to preserve anonymity.

The problem with this format of data, is that there is no way for us to
include the variance information in the visualisation. We can only
visualise the estimate and its variance separately. So, instead of
trying to use the estimate and its variance as different values, we
combine them as a single distribution variable.

``` r

# Distribution
toy_temp_dist <- toy_temp_est |> 
  mutate(temp_dist = dist_normal(temp_mean, temp_se)) |>
  select(county_name, temp_dist) 

# Plot Distribution Data
ggplot(toy_temp_dist) +
  geom_sf_sample(aes(geometry=county_geometry, fill=temp_dist), 
                 times=50, linewidth=0) +
  scale_fill_distiller(palette = "OrRd")  +
  theme_map()
```

![](A_ggdibbler-philosophy_files/figure-html/sf5-1.png)

To maintain flexibility, the `geom_sf_sample` does not highlight the
original boundary lines, but that can be easily added just by adding
another layer.

``` r

ggplot(toy_temp_dist) + 
  geom_sf_sample(aes(geometry = county_geometry, fill=temp_dist), 
                 linewidth=0, times=50) + 
  scale_fill_distiller(palette = "OrRd") +
  geom_sf(aes(geometry = county_geometry), 
          fill=NA, linewidth=1, colour="white") +
  theme_map()
```

![](A_ggdibbler-philosophy_files/figure-html/sf6-1.png)

By default, `geom_sf_sample` will subdivide the data. It is unlikely
that you will ever notice this default, as the random part in a geom_sf
is almost always the fill, but in the unlikely event the random object
is the SF part, you will need to change the position to `"identity"` and
use `alpha` to manage over plotting. Alternatively, making an animated
plot (detailed below) also requires the position to be changed to
`"identity"`. Note that unlike `geom_sf_sample`, `geom_polygon_sample`
does not have subdivide turned on by default.

Subdivide is the only position that is specifically created for
`ggdibbler`. It was inspired by the pixel map used in
[`Vizumap`](https://github.com/lydialucchesi/Vizumap). All the other
position systems used are nested versions of the existing `ggplot2`
positions.

### Odd data types and `ggplot2` extensions

There are some cases where we cannot use `ggdibbler` directly. In these
cases, we should use the `sample_expand` function, and group by
`drawID`, to make a `ggdibbler` variation of a graphic. Here we show
these plots with an example from `ggraph` and uncertain edges.

Let’s say you have this random data set.

``` r

set.seed(10)
uncertain_edges <- tibble::tibble(from = sample(5, 20, TRUE),
                    to = sample(5, 20, TRUE),
                    weight = runif(20)) |>
  dplyr::group_by(from, to) |>
  dplyr::mutate(to = distributional::dist_sample(list(sample(seq(from=max(1,to-1), 
                                                 to = min(to+1, 5)), 
                                      replace = TRUE)))) |>
  ungroup()
  
head(uncertain_edges)
#> # A tibble: 6 × 3
#>    from        to weight
#>   <int>    <dist>  <dbl>
#> 1     3 sample[3] 0.761 
#> 2     1 sample[2] 0.573 
#> 3     2 sample[3] 0.448 
#> 4     4 sample[3] 0.0838
#> 5     3 sample[2] 0.219 
#> 6     2 sample[3] 0.0756
```

Unfortunately, `ggraph` does not allow distribution inputs.  
In this case, we need to use the `sample_expand` function before we
convert the data to a graph.

``` r

graph_sample <- uncertain_edges |>
  sample_expand(times=50) |>
  as_tbl_graph()
```

This will give us the visualisations of the samples, but we need to make
sure each sample is equally weighted. To do this, we can around with
alpha, linewidth, and the times argument in the `sample_expand` function
to get something you are happy with. There are some other weird over
plotting edge things you can utilise to make the uncertainty implicitly
represented by some other aesthetic (like thickness), but in general the
approaches all look similar (and convey similar information)

``` r


# uncertainty indicated by transparency
p1 <- ggraph(graph_sample, layout = 'fr', weights = weight) + 
  geom_edge_link(aes(group=drawID), alpha=0.005,
                 linewidth=2) + 
  geom_node_point()

# Thickness = probability of an edge (thicker = more probable)
p2 <- ggraph(graph_sample, layout = 'fr', weights = weight) + 
  geom_edge_parallel0(aes(group=drawID),
                      sep = unit(0.05, "mm"), alpha=0.3, linewidth=0.1) + 
  geom_node_point(size=15)

p1 + p2
```

![](A_ggdibbler-philosophy_files/figure-html/graph3-1.png)

## Some random plot technicalities

If we accept that the units of an uncertainty visualisation are random
variables, then visualisation is a function of random variables, and
therefore a random variable in of itself. There are a couple of things
you should be aware of when making random plots.

### Using nested positions

Since we have a sample where we previously had a single value, we need
to manage the overlpotting. This can be done with the `ggdibbler` nested
position system. The syntax of the nested positions is
`mainposition_nestedposition`, where the main position is what was in
the limiting ggplot, and the nested position manages the over plotting
caused by sampling from the distribution. To get an idea of how the
nested positions work, we have included a few examples using the
identity, dodge and stack positions and am showing them alongside their
`ggplot2` deterministic counterpart.

``` r

# ggplot IDENTITY
p1 <- ggplot(mpg, aes(class)) + 
  geom_bar_sample(aes(fill = drv), 
                  position = "identity", alpha=0.7)+
  theme_few() +
  theme(legend.position="none", aspect.ratio = 1) +
  ggtitle("ggplot2: identity")

# ggdibbler identity
p2 <- ggplot(uncertain_mpg, aes(class)) + 
  geom_bar_sample(aes(fill = drv), alpha=0.1,
                  position = "identity_identity")+
  theme_few() +
  theme(legend.position="none", aspect.ratio = 1)+
  ggtitle("identity_identity")

p3 <- ggplot(uncertain_mpg, aes(class)) + 
  geom_bar_sample(aes(fill = drv), alpha=0.7,
                  position = "identity_dodge")+
  theme_few() +
  theme(legend.position="none", aspect.ratio = 1)+
  ggtitle("identity_dodge")


# ggplot dodge
p5 <- ggplot(mpg, aes(class)) + 
  geom_bar_sample(aes(fill = drv), 
                  position = position_dodge(preserve="single"))+
  theme_few() +
  theme(legend.position="none", aspect.ratio = 1)+
  ggtitle("ggplot: dodge")

p6 <- ggplot(uncertain_mpg, aes(class)) + 
  geom_bar_sample(aes(fill = drv), alpha=0.1,
                  position = "dodge_identity")+
  theme_few() +
  theme(legend.position="none", aspect.ratio = 1)+
  ggtitle("dodge_identity")

p7 <- ggplot(uncertain_mpg, aes(class)) + 
  geom_bar_sample(aes(fill = drv), 
                  position = "dodge_dodge")+
  theme_few() +
  theme(legend.position="none", aspect.ratio = 1)+
  ggtitle("dodge_dodge")


# ggplot stack
p9 <- ggplot(mpg, aes(class)) + 
  geom_bar_sample(aes(fill = drv), 
                  position = "stack")+
  theme_few() +
  theme(legend.position="none", aspect.ratio = 1)+
  ggtitle("ggplot2: stack")


p10 <- ggplot(uncertain_mpg, aes(class)) + 
  geom_bar_sample(aes(fill = drv), alpha=0.1,
                  position = "stack_identity")+
  theme_few() +
  theme(legend.position="none", aspect.ratio = 1)+
  ggtitle("stack_identity")

p11 <- ggplot(uncertain_mpg, aes(class)) + 
  geom_bar_sample(aes(fill = drv),
                  position = "stack_dodge")+
  theme_few() +
  theme(legend.position="none", aspect.ratio = 1)+
  ggtitle("stack_dodge")


(p1 | p2 | p3 ) / (p5 | p6 | p7) / (p9 | p10 | p11)
```

![](A_ggdibbler-philosophy_files/figure-html/figuregrid-1.png)

Animated plots could also be considered a position adjustment, but it
isn’t managed by the nested position system. This is how we would get a
`ggdibbler` version of a [hypothetical outcome
plot](chrome-extension://efaidnbmnnnibpcajpcglclefindmkaj/https://idl.cs.washington.edu/files/2015-HOPs-PLOS.pdf).
Implementing the code is trivially easy when we just have the animation
run through every draw using the `drawID` variable (which is exactly
what we do in the other position adjustments).

``` r

# bar chart
hops <- ggplot(uncertain_mpg, aes(class)) +
  geom_bar_sample(aes(fill = drv),
                  position = "stack_identity", times=30) +
  theme_few() +
  transition_states(after_stat(drawID))

animate(hops, renderer =  gifski_renderer())
```

![](A_ggdibbler-philosophy_files/figure-html/hops1-1.gif)

### Saving plots

When you save a plot, `ggplot2`doesn’t technically save the plot itself.
It saves the code that makes the plot. It only actually runs the code
when
[`ggplot_build()`](https://ggplot2.tidyverse.org/reference/ggplot_build.html)
is called, which is only called when you *print* the plot.

``` r

plot <- ggplot(uncertain_mtcars, aes(wt, mpg)) + geom_point_sample(times=5) 
plot + plot
```

![](A_ggdibbler-philosophy_files/figure-html/unnamed-chunk-4-1.png)

The two scatter plots above were called using the same variable `plot`
and would be identical if they were a ggplot, but you can see they are
slightly different.

### Calling the same variable twice

`ggdibbler` assumes all aesthetic distributions passed are independent,
which means if you pass the same variable to two different aesthetic,
they will be different samples.

``` r

p1 <- ggplot(mtcars, aes(wt, wt)) + geom_point()  +
  ggtitle("ggplot2")
p2 <- ggplot(uncertain_mtcars, aes(wt, wt)) + geom_point_sample(times=5) +
  ggtitle("ggdibbler")
p1 + p2
```

![](A_ggdibbler-philosophy_files/figure-html/unnamed-chunk-5-1.png)

You can get the identical behaviour by one of the draws using the
`after_stat` function.

``` r

ggplot(uncertain_mtcars, aes(wt, after_stat(x))) + geom_point_sample(times=5) 
```

![](A_ggdibbler-philosophy_files/figure-html/unnamed-chunk-6-1.png)

This issue is particularly problematic when you have multiple layers
using the same variable where the `after_stat` trick no longer works. In
this case so you will need to use the seed parameter to ensure the draws
are the same.

``` r

recent <- economics[economics$date > as.Date("2013-01-01"), ]
uncertain_recent <- uncertain_economics[uncertain_economics$date > as.Date("2013-01-01"), ]
p1 <- ggplot(recent, aes(date, unemploy)) + 
  geom_line() +
  geom_point() +
  ggtitle("ggplot2")
p2 <- ggplot(uncertain_recent, aes(date, unemploy)) + 
  geom_line_sample(alpha=0.5, seed=5)+ 
  geom_point_sample(alpha=0.5, seed=5) +
  ggtitle("ggdibbler")
p1 + p2
```

![](A_ggdibbler-philosophy_files/figure-html/unnamed-chunk-7-1.png)

## Conclusion

We hope this explanation of the `ggdibbler` philosophy was helpful in
understanding and using the package.
