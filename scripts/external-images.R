# external-images.R: keeps local copies of the pictures the book borrows
# from Wikimedia Commons.
#
# index.Rmd runs this file at the start of every build. It downloads only what
# is missing in images/external/, so normally it does nothing. Commit the
# pictures together with the chapters: a book should still build, and still
# show its pictures, when another website is down or renames a file.
#
# The addresses below are also the list of sources. Author and licence of each
# picture are on its page at commons.wikimedia.org.

external_images <- c(
  "clock.svg"              = "b/b7/ClockIcon.svg",
  "time-zones.png"         = "thumb/8/88/World_Time_Zones_Map.png/1920px-World_Time_Zones_Map.png",
  "flag-china.png"         = "thumb/f/fa/Flag_of_the_People%27s_Republic_of_China.svg/1920px-Flag_of_the_People%27s_Republic_of_China.svg.png",
  "latitude-longitude.png" = "thumb/e/ef/FedStats_Lat_long.svg/1280px-FedStats_Lat_long.svg.png",
  "europe-650.jpg"         = "thumb/f/f8/Europe_around_650.jpg/1920px-Europe_around_650.jpg",
  "germany-shape.svg"      = "c/cb/Germany_shape.svg",
  "stork-colmar.jpg"       = "thumb/a/a2/Stork_bringing_baby_-_Colmar%2C_Alsace%2C_2016.05.18_%2835%29.jpg/1920px-Stork_bringing_baby_-_Colmar%2C_Alsace%2C_2016.05.18_%2835%29.jpg",
  "white-stork.jpg"        = "thumb/6/6e/Haikara_%28White_stork%29_%281%29_Koski_Tl._9.7.2015.jpg/1280px-Haikara_%28White_stork%29_%281%29_Koski_Tl._9.7.2015.jpg",
  "wikipedia-logo.png"     = "9/97/Wikipedia-logo_thue.png"
)

local({
  folder <- file.path("images", "external")
  dir.create(folder, recursive = TRUE, showWarnings = FALSE)
  target  <- file.path(folder, names(external_images))
  missing <- which(!file.exists(target))
  if (!length(missing)) return(invisible())

  # Wikimedia asks programs to say who they are.
  old <- options(HTTPUserAgent = "becoming-fluent-in-data.com (R, one-time download)")
  on.exit(options(old))

  for (i in missing) {
    # Download to a temporary name first, so that a broken download never
    # counts as a finished one.
    part <- paste0(target[i], ".part")
    ok <- tryCatch(
      utils::download.file(paste0("https://upload.wikimedia.org/wikipedia/commons/", external_images[i]),
                           part, mode = "wb", quiet = TRUE) == 0,
      error = function(e) FALSE, warning = function(w) FALSE)
    if (!ok || file.size(part) == 0) {
      unlink(part)
      stop("Could not download ", names(external_images)[i], " from Wikimedia Commons.\n",
           "Check the internet connection and render again, or save the picture by hand as\n  ",
           target[i], call. = FALSE)
    }
    file.rename(part, target[i])
    Sys.sleep(1)
  }
})
