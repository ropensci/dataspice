context("crosswalks")

test_that("test crosswalk_datetime", {
  expect_equal(
    crosswalk_datetime("FOO"),
    list(calendarDate = "FOO", time = NULL)
  )
  expect_equal(
    crosswalk_datetime("1990"),
    list(calendarDate = "1990", time = NULL)
  )
  expect_equal(
    crosswalk_datetime("1990-01-01"),
    list(calendarDate = "1990-01-01", time = NULL)
  )
  expect_equal(
    crosswalk_datetime("1990-01-01 00:00:00"),
    list(calendarDate = "1990-01-01", time = "00:00:00")
  )
  expect_equal(
    crosswalk_datetime("1990-01-01T00:00:00.000Z"),
    list(calendarDate = "1990-01-01", time = "00:00:00.000Z")
  )
})

test_that("a basic crosswalk succeeds", {
  spice <- system.file(
    file.path("examples", "annual-escapement.json"),
    package = "dataspice"
  )
  expect_warning(spice_to_eml(spice))
})

test_that("you get an warning when you try to crosswalk a non-existent term", {
  expect_warning(crosswalk(list(), "foobar"))
})

test_that("crosswalk variables works", {
  # From disk
  spice <- system.file(
    file.path("examples", "annual-escapement.json"),
    package = "dataspice"
  )
  expect_is(crosswalk_variables(spice), "data.frame")

  # From memory
  spice <- jsonlite::read_json(
    system.file(
      file.path("examples", "annual-escapement.json"),
      package = "dataspice"
    )
  )
  expect_is(crosswalk_variables(spice), "data.frame")
})

test_that("crosswalking a creator warnings when missing a type", {
  expect_warning(crosswalk_creator(list("name" = "foo")))
})

test_that("crosswalking creators works", {
  expect_is(crosswalk_creator(list("name" = "foo", "type" = "Person")), "list")
  expect_is(crosswalk_creator(
    list("name" = "foo", "type" = "Organization")
  ), "list")
})

test_that("crosswalking a creator with an unknown type errors", {
  expect_warning(crosswalk_creator(list("name" = "foo", "type" = "Foo")))
})

test_that("temporal coverage keeps both ends of the interval", {
  doc <- list(temporalCoverage = "1921-01-01 08:00:00/2017-01-02T09:30:00Z")
  eml <- spice_to_eml(doc)
  dates <- eml$dataset$coverage$temporalCoverage$rangeOfDates
  expect_equal(dates$beginDate$calendarDate, "1921-01-01")
  expect_equal(dates$beginDate$time, "08:00:00")
  expect_equal(dates$endDate$calendarDate, "2017-01-02")
  expect_equal(dates$endDate$time, "09:30:00Z")
})

test_that("a single date maps to singleDateTime", {
  doc <- list(temporalCoverage = "2020-02-29")
  coverage <- spice_to_eml(doc)$dataset$coverage$temporalCoverage
  expect_equal(coverage$singleDateTime$calendarDate, "2020-02-29")
  expect_null(coverage$rangeOfDates)
})

test_that("incomplete or multiple intervals are excluded with a warning", {
  intervals <- list("2001/", "../2005", "2001/NA", "2001/2005/2010",
                    c("2001/2005", "2006/2010"), NA_character_)
  for (value in intervals) {
    result <- expect_warning(
      crosswalk(list(temporalCoverage = value), "temporalCoverage"),
      "Failed to parse temporalCoverage"
    )
    expect_length(result, 0)
  }
})
