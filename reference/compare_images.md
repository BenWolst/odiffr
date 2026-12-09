# Compare Two Images

High-level function for comparing images with convenient output. Returns
a tibble if the tibble package is available, otherwise a data.frame.
Accepts file paths, magick-image objects, and plots (ggplot objects,
functions that draw a plot, or recorded plots), which are rendered to a
temporary PNG file before comparison.

## Usage

``` r
compare_images(
  img1,
  img2,
  diff_output = NULL,
  threshold = 0.1,
  antialiasing = FALSE,
  fail_on_layout = FALSE,
  ignore_regions = NULL,
  plot_options = NULL,
  max_diff_percent = NULL,
  max_diff_pixels = NULL,
  ...
)
```

## Arguments

- img1:

  Path to the first image, a magick-image object, or a plot: a ggplot
  object, a function of no arguments that draws a plot (base or grid
  graphics) or returns a ggplot, lattice or grid object when called, or
  a recorded plot
  ([`grDevices::recordPlot()`](https://rdrr.io/r/grDevices/recordplot.html)).

- img2:

  Path to the second image, a magick-image object, or a plot (see
  `img1`).

- diff_output:

  Path for the diff output image (PNG only). Use `NULL` for no diff
  output, or `TRUE` to auto-generate a temporary file path.

- threshold:

  Numeric; per-pixel colour difference threshold between 0.0 and 1.0.
  Default is 0.1. Pixels that differ by less are not counted, even if
  they changed; use 0 to count every changed pixel. See "Threshold and
  antialiasing".

- antialiasing:

  Logical; if `TRUE`, ignore pixels that odiff judges to be
  antialiasing, which can include parts of real changes. Default is
  `FALSE`.

- fail_on_layout:

  Logical; if `TRUE`, fail immediately if images have different
  dimensions. Default is `FALSE`. Images of different dimensions never
  match and are reported as `"layout-diff"` either way; `TRUE` stops
  odiff at the size check, while `FALSE` also gives pixel counts and a
  diff image where odiff can (odiff \>= 4.3.5).

- ignore_regions:

  List of regions to ignore during comparison. Use
  [`ignore_region()`](https://benwolst.github.io/odiffr/reference/ignore_region.md)
  to create regions, or pass a data.frame with columns `x1`, `y1`, `x2`,
  `y2`.

- plot_options:

  Options for rendering plot inputs, created with
  [`plot_options()`](https://benwolst.github.io/odiffr/reference/plot_options.md).
  `NULL` (the default) uses
  [`plot_options()`](https://benwolst.github.io/odiffr/reference/plot_options.md):
  7 x 5 inches at 96 dpi on a white background. Ignored for file and
  magick-image inputs.

- max_diff_percent, max_diff_pixels:

  Image-level tolerance. `NULL` (the default) for none, or the largest
  percentage of differing pixels (0 to 100, on the scale of
  `diff_percentage`) and/or the largest number of differing pixels to
  accept. Each limit is inclusive; if both are given, both must hold.
  See "Tolerance".

- ...:

  Additional arguments passed to
  [`odiff_run()`](https://benwolst.github.io/odiffr/reference/odiff_run.md).

## Value

A tibble (if available) or data.frame with columns:

- match:

  Logical; `TRUE` if images match, or differ within the tolerance (see
  `max_diff_percent`).

- reason:

  Character; `"match"`, `"pixel-diff"`, `"layout-diff"`, `"error"`, or
  `"within-tolerance"` for a pixel difference accepted by
  `max_diff_percent`/`max_diff_pixels`.

- diff_count:

  Integer; number of different pixels.

- diff_percentage:

  Numeric; percentage of different pixels.

- diff_output:

  Character; path to diff image, or `NA`.

- img1:

  Character; path to first image (`"<magick-image>"` or `"<plot>"` for
  magick-image and plot inputs).

- img2:

  Character; path to second image (labelled as `img1`).

- error:

  Character; the error message reported by odiff when `reason` is
  `"error"` (e.g. an image could not be loaded or has an unsupported
  format), otherwise `NA`. This is always the last column.

## Tolerance

By default any differing pixel (after `threshold`, `antialiasing` and
`ignore_regions`) makes a comparison fail. `max_diff_percent` and
`max_diff_pixels` accept a pixel difference up to a limit instead: the
result then has `match = TRUE` and `reason = "within-tolerance"`, and
`diff_count`, `diff_percentage` and `diff_output` still describe the
difference. A tolerance never applies to images of different sizes (even
with `fail_on_layout = FALSE`), to errors, or when the image dimensions
cannot be read (non-PNG images without the magick package).

Use a tolerance with care. Font rendering differs between systems, and
for plots it can change a few percent of pixels, while real regressions
are often tiny: a dropped data point or an edited axis label can be well
under 0.1% of a plot. A tolerance large enough to absorb font
differences hides such changes, so it is best kept for comparisons
across environments, with exact matching elsewhere.

## Threshold and antialiasing

`threshold` is a per-pixel colour tolerance, not a share of pixels.
odiff measures the difference between two pixels in the YIQ colour space
and counts the pixel only if the difference is more than
`35215 * threshold^2`, where 35215 is the difference between black and
white. A pixel that changed by less is treated as unchanged, so a
non-zero threshold can hide real changes. For a change in grey level the
largest ignored change is about `264 * threshold` levels on the 0 to 255
scale:

|                   |                             |
|-------------------|-----------------------------|
| `threshold`       | Largest grey change ignored |
| 0.1 (the default) | 26 levels                   |
| 0.05              | 13 levels                   |
| 0.01              | 2 levels                    |
| 0                 | none                        |

Brightness weighs more than hue, so a colour change can be ignored even
when one channel changes more than that: at 0.1, a series colour changed
from `#D95F02` to `#D96F02`, or a hairline added to a plot (drawn as
faint grey pixels), counts no pixels at all. Use `threshold = 0` when
every changed pixel must count, and `max_diff_percent` or
`max_diff_pixels` to accept a limited number of changed pixels instead.

`antialiasing = TRUE` also skips pixels that look like the smoothed
edges of shapes and text. Real changes have such edges too: it can halve
the pixels counted for a removed data point or a changed digit, and it
skips some pixels of a flat colour change even with `threshold = 0`.

## Transparency

odiff composites each pixel onto a white background before comparing, so
images are compared as they would look on white, not by their raw colour
and alpha values. A fully transparent pixel matches opaque white
whatever its colour, and a change in transparency alone is only detected
when it changes how the pixel looks on white: an opaque white image
matches a fully transparent black one, while opaque red differs from
half-transparent red. This applies at any `threshold`, including 0.
Plots rendered with the default
[`plot_options()`](https://benwolst.github.io/odiffr/reference/plot_options.md)
have an opaque white background and are not affected. When transparency
itself must match, also compare the decoded pixel values, e.g. with
[`png::readPNG()`](https://rdrr.io/pkg/png/man/readPNG.html).

## See also

[`odiff_run()`](https://benwolst.github.io/odiffr/reference/odiff_run.md)
for the low-level interface,
[`ignore_region()`](https://benwolst.github.io/odiffr/reference/ignore_region.md)
for creating ignore regions.

## Examples

``` r
if (FALSE) { # \dontrun{
# Compare two image files
result <- compare_images("baseline.png", "current.png")
result$match

# With diff output
result <- compare_images("baseline.png", "current.png", diff_output = TRUE)
result$diff_output

# Compare magick-image objects (requires magick package)
library(magick)
img1 <- image_read("baseline.png")
img2 <- image_read("current.png")
result <- compare_images(img1, img2)

# Compare a ggplot against a baseline PNG (rendered with ragg if
# installed, otherwise grDevices::png())
library(ggplot2)
p <- ggplot(mtcars, aes(wt, mpg)) + geom_point()
result <- compare_images("baseline_plot.png", p,
                         plot_options = plot_options(width = 6, height = 4))

# Base graphics: pass a function that draws the plot
result <- compare_images("baseline_hist.png", function() hist(mtcars$mpg))

# Ignore specific regions
result <- compare_images("baseline.png", "current.png",
                         ignore_regions = list(
                           ignore_region(0, 0, 100, 50),    # Header
                           ignore_region(0, 500, 800, 600)  # Footer
                         ))
} # }
```
