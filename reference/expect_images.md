# testthat Expectations for Image Comparison

Assert that images match or differ using odiff. These expectations are
designed for visual regression testing in testthat test suites.

## Usage

``` r
expect_images_match(
  actual,
  expected,
  threshold = 0.1,
  antialiasing = FALSE,
  fail_on_layout = TRUE,
  ignore_regions = NULL,
  max_diff_percent = NULL,
  max_diff_pixels = NULL,
  ...,
  info = NULL,
  label = NULL
)

expect_images_differ(
  img1,
  img2,
  threshold = 0.1,
  antialiasing = FALSE,
  ...,
  info = NULL,
  label = NULL
)
```

## Arguments

- actual:

  Path to the actual/current image, or a magick-image object.

- expected:

  Path to the expected/baseline image, or a magick-image object.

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

  Logical; if `TRUE` (the default for tests), odiff stops at the size
  check when images have different dimensions. Such images fail either
  way; `FALSE` adds pixel counts and a diff image where odiff can (odiff
  \>= 4.3.5).

- ignore_regions:

  List of regions to ignore during comparison. Use
  [`ignore_region()`](https://benwolst.github.io/odiffr/reference/ignore_region.md)
  to create regions, or pass a data.frame with columns `x1`, `y1`, `x2`,
  `y2`.

- max_diff_percent, max_diff_pixels:

  Image-level tolerance. `NULL` (the default) for none, or the largest
  percentage of differing pixels (0 to 100, on the scale of
  `diff_percentage`) and/or the largest number of differing pixels to
  accept. Each limit is inclusive; if both are given, both must hold.
  See "Tolerance".

- ...:

  Additional arguments passed to
  [`odiff_run()`](https://benwolst.github.io/odiffr/reference/odiff_run.md).

- info:

  Extra information to be included in the failure message (useful for
  providing context about what was being tested).

- label:

  Optional custom label for the actual image in failure messages. If not
  provided, uses the deparsed expression.

- img1, img2:

  Paths to images being compared (for `expect_images_differ`).

## Value

Invisibly returns the comparison result (a data.frame/tibble with match,
reason, diff_count, diff_percentage, error, etc.), allowing further
inspection if needed.

## Details

`expect_images_match()` asserts that two images are visually identical
(within the specified threshold). On failure, a diff image is saved to
`tests/testthat/_odiffr/` by default, which can be controlled via
`options(odiffr.save_diff = FALSE)` or
`options(odiffr.diff_dir = "path")`. Diff file names are deterministic,
so re-running a failing test overwrites the previous diff rather than
accumulating files: for file paths the name is
`<actual>_vs_<expected>.png` (basenames without extension); for
magick-image objects it is built from the `label`/expressions passed
(e.g. `img_new_vs_img_old.png`). If two different comparisons in the
same session would produce the same name (e.g. identical basenames in
different directories), the parent directory names, or else a numeric
suffix, are added. A stale diff image left by a previous failing run is
removed when the expectation is run again (odiff writes no diff image
when the images match). With `max_diff_percent` or `max_diff_pixels`, a
small pixel difference passes (see the "Tolerance" section of
[`compare_images()`](https://benwolst.github.io/odiffr/reference/compare_images.md));
no diff image is kept for it.

`expect_images_differ()` asserts that two images are visually different.
No diff image is saved since there's nothing to debug when images match
unexpectedly. It also accepts `max_diff_percent` and `max_diff_pixels`
(through `...`), and then requires the images to differ by more than the
tolerance.

If odiff cannot compare the images (`reason == "error"`, e.g. a file
that cannot be loaded or has an unsupported format), both expectations
fail and the failure message includes odiff's error message. In
particular, an error does not count as the images differing for
`expect_images_differ()`.

Both expectations will skip (not fail) if the odiff binary is not
available, making tests portable across environments.

## Comparison with vdiffr

odiffr expectations are designed for **pixel-based** comparison of
screenshots, rendered images, and bitmap files. For **SVG-based**
comparison of ggplot2 and grid graphics, consider using the vdiffr
package instead. The two approaches are complementary.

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

[`compare_images()`](https://benwolst.github.io/odiffr/reference/compare_images.md)
for the underlying comparison function,
[`ignore_region()`](https://benwolst.github.io/odiffr/reference/ignore_region.md)
for excluding regions from comparison.

## Examples

``` r
if (FALSE) { # \dontrun{
# Basic visual regression test
test_that("login page renders correctly", {
  skip_if_no_odiff()

  expect_images_match(
    "screenshots/login_current.png",
    "screenshots/login_baseline.png"
  )
})

# With tolerance for minor differences
test_that("chart renders correctly", {
  skip_if_no_odiff()

  expect_images_match(
    "actual_chart.png",
    "expected_chart.png",
    threshold = 0.2,
    antialiasing = TRUE,
    ignore_regions = list(
      ignore_region(0, 0, 100, 30)  # Ignore timestamp
    )
  )
})

# Assert images are different
test_that("button changes on hover", {
  skip_if_no_odiff()

  expect_images_differ(
    "button_normal.png",
    "button_hover.png"
  )
})
} # }
```
