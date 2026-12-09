# Compare Images in Two Directories

Compare all images in a baseline directory against corresponding images
in a current directory. Files are matched by relative path (including
subdirectories when `recursive = TRUE`).

## Usage

``` r
compare_image_dirs(
  baseline_dir,
  current_dir,
  pattern = "\\.(png|jpe?g|webp|tiff|bmp)$",
  recursive = FALSE,
  diff_dir = NULL,
  parallel = FALSE,
  ...
)
```

## Arguments

- baseline_dir:

  Path to the directory containing baseline images.

- current_dir:

  Path to the directory containing current images to compare against
  baseline.

- pattern:

  Regular expression pattern to match image files (matched
  case-insensitively). The default matches the file extensions accepted
  by odiff: `.png`, `.jpg`, `.jpeg`, `.webp`, `.tiff` and `.bmp`. Note
  that odiff does not accept the `.tif` extension; such files matched by
  a custom pattern are reported with `reason = "error"`.

- recursive:

  Logical; if `TRUE`, search subdirectories recursively. Default is
  `FALSE`.

- diff_dir:

  Directory to save diff images. If `NULL`, no diff images are created.

- parallel:

  Logical; if `TRUE`, compare images in parallel. See
  [`compare_images_batch()`](https://benwolst.github.io/odiffr/reference/compare_images_batch.md)
  for details.

- ...:

  Additional arguments passed to
  [`compare_images_batch()`](https://benwolst.github.io/odiffr/reference/compare_images_batch.md)
  (and on to
  [`compare_images()`](https://benwolst.github.io/odiffr/reference/compare_images.md)),
  e.g. `max_diff_percent`.

## Value

A tibble (if available) or data.frame with class `odiffr_batch`, with
one row per baseline image (in baseline file order), containing all
columns from
[`compare_images()`](https://benwolst.github.io/odiffr/reference/compare_images.md)
(including `error`) plus a leading `pair_id` column.

## Details

The baseline directory is the source of truth. For each image found in
`baseline_dir` matching `pattern`:

- If a corresponding file exists in `current_dir` (same relative path),
  the two images are compared.

- If the file is missing from `current_dir`, a warning is issued and the
  file is included in the results as a failed row with `match = FALSE`,
  `reason = "missing"`, `NA` diff statistics and `diff_output`, `img2`
  set to the expected (nonexistent) path, and an explanatory `error`
  message. This ensures that a disappearing screenshot fails the
  comparison. If every file is missing, all rows are `"missing"`.

An error is raised if `baseline_dir` contains no images matching
`pattern`.

Files that exist only in `current_dir` (not in `baseline_dir`) are not
compared, but a message is emitted noting how many such files were
found.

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

[`compare_images_batch()`](https://benwolst.github.io/odiffr/reference/compare_images_batch.md)
for comparing explicit pairs,
[`compare_images()`](https://benwolst.github.io/odiffr/reference/compare_images.md)
for single comparisons.

## Examples

``` r
if (FALSE) { # \dontrun{
# Compare all images in two directories
results <- compare_image_dirs("baseline/", "current/")

# Only compare PNG files
results <- compare_image_dirs("baseline/", "current/", pattern = "\\.png$")

# Include subdirectories and save diff images
results <- compare_image_dirs(
  "baseline/",
  "current/",
  recursive = TRUE,
  diff_dir = "diffs/"
)

# Check which comparisons failed (including missing files)
results[!results$match, ]
} # }
```
