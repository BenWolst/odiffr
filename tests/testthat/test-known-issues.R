# odiff versions with a known false-match bug ------------------------------

# Forget which versions were warned about, for this test only
local_reset_false_match_warning <- function(env = parent.frame()) {
  old <- .odiffr_env$false_match_warned
  .odiffr_env$false_match_warned <- NULL
  withr::defer(.odiffr_env$false_match_warned <- old, envir = env)
}

test_that("odiff_false_match_bug() flags odiff 4.3.0 to 4.3.3 only", {
  affected <- c("4.3.0", "4.3.1", "4.3.2", "4.3.3")
  unaffected <- c("4.1.1", "4.2.1", "4.3.4", "4.3.5", "4.3.8", "4.5.0",
                  "5.0.0")
  for (v in affected) {
    expect_true(odiff_false_match_bug(v), info = v)
  }
  for (v in unaffected) {
    expect_false(odiff_false_match_bug(v), info = v)
  }
  expect_false(odiff_false_match_bug(NA_character_))
  expect_false(odiff_false_match_bug(NULL))
  expect_false(odiff_false_match_bug("not a version"))
})

test_that("warn_false_match_odiff() warns once per version", {
  local_reset_false_match_warning()

  expect_warning(
    warned <- warn_false_match_odiff("4.3.2"),
    "odiff 4.3.2 can intermittently report images that differ as a match"
  )
  expect_true(warned)
  # Points to the fix and to an update
  expect_warning(warn_false_match_odiff("4.3.1"), "fixed in odiff 4.3.4")
  expect_warning(warn_false_match_odiff("4.3.0"), "install_odiff()",
                 fixed = TRUE)
  expect_warning(warn_false_match_odiff("4.3.3"), odiff_false_match_url,
                 fixed = TRUE)

  # Only once per session for each version
  expect_no_warning(warned <- warn_false_match_odiff("4.3.2"))
  expect_false(warned)
})

test_that("the false-match warning has a class callers can muffle", {
  local_reset_false_match_warning()

  expect_warning(warn_false_match_odiff("4.3.2"),
                 class = "odiffr_false_match_warning")

  local_reset_false_match_warning()
  expect_no_warning(withCallingHandlers(
    warn_false_match_odiff("4.3.2"),
    odiffr_false_match_warning = function(w) invokeRestart("muffleWarning")
  ))
})

test_that("warn_false_match_odiff() is silent for other versions", {
  local_reset_false_match_warning()

  for (v in c("4.2.1", "4.3.4", "4.5.0", NA_character_)) {
    expect_no_warning(warned <- warn_false_match_odiff(v))
    expect_false(warned)
  }
})

test_that("odiff_run() warns about an affected odiff version", {
  skip_if_no_odiff()
  local_reset_false_match_warning()
  testthat::local_mocked_bindings(
    odiff_version = function() "4.3.2",
    .package = "odiffr"
  )

  img <- create_test_image(10, 10, "red")
  on.exit(unlink(img), add = TRUE)

  expect_warning(result <- odiff_run(img, img), "odiff 4.3.2 can")
  expect_true(result$match)
  # Once per session
  expect_no_warning(odiff_run(img, img))
})

test_that("compare_images_batch() warns once, also when run in parallel", {
  skip_if_no_odiff()
  testthat::local_mocked_bindings(
    odiff_version = function() "4.3.3",
    .package = "odiffr"
  )

  red <- create_test_image(10, 10, "red")
  blue <- create_test_image(10, 10, "blue")
  on.exit(unlink(c(red, blue)), add = TRUE)
  pairs <- data.frame(img1 = c(red, red, red), img2 = c(red, blue, red))

  for (parallel in c(FALSE, TRUE)) {
    local_reset_false_match_warning()
    withr::local_options(mc.cores = 2)
    warnings <- character()
    res <- withCallingHandlers(
      compare_images_batch(pairs, parallel = parallel),
      warning = function(w) {
        warnings <<- c(warnings, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    )
    expect_length(grep("odiff 4.3.3 can", warnings), 1)
    expect_equal(res$match, c(TRUE, FALSE, TRUE))
  }
})

# odiff version in results ---------------------------------------------------

test_that("odiff_run() results record the odiff version", {
  skip_if_no_odiff()

  img <- create_test_image(10, 10, "red")
  on.exit(unlink(img), add = TRUE)

  result <- odiff_run(img, img)
  expect_equal(result$odiff_version, odiff_version())
  expect_match(result$odiff_version, "^[0-9]+\\.[0-9]+\\.[0-9]+$")
})

# Transparency -----------------------------------------------------------------

# Write a 10 x 10 PNG filled with one RGB or RGBA colour (0-255)
write_solid_png <- function(rgba, env = parent.frame()) {
  skip_if_not_installed("png")
  img <- array(0, dim = c(10, 10, length(rgba)))
  for (k in seq_along(rgba)) img[, , k] <- rgba[k] / 255
  path <- withr::local_tempfile(fileext = ".png", .local_envir = env)
  png::writePNG(img, path)
  path
}

test_that("pixels are compared after compositing onto white", {
  skip_if_no_odiff()

  white <- write_solid_png(c(255, 255, 255, 255))
  clear_black <- write_solid_png(c(0, 0, 0, 0))
  clear_red <- write_solid_png(c(255, 0, 0, 0))
  white_rgb <- write_solid_png(c(255, 255, 255))
  half_black <- write_solid_png(c(0, 0, 0, 128))
  grey <- write_solid_png(c(127, 127, 127, 255))
  black <- write_solid_png(c(0, 0, 0, 255))
  red <- write_solid_png(c(255, 0, 0, 255))
  half_red <- write_solid_png(c(255, 0, 0, 128))

  same <- function(a, b) compare_images(a, b, threshold = 0)$match

  # Fully transparent pixels match white, whatever their colour
  expect_true(same(white, clear_black))
  expect_true(same(white_rgb, clear_black))
  expect_true(same(clear_red, clear_black))
  # 50% black over white looks like grey 127
  expect_true(same(half_black, grey))
  # A transparency change that changes the composited colour is detected
  expect_false(same(black, clear_black))
  expect_false(same(red, half_red))
})

# Threshold ------------------------------------------------------------------------

test_that("threshold ignores grey shifts up to about 264 * threshold levels", {
  skip_if_no_odiff()

  base <- write_solid_png(c(128, 128, 128))
  counted <- function(shift, threshold) {
    other <- write_solid_png(rep(128 + shift, 3))
    !compare_images(base, other, threshold = threshold)$match
  }

  # Largest shift ignored: 26 levels at 0.1, 13 at 0.05, 2 at 0.01
  expect_false(counted(26, 0.1))
  expect_true(counted(27, 0.1))
  expect_false(counted(13, 0.05))
  expect_true(counted(14, 0.05))
  expect_false(counted(2, 0.01))
  expect_true(counted(3, 0.01))
  # Any change counts at threshold 0
  expect_true(counted(1, 0))
})

test_that("threshold 0.1 ignores a 16-level change in green", {
  skip_if_no_odiff()

  # #D95F02 against #D96F02
  orange <- write_solid_png(c(0xD9, 0x5F, 0x02))
  lighter <- write_solid_png(c(0xD9, 0x6F, 0x02))

  expect_true(compare_images(orange, lighter, threshold = 0.1)$match)
  expect_false(compare_images(orange, lighter, threshold = 0)$match)
})
