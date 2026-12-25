# ---------------------------------------------------------------------------
#  methods-index.R: collects the terms for the page "Methods at a Glance"
#  (L00-00-methods-at-a-glance.Rmd). It reads the chapters themselves at every
#  build, so the page never has to be written by hand.
#
#  Where the entries come from
#
#  1. Sections: every ## heading with the line in its .analysis-subtitle.
#  2. Definition boxes: the first bold term in a .defbox becomes an entry.
#     A new box appears by itself. If the box has an ID, such as
#         :::: {.defbox #def-roc-curve}
#     the link leads to the box, otherwise to the heading above it.
#  3. data/methods-index.csv: other names, abbreviations, and terms without a
#     box. One line per term:   term, also, target
#     `target` is the ID of a heading, a box, or a [phrase]{#an-id}.
#     Lines that point to a box replace its automatic entry.
# ---------------------------------------------------------------------------

# Turn a heading into the ID pandoc would give it
index_slug <- function(x) {
  x <- tolower(gsub("[^[:alnum:] _.-]", "", x))
  sub("^[^[:alpha:]]+", "", gsub(" +", "-", trimws(x)))
}

# Read one file and replace every child chunk by the child itself
index_read <- function(file) {
  lines <- readLines(file, encoding = "UTF-8", warn = FALSE)
  child <- "^```\\{r.*child *= *['\"]([^'\"]+)['\"].*$"
  unlist(lapply(lines, function(l) if (grepl(child, l)) c(index_read(sub(child, "\\1", l)), "```{r}") else l))
}

methods_index <- function(list_file = file.path("data", "methods-index.csv")) {

  lines <- unlist(lapply(yaml::read_yaml("_bookdown.yml")$rmd_files, index_read))

  sections <- list(); anchors <- list(); boxes <- list()
  chapter <- 0; section <- 0; number <- ""; page <- "index.html"; chapter_title <- ""
  heading <- ""; in_code <- FALSE; in_comment <- FALSE; in_yaml <- FALSE
  here <- 0                                    # position of the current section

  add_section <- function(level, title, id, number) {
    sections[[length(sections) + 1]] <<- data.frame(
      level = level, chapter = chapter_title, number = number, title = title,
      full = "", page = paste0(id, ".html"), progress = FALSE)
    here <<- length(sections)
    page <<- paste0(id, ".html")
  }
  add_anchor <- function(id) {
    if (is.null(anchors[[id]]))
      anchors[[id]] <<- list(section = here, order = i,
                             link = if (paste0(id, ".html") == page) page else paste0(page, "#", id))
  }

  for (i in seq_along(lines)) {
    l <- lines[i]

    # skip the YAML header, code, and comments
    if (l == "---" && (i == 1 || in_yaml)) { in_yaml <- !in_yaml; next }
    if (in_yaml) next
    if (!in_comment && grepl("^\\s*```", l)) { in_code <- !in_code; next }
    if (in_code) next
    if (grepl("<!--", l, fixed = TRUE)) in_comment <- TRUE
    if (in_comment) { if (grepl("-->", l, fixed = TRUE)) in_comment <- FALSE; next }

    if (grepl("^#{1,4} \\S", l) && !grepl("^# \\(PART\\)", l)) {
      level    <- nchar(sub("^(#+).*", "\\1", l))
      title    <- trimws(sub("\\{[^}]*\\} *$", "", sub("^#+ ", "", l)))
      numbered <- !grepl("\\{[^}]*-\\} *$", l)
      heading  <- if (grepl("\\{#", l)) sub(".*\\{#([^ }]+).*", "\\1", l) else index_slug(title)
      if (level == 1) {
        if (numbered) { chapter <- chapter + 1; section <- 0 }
        number <- if (numbered) as.character(chapter) else ""
        chapter_title <- trimws(paste(number, title))
        add_section(1, title, heading, number)
        if (here == 1) sections[[1]]$page <- page <- "index.html"    # the first page of the book
      }
      if (level == 2) {
        if (numbered) section <- section + 1
        add_section(2, title, heading, if (numbered) paste0(chapter, ".", section) else "")
      }
      add_anchor(heading)
    }

    if (grepl("^::: \\{\\.analysis-subtitle\\}", l)) sections[[here]]$full <- lines[i + 1]
    if (grepl("^\\*\\*In progress\\.\\*\\*", l))     sections[[here]]$progress <- TRUE

    # IDs of boxes and of single phrases
    ids <- regmatches(l, gregexpr("(?<=[ {\\]]#|\\]\\{#)[a-z][a-z0-9-]*(?=[ }])", l, perl = TRUE))[[1]]
    if (grepl("^::::", l) || grepl("]{#", l, fixed = TRUE)) for (id in ids) add_anchor(id)

    if (grepl("^:::: \\{\\.defbox", l)) {
      end  <- i + which(lines[(i + 1):length(lines)] == "::::")[1]
      text <- paste(lines[i:end], collapse = " ")
      term <- regmatches(text, regexpr("(?<=\\*\\*)[^*]+(?=\\*\\*)", text, perl = TRUE))
      if (length(term)) {
        term <- sub("[.:]$", "", trimws(gsub(" *\\(?\\$[^$]*\\$\\)?", "", term)))
        boxes[[length(boxes) + 1]] <- data.frame(
          term = paste0(toupper(substr(term, 1, 1)), substring(term, 2)), also = "",
          target = if (length(ids)) ids[1] else heading)
      }
    }
  }

  sections <- do.call(rbind, sections)
  boxes    <- do.call(rbind, boxes)
  by_hand  <- sub("^\ufeff", "", readLines(list_file, encoding = "UTF-8", warn = FALSE))
  by_hand  <- read.csv(text = by_hand, encoding = "UTF-8", colClasses = "character")

  unknown <- setdiff(by_hand$target, names(anchors))
  if (length(unknown)) {
    stop("data/methods-index.csv points to IDs that no chapter has: ", paste(unknown, collapse = ", "), call. = FALSE)
  }

  has_id <- grepl("^def-", boxes$target)
  terms  <- rbind(by_hand, boxes[!(has_id & boxes$target %in% by_hand$target), ])
  terms  <- terms[terms$term != "", ]

  found         <- anchors[terms$target]
  terms$link    <- vapply(found, `[[`, "", "link")
  terms$section <- vapply(found, `[[`, 0, "section")
  terms$order   <- vapply(found, `[[`, 0, "order")
  terms <- terms[order(terms$order), ]
  terms <- terms[!duplicated(tolower(terms$term)), ]    # the first place in the book wins

  list(sections = sections, terms = terms)
}
