#' Check what tables/variables you have permission to export
#'
#' @description This function compares the metadata for a project and the 
#' variables that you are allowed to API export. It lets you know, for each 
#' form/table/instrument in a REDCap project, whether you can API export all 
#' the data, some of the data, or if the entire table is blocked from API 
#' exporting.
#' @param url The API URL for your instance of REDCap
#' @param token The API security token
#'
#' @return A tibble that had API access details on each the 
#' forms/tables/instruments in a REDCap projects.  Variables are the 
#' `form_name`, `n_fields` (the count of variables in the form), n_accessible 
#' (the count of variables you have API permission to export export), and a 
#' summary of the access (Full, Partial, No) in each table.
#' 
#' @importFrom REDCapR redcap_read_oneshot redcap_metadata_read
#' @importFrom stringr str_remove 
#' @importFrom dplyr filter mutate summarize case_when
#' @importFrom rlang .data
#' 
#' @export
#'
## @examples
#' \dontrun{
#' tidyREDCap::check_permissions(
#'   url = "https://redcap.miami.edu/api/", 
#'   token = keyring::key_get("mojito")  
#' )
#' }
check_permissions <- function(url, token) {
  
  
  ds_meta <- redcap_metadata_read(url, token, verbose = FALSE)$data
  ds_data <- redcap_read_oneshot(url, token, guess_type=FALSE, verbose = FALSE)$data
  
  # Checkbox fields come back as field___code; strip the suffix to match the dictionary.
  returned_fields <-
    colnames(ds_data) |>
    str_remove("___.+$") |>
    unique()
  
  ds_form_access <-
    ds_meta |>
    dplyr::filter(!.data$field_type %in% c("descriptive", "file")) |>
    dplyr::mutate(returned = .data$field_name %in% returned_fields) |>
    dplyr::summarize(
      n_fields     = dplyr::n(),
      n_accessible = sum(.data$returned),
      .by          = "form_name"
    ) |>
    dplyr::mutate(
      access = dplyr::case_when(
        .data$n_accessible == 0L            ~ "No access: table/instrument is listed in metadata, no data returned",
        .data$n_accessible < .data$n_fields ~ "Partial access: “Deidentified” or “Remove All Identifier Field” permission",
        .default = "Full access"
      ),
      access = factor(.data$access)
    ) |> 
    select(-.data$n_fields, -.data$n_accessible)
  
  ds_form_access
}
