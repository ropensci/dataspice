#' Write spice
#'
#' Write out your metadata as a dataspice JSON-LD document
#'
#' @param path location of metadata files
#' @param ... additional arguments to [jsonlite::toJSON()]
#'
#' @return A JSON-LD file at the path specified
#' @export
#' @importFrom readr read_csv
#' @importFrom purrr pmap
#' @importFrom dplyr rename
#' @examples
#' \dontrun{
#' # First create your metadata templates
#' create_spice()
#'
#' # Then fill in the template files however you like
#'
#' # Then write out your dataspice file
#' write_spice()
#' }
write_spice <- function(path = file.path("data", "metadata"), ...) {

  biblio <- readr::read_csv(
    file.path(path, "biblio.csv"),
    col_types = readr::cols())
  attributes <- readr::read_csv(
    file.path(path, "attributes.csv"),
    col_types = readr::cols())
  access <- readr::read_csv(
    file.path(path, "access.csv"),
    col_types = readr::cols())
  creators <- readr::read_csv(
    file.path(path, "creators.csv"),
    col_types = readr::cols())

  # Validate the CSVs
  validate_biblio(biblio)
  validate_attributes(attributes)
  validate_access(access)
  validate_creators(creators)

  #fileName,name,contentUrl,encodingFormat
  access <- access[ !names(access)=="fileName" ]

  distribution <- purrr::pmap(access,
    function(name = NULL, contentUrl = NULL, encodingFormat = NULL) {
    list(type = "DataDownload",
         name = name,
         contentUrl = contentUrl,
         encodingFormat = encodingFormat)
  })

  attributes <- attributes[ !names(attributes)=="fileName" ]
  attributes <- dplyr::rename(attributes, name = variableName)
  attributes <- dplyr::distinct(attributes)

  variableMeasured <-
    purrr::pmap(attributes,
                PropertyValue)

  authors <- purrr::pmap(creators, Person)


  # eml_to_spice() only writes the columns present in the source EML.
  # Use exact lookup so missing optional columns return NULL.
  keywords <- biblio[["keywords"]]
  biblio_keywords <- NULL
  if (!is.null(keywords) && !is.na(keywords)) {
    biblio_keywords <- strsplit(as.character(keywords), ", ")[[1]]
  }

  bounds <- c(biblio[["northBoundCoord"]], biblio[["eastBoundCoord"]],
              biblio[["southBoundCoord"]], biblio[["westBoundCoord"]])
  geo <- NULL
  if (length(bounds) == 4 && !anyNA(bounds)) {
    geo <- list(type = "GeoShape", box = paste(bounds, collapse = " "))
  }
  name <- biblio[["geographicDescription"]]
  place <- NULL
  if (!is.null(geo) || any(!is.na(name))) {
    place <- purrr::compact(list(type = "Place",
                                name = name,
                                geo = geo))
  }

  start <- biblio[["startDate"]]
  end <- biblio[["endDate"]]
  period <- NULL
  if (any(!is.na(start))) {
    # eml_to_spice() stores a singleDateTime in startDate.
    period <- as.character(start)
  }
  if (any(!is.na(end))) {
    if (is.null(period)) period <- ".."
    period <- paste(period, end, sep = "/")
  }

  Dataset <- list(
    type = "Dataset",
    name = biblio[["title"]],
    creator = authors,
    description = biblio[["description"]],
    datePublished = biblio[["datePublished"]],
    keywords = biblio_keywords,
    funder = biblio[["funder"]],
    temporalCoverage = period,
    license = biblio[["license"]],
    spatialCoverage = place,
    variableMeasured = variableMeasured,
    distribution = distribution)

  write_jsonld(purrr::compact(Dataset), file.path(path, "dataspice.json"))


}
