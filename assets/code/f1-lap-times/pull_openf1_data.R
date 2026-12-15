
env_or_default <- function(name, default) {
  value <- Sys.getenv(name, unset = "")
  if (nzchar(value)) value else default
}

BASE_URL <- "https://api.openf1.org/v1"
OUTPUT_DIR <- env_or_default("OPENF1_OUTPUT_DIR", file.path("DATA"))
YEARS <- as.integer(env_or_default("OPENF1_START_YEAR", "2023")):
  as.integer(env_or_default("OPENF1_END_YEAR", format(Sys.Date(), "%Y")))
SESSION_NAME <- env_or_default("OPENF1_SESSION_NAME", "Race")
LAP_NUMBER <- env_or_default("OPENF1_LAP_NUMBER", "1")

MEETING_KEY_FILTER <- env_or_default("OPENF1_MEETING_KEY", "")

REQUEST_DELAY_SECONDS <- 2.1
RETRIES <- 4

dir.create(OUTPUT_DIR, showWarnings = FALSE, recursive = TRUE)

url_encode <- function(x) {
  utils::URLencode(as.character(x), reserved = TRUE)
}

bind_rows_base <- function(frames) {
  frames <- frames[!vapply(frames, is.null, logical(1))]
  frames <- frames[vapply(frames, NROW, integer(1)) > 0]
  if (length(frames) == 0) return(data.frame())

  all_names <- unique(unlist(lapply(frames, names)))
  frames <- lapply(frames, function(df) {
    missing_names <- setdiff(all_names, names(df))
    for (nm in missing_names) df[[nm]] <- NA_character_
    df[all_names]
  })

  out <- do.call(rbind, frames)
  rownames(out) <- NULL
  out
}

openf1_csv <- function(endpoint, query = list()) {
  query <- query[!vapply(query, is.null, logical(1))]
  query$csv <- "true"

  query_string <- paste(
    paste(names(query), vapply(query, url_encode, character(1)), sep = "="),
    collapse = "&"
  )
  url <- paste0(BASE_URL, "/", endpoint, "?", query_string)

  for (attempt in seq_len(RETRIES)) {
    Sys.sleep(REQUEST_DELAY_SECONDS)
    tmp <- tempfile(fileext = ".csv")

    result <- tryCatch({
      utils::download.file(url, destfile = tmp, quiet = TRUE, mode = "wb")
      header <- if (file.exists(tmp)) readLines(tmp, n = 1, warn = FALSE) else ""
      if (length(header) == 0 || !grepl(",", header)) {
        api_message <- if (file.exists(tmp)) paste(readLines(tmp, warn = FALSE), collapse = " ") else ""
        stop("OpenF1 did not return CSV", if (nzchar(api_message)) paste0(": ", api_message) else "")
      }
      utils::read.csv(
        tmp,
        stringsAsFactors = FALSE,
        colClasses = "character",
        na.strings = c("", "NA", "null")
      )
    }, error = function(e) e)

    unlink(tmp)
    if (!inherits(result, "error")) return(result)

    if (attempt == RETRIES) {
      stop("Request failed for ", url, ": ", conditionMessage(result), call. = FALSE)
    }
    Sys.sleep(REQUEST_DELAY_SECONDS * attempt)
  }
}

message("Downloading ", SESSION_NAME, " sessions for ", min(YEARS), "-", max(YEARS), "...")
sessions <- bind_rows_base(lapply(YEARS, function(year) {
  openf1_csv("sessions", list(year = year, session_name = SESSION_NAME))
}))

sessions <- sessions[!is.na(sessions$session_key), , drop = FALSE]
if ("is_cancelled" %in% names(sessions)) {
  sessions <- sessions[tolower(sessions$is_cancelled) != "true", , drop = FALSE]
}
session_dates <- as.Date(substr(sessions$date_start, 1, 10))
sessions <- sessions[!is.na(session_dates) & session_dates <= Sys.Date(), , drop = FALSE]
if (nzchar(MEETING_KEY_FILTER)) {
  sessions <- sessions[sessions$meeting_key == MEETING_KEY_FILTER, , drop = FALSE]
}
sessions <- sessions[order(sessions$date_start), , drop = FALSE]
if (nrow(sessions) == 0) stop("No sessions matched the configured filters.", call. = FALSE)

message("Downloading lap ", LAP_NUMBER, " records for ", nrow(sessions), " sessions...")
lap_records <- bind_rows_base(lapply(sessions$session_key, function(session_key) {
  openf1_csv("laps", list(session_key = session_key, lap_number = LAP_NUMBER))
}))

write.csv(sessions, file.path(OUTPUT_DIR, "openf1_race_sessions.csv"), row.names = FALSE, na = "")
write.csv(lap_records, file.path(OUTPUT_DIR, "openf1_lap1_all_drivers.csv"), row.names = FALSE, na = "")

message("Done.")
message("Race sessions: ", nrow(sessions))
message("Lap ", LAP_NUMBER, " records: ", nrow(lap_records))
message("Output written to ", normalizePath(OUTPUT_DIR, winslash = "/"))
