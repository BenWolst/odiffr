# Compare Multiple Image Pairs

Compare multiple pairs of images in batch. Useful for visual regression
testing across many screenshots.

## Usage

``` r
compare_images_batch(pairs, diff_dir = NULL, parallel = FALSE, ...)
```

## Arguments

- pairs:

  A data.frame with columns `img1` and `img2` containing file paths, or
  a list of named lists with `img1` and `img2` elements.

- diff_dir:

  Directory to save diff images. If `NULL`, no diff images are created.
  If provided, diff images are named based on the input file names.

- parallel:

  Logical; if `TRUE`, compare images in parallel using multiple CPU
  cores. Uses
  [`parallel::mclapply`](https://rdrr.io/r/parallel/mclapply.html) on
  Unix systems (macOS, Linux) and falls back to sequential processing on
  Windows. Default is `FALSE`. The number of cores is taken from
  `getOption("mc.cores")` (or detected), capped at the number of pairs,
  and limited to 2 when the `_R_CHECK_LIMIT_CORES_` environment variable
  is `"TRUE"`/`"true"` or `"warn"` (as during `R CMD check --as-cran`).

- ...:

  Additional arguments passed to
  [`compare_images()`](https://benwolst.github.io/odiffr/reference/compare_images.md),
  e.g. `threshold` or `max_diff_percent`.

## Value

A tibble (if available) or data.frame with class `odiffr_batch`,
containing one row per comparison with all columns from
[`compare_images()`](https://benwolst.github.io/odiffr/reference/compare_images.md)
(including `error`) plus a leading `pair_id` column. Use
[`summary()`](https://rdrr.io/r/base/summary.html) to get aggregate
statistics. If `pairs` is empty (a zero-row data.frame or an empty
list), an empty `odiffr_batch` with the same columns is returned.

## Details

A failure while comparing one pair (for example, a file that does not
exist, cannot be read, or has an unsupported format) does not abort the
batch. Instead, that pair is reported as a row with `match = FALSE`,
`reason = "error"`, and the error message in the `error` column. The
same applies to failed worker processes when `parallel = TRUE`.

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

[`summary.odiffr_batch()`](https://benwolst.github.io/odiffr/reference/summary.odiffr_batch.md)
for summarizing batch results,
[`compare_image_dirs()`](https://benwolst.github.io/odiffr/reference/compare_image_dirs.md)
for directory-based comparison.

## Examples

``` r
if (FALSE) { # \dontrun{
# Create a data frame of image pairs
pairs <- data.frame(
  img1 = c("baseline/page1.png", "baseline/page2.png"),
  img2 = c("current/page1.png", "current/page2.png")
)

# Compare all pairs
results <- compare_images_batch(pairs, diff_dir = "diffs/")

# Compare in parallel (Unix only)
results <- compare_images_batch(pairs, parallel = TRUE)

# Check which comparisons failed
results[!results$match, ]

# Inspect errors (e.g. unreadable or missing files)
results[results$reason == "error", c("img1", "img2", "error")]
} # }
```
