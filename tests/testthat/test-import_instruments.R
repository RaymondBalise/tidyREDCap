# Tests for the import_instruments against the import from data returned by 
#   REDCapR
# Ray Balise and Gabriel Odom 
# 2023-02-10

library(testthat)

######  Setup  ######
target <- structure(
  list(
    record_id = structure(
      c(1, 2, 3, 4, 5), 
      # 01.12.2026: REDCapR >= 1.2.0 returns tibbles instead of data.frames.
      # Tibbles handle attributes differently than data.frames, causing the 
      # 'labelled' class and 'label' attribute to be stripped during data 
      # processing. Removed these attributes from test fixture to match actual
      # REDCapR output behavior in tibble format.
      # See: https://github.com/OuhscBbmc/REDCapR/releases/tag/v1.2.0 (#415)
      # label = "Study ID", 
      # class = c("labelled", "numeric")
      class = c("numeric")
    ), 
    name_first = structure(
      c(
        "Nutmeg", "Tumtum", "Marcus", "Trudy", "John Lee"
      ),
      label = "First Name", class = c(
        "labelled",
        "character"
      )
    ), 
    name_last = structure(
      c(
      "Nutmouse", "Nutmouse", "Wood", "DAG", "Walker"
    ), label = "Last Name", class = c(
      "labelled",
      "character"
    )), address = structure(c(
      "14 Rose Cottage St.\nKenning UK, 323232",
      "14 Rose Cottage Blvd.\nKenning UK 34243",
      "243 Hill St.\nGuthrie OK 73402",
      "342 Elm\nDuncanville TX, 75116",
      "Hotel Suite\nNew Orleans LA, 70115"
    ), label = "Street, City, State, ZIP", class = c(
      "labelled",
      "character"
    )), telephone = structure(c(
      "(405) 321-1111", "(405) 321-2222",
      "(405) 321-3333", "(405) 321-4444", "(405) 321-5555"
    ), label = "Phone number", class = c(
      "labelled",
      "character"
    )), email = structure(c(
      "nutty@mouse.com", "tummy@mouse.comm",
      "mw@mwood.net", "peroxide@blonde.com", "left@hippocket.com"
    ), label = "E-mail", class = c(
      "labelled",
      "character"
    )), dob = structure(c(
      12294, 12121, -13051, -6269,
      -5375
    ), class = c("labelled", "Date"), label = "Date of birth"),
    age = structure(c(11, 11, 80, 61, 59), label = "Age (years)", class = c(
      "labelled",
      "numeric"
    )), sex = structure(c(
      "Female", "Male", "Male",
      "Female", "Male"
    ), label = "Gender", class = c(
      "labelled",
      "character"
    )), demographics_complete = structure(c(
      "Complete",
      "Complete", "Complete", "Complete", "Complete"
    ), label = "Complete?...10", class = c(
      "labelled",
      "character"
    ))
  ),
  row.names = c(NA, -5L), class = c("tbl_df", "tbl", "data.frame")
)

# creates demographics
tidyREDCap::import_instruments(
  "https://redcap-dev-2.ouhsc.edu/redcap/api/",
  "9A068C425B1341D69E83064A2D273A70"
)



######  Tests  ######
test_that("import works", {
  if (packageVersion("REDCapR") <= "1.1.0") {
    expect_equal(demographics, target, ignore_attr = TRUE)
  } else {
    expect_equal(demographics, target)
  }
})

test_that("import_instruments() keeps late non-missing values by default", {
  csv_20k <- paste(
    c(
      "record_id,late_text,demographics_complete",
      paste0(1:1005, ",,Complete"),
      "1006,hello,Complete",
      paste0(1007:20000, ",,Complete")
    ),
    collapse = "\n"
  )

  run_with_guess_max <- function(...) {
    out_env <- new.env(parent = emptyenv())
    testthat::local_mocked_bindings(
      redcap_project_info_read = function(...) list(success = TRUE),
      redcap_metadata_read = function(...) {
        list(
          data = tibble::tibble(
            field_name = c("record_id", "late_text"),
            form_name = "demographics"
          )
        )
      },
      redcap_read = function(...) {
        list(
          data = tibble::tibble(
            `Record ID` = 1,
            `Late text` = NA_character_,
            `Complete?` = "Complete"
          )
        )
      },
      kernel_api = function(...) {
        list(
          success = TRUE,
          status_code = 200L,
          elapsed_seconds = 0.1,
          raw_text = csv_20k,
          regex_empty = "^$"
        )
      },
      .package = "REDCapR"
    )

    suppressMessages(
      tidyREDCap::import_instruments(
        "https://example.org/api/",
        "00000000000000000000000000000000",
        envir = out_env,
        ...
      )
    )
    out_env$demographics
  }

  res_default <- run_with_guess_max()
  expect_true("character" %in% class(res_default$late_text))
  expect_equal(as.character(res_default$late_text[1006]), "hello")

  res_20k <- run_with_guess_max(guess_max = 20000)
  expect_true("character" %in% class(res_20k$late_text))
  expect_equal(as.character(res_20k$late_text[1006]), "hello")

  # A smaller value reaches REDCapR, which then guesses from the first rows only
  res_1k <- run_with_guess_max(guess_max = 1000)
  expect_false("character" %in% class(res_1k$late_text))
})


