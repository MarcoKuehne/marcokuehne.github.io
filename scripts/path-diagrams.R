## ---------------------------------------------------------------------------
##  Path-diagram helpers for the chapter Reveal (sections 'Hidden Causes' and
##  'Testing Factors'). Pure ggplot2; every layout is specified by hand, so
##  nothing is left to an auto-layout engine.
##  Preview a diagram: source this file, then type e.g. lv_one().
## ---------------------------------------------------------------------------

## ---- geometry helpers -------------------------------------------------------
.ellipse <- function(x, y, rx, ry, id, n = 90) {
  t <- seq(0, 2*pi, length.out = n)
  data.frame(id = id, x = x + rx*cos(t), y = y + ry*sin(t))
}
.rect <- function(x, y, w, h, id) {
  data.frame(id = id,
             x = x + c(-w, w, w, -w), y = y + c(-h, -h, h, h))
}
## shorten a segment so the arrow stops at the node border, not at its centre
.trim <- function(x0, y0, x1, y1, r0, r1) {
  dx <- x1 - x0; dy <- y1 - y0; L <- sqrt(dx^2 + dy^2)
  if (L == 0) return(c(x0, y0, x1, y1))
  c(x0 + dx/L*r0, y0 + dy/L*r0, x1 - dx/L*r1, y1 - dy/L*r1)
}

## ---- node / edge constructors ----------------------------------------------
obs <- function(id, x, y, label = id)
  data.frame(id = id, x = x, y = y, label = label, kind = "obs",
             stringsAsFactors = FALSE)
lat <- function(id, x, y, label = id)
  data.frame(id = id, x = x, y = y, label = label, kind = "lat",
             stringsAsFactors = FALSE)

## both constructors return the SAME columns, so rbind() always works
load_ <- function(from, to)
  data.frame(from = from, to = to, kind = "load", curv = NA_real_,
             stringsAsFactors = FALSE)
cov_  <- function(from, to, curv = -0.35)
  data.frame(from = from, to = to, kind = "cov", curv = curv,
             stringsAsFactors = FALSE)

## ---- the renderer -----------------------------------------------------------
RX <- 0.30; RY <- 0.17     # latent ellipse half-axes
BW <- 0.26; BH <- 0.16     # observed box half-width / half-height

lv_plot <- function(nodes, edges, title = NULL, subtitle = NULL,
                    accent = NULL, xpad = 0.55, ypad = 0.4) {

  shapes <- do.call(rbind, lapply(seq_len(nrow(nodes)), function(i) {
    n <- nodes[i, ]
    if (n$kind == "lat") .ellipse(n$x, n$y, RX, RY, n$id)
    else                 .rect(n$x, n$y, BW, BH, n$id)
  }))
  shapes$kind <- nodes$kind[match(shapes$id, nodes$id)]

  ld <- edges[edges$kind == "load", , drop = FALSE]
  seg <- NULL
  if (nrow(ld)) {
    seg <- do.call(rbind, lapply(seq_len(nrow(ld)), function(i) {
      a <- nodes[nodes$id == ld$from[i], ]; b <- nodes[nodes$id == ld$to[i], ]
      r0 <- if (a$kind == "lat") RY else BH
      r1 <- if (b$kind == "lat") RY else BH
      p  <- .trim(a$x, a$y, b$x, b$y, r0 + .02, r1 + .06)
      data.frame(x = p[1], y = p[2], xend = p[3], yend = p[4],
                 hl = !is.null(accent) && paste(ld$from[i], ld$to[i]) %in% accent)
    }))
  }

  cv <- edges[edges$kind == "cov", , drop = FALSE]

  g <- ggplot() +
    ## loadings
    { if (!is.null(seg))
      geom_segment(data = seg,
                   aes(x, y, xend = xend, yend = yend,
                       colour = hl, linewidth = hl),
                   arrow = grid::arrow(length = grid::unit(0.16, "cm"), type = "closed"),
                   lineend = "round", show.legend = FALSE) } +
    scale_colour_manual(values = c("FALSE" = "grey25", "TRUE" = "#c06a1c")) +
    scale_linewidth_manual(values = c("FALSE" = 0.42, "TRUE" = 0.9)) +
    ## covariances
    { if (nrow(cv)) lapply(seq_len(nrow(cv)), function(i) {
        a <- nodes[nodes$id == cv$from[i], ]; b <- nodes[nodes$id == cv$to[i], ]
        geom_curve(data = data.frame(x = a$x, y = a$y + RY, xend = b$x, yend = b$y + RY),
                   aes(x, y, xend = xend, yend = yend),
                   curvature = cv$curv[i], colour = "grey25", linewidth = 0.42,
                   arrow = grid::arrow(length = grid::unit(0.14, "cm"), ends = "both", type = "open"))
      }) } +
    ## nodes
    geom_polygon(data = shapes, aes(x, y, group = id, fill = kind),
                 colour = "grey20", linewidth = 0.42) +
    scale_fill_manual(values = c(obs = "grey94", lat = "white"), guide = "none") +
    geom_text(data = nodes, aes(x, y, label = label),
              size = 3.5, fontface = ifelse(nodes$kind == "lat", 3, 1),
              colour = "grey10") +
    coord_fixed(xlim = range(nodes$x) + c(-xpad, xpad),
                ylim = range(nodes$y) + c(-ypad, ypad), clip = "off") +
    labs(title = title, subtitle = subtitle) +
    theme_void(base_size = 11) +
    theme(plot.title    = element_text(face = "bold", size = 11, hjust = 0,
                                       margin = margin(b = 2)),
          plot.subtitle = element_text(size = 9.2, colour = "grey35", hjust = 0,
                                       margin = margin(b = 6)),
          plot.margin   = margin(6, 8, 6, 8))
  g
}

## ---- layouts ----------------------------------------------------------------
row_x <- function(n, span = 6.4) seq(-span/2, span/2, length.out = n)

## (0) the minimal ladder: 1, 2, 3, 4 indicators on one factor
lv_minimal <- function(k) {
  grid4 <- seq(-2.4, 2.4, length.out = 4)          # always the same 4 slots ...
  xs    <- grid4[seq_len(k)]; xs <- xs - mean(xs)  # ... k of them, centred
  pad   <- (2.4 - max(abs(xs))) + 0.55             # so every panel shares one window
  nodes <- rbind(lat("F", 0, 2.4, "F"),
                 do.call(rbind, lapply(seq_len(k),
                        function(i) obs(paste0("x", i), xs[i], 0))))
  edges <- do.call(rbind, lapply(seq_len(k), function(i) load_("F", paste0("x", i))))
  info <- c("df = \u22122: impossible",
            "df = \u22121: impossible",
            "df = 0: always fits",
            "df = 2: can fail")[k]
  lv_plot(nodes, edges,
          title = paste0("(", letters[k], ") ", k,
                         if (k == 1) " indicator" else " indicators"),
          subtitle = info, xpad = pad)
}

## (1) one common factor
lv_one <- function() {
  xs <- row_x(9)
  nodes <- rbind(lat("F", 0, 3.2),
                 do.call(rbind, lapply(1:9, function(i) obs(paste0("x", i), xs[i], 0))))
  lv_plot(nodes, do.call(rbind, lapply(1:9, function(i) load_("F", paste0("x", i)))),
          NULL, NULL)
}

## (2) correlated factors  (3) cross-loading
lv_corr <- function(cross = FALSE) {
  xs <- row_x(9); fx <- c(-2.3, 0, 2.3)
  nodes <- rbind(do.call(rbind, lapply(1:3, function(k) lat(paste0("F", k), fx[k], 2.9))),
                 do.call(rbind, lapply(1:9, function(i) obs(paste0("x", i), xs[i], 0))))
  e <- do.call(rbind, lapply(1:3, function(k)
        do.call(rbind, lapply(((k-1)*3+1):(k*3), function(i)
          load_(paste0("F", k), paste0("x", i))))))
  e <- rbind(e, cov_("F1", "F2"), cov_("F2", "F3"), cov_("F1", "F3", -0.3))
  if (cross) {
    e <- rbind(e, load_("F1", "x9"))
    lv_plot(nodes, e, NULL, NULL, accent = "F1 x9", ypad = 0.95)
  } else {
    lv_plot(nodes, e, NULL, NULL, ypad = 0.95)
  }
}

## (4) second-order
lv_second <- function() {
  xs <- row_x(9); fx <- c(-2.3, 0, 2.3)
  nodes <- rbind(lat("G", 0, 5.6),
                 do.call(rbind, lapply(1:3, function(k) lat(paste0("F", k), fx[k], 2.9))),
                 do.call(rbind, lapply(1:9, function(i) obs(paste0("x", i), xs[i], 0))))
  e <- do.call(rbind, lapply(1:3, function(k)
        do.call(rbind, lapply(((k-1)*3+1):(k*3), function(i)
          load_(paste0("F", k), paste0("x", i))))))
  e <- rbind(e, do.call(rbind, lapply(1:3, function(k) load_("G", paste0("F", k)))))
  lv_plot(nodes, e, NULL, NULL)
}

## (5) bifactor
lv_bifactor <- function() {
  xs <- row_x(9); fx <- c(-2.3, 0, 2.3)
  nodes <- rbind(do.call(rbind, lapply(1:3, function(k) lat(paste0("S", k), fx[k], 2.9))),
                 do.call(rbind, lapply(1:9, function(i) obs(paste0("x", i), xs[i], 0))),
                 lat("G", 0, -2.9))
  e <- do.call(rbind, lapply(1:3, function(k)
        do.call(rbind, lapply(((k-1)*3+1):(k*3), function(i)
          load_(paste0("S", k), paste0("x", i))))))
  e <- rbind(e, do.call(rbind, lapply(1:9, function(i) load_("G", paste0("x", i)))))
  lv_plot(nodes, e, NULL, NULL)
}

## (6) correlated own parts: a double arrow below two indicators
lv_twins <- function() {
  g <- lv_corr(FALSE); xs <- row_x(9)
  g + geom_curve(data = data.frame(x = xs[7], xend = xs[8], y = -BH - 0.03, yend = -BH - 0.03),
                 aes(x, y, xend = xend, yend = yend), curvature = 0.9, colour = "#c06a1c", linewidth = 0.9,
                 arrow = grid::arrow(length = grid::unit(0.14, "cm"), ends = "both", type = "closed"))
}

## ---- a model with names and numbers, factors left, tests right ---------------
## loads: data.frame(factor, test, value, extra); value = NA hides the number,
## extra = TRUE draws the arrow in orange. phi: correlations 1-2, 2-3, 1-3.
lv_named <- function(factors, tests, loads, phi = NULL, ghost = FALSE) {
  fy <- c(8, 5, 2); ty <- 9:1; names(fy) <- factors; names(ty) <- tests
  tip <- grid::arrow(length = grid::unit(0.18, "cm"), type = "closed")
  loads$y <- fy[loads$factor]; loads$yend <- ty[loads$test]
  loads$col <- ifelse(loads$extra, "#c06a1c", "#2f6db5")
  at <- ifelse(loads$extra, 0.6, 0.66)
  loads$tx <- 2.75 + (5.9 - 2.75) * at; loads$tyy <- loads$y + (loads$yend - loads$y) * at
  all <- expand.grid(factor = factors, test = tests, stringsAsFactors = FALSE)
  all <- all[!paste(all$factor, all$test) %in% paste(loads$factor, loads$test), ]
  all$y <- fy[all$factor]; all$yend <- ty[all$test]
  g <- ggplot()
  if (ghost) g <- g + geom_segment(data = all, aes(x = 2.75, xend = 5.9, y = y, yend = yend), colour = "grey72", linetype = "22", linewidth = 0.4)
  g <- g + geom_segment(data = loads, aes(x = 2.75, xend = 5.9, y = y, yend = yend, colour = col), arrow = tip, linewidth = 1) + scale_colour_identity()
  num <- loads[!is.na(loads$value), ]
  if (nrow(num)) g <- g + geom_rect(data = num, aes(xmin = tx - 0.2, xmax = tx + 0.2, ymin = tyy - 0.17, ymax = tyy + 0.17), fill = "white") +
    geom_text(data = num, aes(tx, tyy, label = sub("^0", "", sprintf("%.2f", value))), size = 4.2)
  arcs <- data.frame(y = c(7.75, 4.75, 7.9), yend = c(5.25, 2.25, 2.1), curv = c(0.35, 0.35, 0.55))
  for (i in 1:3) g <- g + geom_curve(data = arcs[i, ], aes(x = 1.12, xend = 1.12, y = y, yend = yend), curvature = arcs$curv[i], colour = "grey40", linewidth = 0.7,
                                    arrow = grid::arrow(length = grid::unit(0.15, "cm"), type = "closed", ends = "both"))
  if (!is.null(phi)) {
    ph <- data.frame(x = c(0.79, 0.79, -0.05), y = c(6.5, 3.5, 5), l = sub("^0", "", sprintf("%.2f", phi)))
    g <- g + geom_rect(data = ph, aes(xmin = x - 0.2, xmax = x + 0.2, ymin = y - 0.19, ymax = y + 0.19), fill = "white") +
      geom_text(data = ph, aes(x, y, label = l), size = 4.2)
  }
  g + geom_point(data = data.frame(y = fy), aes(1.95, y), size = 29, shape = 21, fill = "#dbe8f7", colour = "#2f6db5", stroke = 0.9) +
    geom_text(data = data.frame(y = fy, l = factors), aes(1.95, y, label = l), size = 4.4, fontface = "italic") +
    geom_rect(data = data.frame(y = ty), aes(xmin = 6, xmax = 8, ymin = y - 0.36, ymax = y + 0.36), fill = "grey93", colour = "grey30") +
    geom_text(data = data.frame(y = ty, l = tests), aes(7, y, label = l), size = 4.4) +
    coord_cartesian(xlim = c(-0.7, 8.1), ylim = c(0.6, 9.4)) + theme_void()
}
