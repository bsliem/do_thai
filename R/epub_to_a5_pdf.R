# ============================================================
# EPUB -> PDF A5
# Dùng cho sách tiếng Việt để in
#
# Chạy:
# source("R/epub_to_a5_pdf.R", encoding = "UTF-8")
# ============================================================

library(fs)

root <- getwd()
out_dir <- file.path(root, "output_a5")

# ------------------------------------------------------------
# Font Unicode đã test bằng XeLaTeX
# ------------------------------------------------------------

main_font <- "Arial Unicode MS"

cat("Font PDF:", main_font, "\n")


dir_create(out_dir)

# ------------------------------------------------------------
# Kiểm tra Pandoc
# ------------------------------------------------------------

pandoc <- Sys.which("pandoc")

if (pandoc == "") {
  stop("Không tìm thấy pandoc. Nếu dùng RStudio thường có thể dùng rmarkdown::pandoc_path().")
}

cat("Pandoc:", pandoc, "\n\n")

# ------------------------------------------------------------
# Chọn 2 file EPUB đã sửa
# ------------------------------------------------------------

books <- c(
  "do thai tap 1.epub",
  "do thai tap 2.epub"
)

books <- file.path(root, books)

missing <- books[!file.exists(books)]

if (length(missing) > 0) {
  stop(
    paste0(
      "Không tìm thấy:\n",
      paste(missing, collapse = "\n")
    )
  )
}

# ------------------------------------------------------------
# CSS cho bản in A5
# ------------------------------------------------------------

css_file <- file.path(out_dir, "print_a5.css")

css <- c(
  "@page {",
  "  size: A5 portrait;",
  "  margin-top: 16mm;",
  "  margin-bottom: 17mm;",
  "  margin-left: 18mm;",
  "  margin-right: 14mm;",
  "}",
  "",
  "html, body {",
  "  font-family: Georgia, \"Times New Roman\", serif;",
  "  font-size: 11pt;",
  "  line-height: 1.45;",
  "  color: #000;",
  "}",
  "",
  "body {",
  "  text-align: left;",
  "}",
  "",
  "p {",
  "  margin-top: 0;",
  "  margin-bottom: 0.45em;",
  "  text-indent: 1.2em;",
  "  orphans: 3;",
  "  widows: 3;",
  "}",
  "",
  "h1 {",
  "  font-size: 18pt;",
  "  text-align: center;",
  "  margin-top: 0;",
  "  margin-bottom: 1em;",
  "  page-break-before: always;",
  "  page-break-after: avoid;",
  "}",
  "",
  "h2 {",
  "  font-size: 15pt;",
  "  margin-top: 1.2em;",
  "  margin-bottom: 0.6em;",
  "  page-break-after: avoid;",
  "}",
  "",
  "h3 {",
  "  font-size: 12.5pt;",
  "  margin-top: 1em;",
  "  margin-bottom: 0.5em;",
  "  page-break-after: avoid;",
  "}",
  "",
  "h1 + p,",
  "h2 + p,",
  "h3 + p {",
  "  text-indent: 0;",
  "}",
  "",
  "img {",
  "  max-width: 100%;",
  "  height: auto;",
  "  page-break-inside: avoid;",
  "}",
  "",
  "blockquote {",
  "  margin-left: 1em;",
  "  margin-right: 1em;",
  "}",
  "",
  "table {",
  "  width: 100%;",
  "  border-collapse: collapse;",
  "  page-break-inside: avoid;",
  "}",
  "",
  "a {",
  "  color: black;",
  "  text-decoration: none;",
  "}",
  "",
  "#TOC {",
  "  page-break-after: always;",
  "}",
  "",
  "#TOC ul {",
  "  list-style: none;",
  "  padding-left: 0;",
  "}",
  "",
  "#TOC li {",
  "  margin-bottom: 0.25em;",
  "}"
)

writeLines(css, css_file, useBytes = TRUE)

# ------------------------------------------------------------
# Hàm convert 1 sách
# ------------------------------------------------------------

convert_one <- function(epub) {

  base <- tools::file_path_sans_ext(basename(epub))

  cat("\n============================================\n")
  cat("Đang xử lý:", basename(epub), "\n")
  cat("============================================\n")

  tmp <- tempfile("book_a5_")
  dir.create(tmp, recursive = TRUE)

  # EPUB -> HTML
  html_file <- file.path(tmp, paste0(base, ".html"))

  args_html <- c(
    shQuote(epub),
    "-f", "epub",
    "-t", "html5",
    "--standalone",
    "--toc",
    "--toc-depth=2",
    "--metadata", shQuote("lang=vi"),
    "--css", shQuote(css_file),
    "-o", shQuote(html_file)
  )

  status <- system2(
    pandoc,
    args_html
  )

  if (status != 0 || !file.exists(html_file)) {
    warning("Không tạo được HTML cho ", basename(epub))
    return(NULL)
  }

  # ----------------------------------------------------------
  # Dọn HTML
  # ----------------------------------------------------------

  txt <- readLines(
    html_file,
    warn = FALSE,
    encoding = "UTF-8"
  )

  txt <- enc2utf8(txt)

  whole <- paste(txt, collapse = "\n")

  # bỏ thuviensach.vn nếu còn sót
  whole <- gsub(
    "(https?://)?(www\\.)?thuviensach\\.vn/?",
    "",
    whole,
    ignore.case = TRUE,
    perl = TRUE
  )

  # tiêu đề mục lục
  whole <- sub(
    "<nav id=\"TOC\"",
    "<h1>Mục lục</h1>\\n<nav id=\"TOC\"",
    whole,
    fixed = FALSE
  )

  writeLines(
    enc2utf8(whole),
    html_file,
    useBytes = TRUE
  )

  # ----------------------------------------------------------
  # HTML -> PDF
  # Ưu tiên wkhtmltopdf nếu có
  # ----------------------------------------------------------

  outfile <- file.path(
    out_dir,
    paste0(base, " A5.pdf")
  )

  wk <- Sys.which("wkhtmltopdf")

  if (wk != "") {

    cat("Dùng wkhtmltopdf\n")

    status_pdf <- system2(
      wk,
      c(
        "--page-size", "A5",
        "--encoding", "UTF-8",
        "--margin-top", "16mm",
        "--margin-bottom", "17mm",
        "--margin-left", "18mm",
        "--margin-right", "14mm",
        "--footer-center", "[page]",
        "--footer-font-size", "8",
        "--enable-local-file-access",
        shQuote(html_file),
        shQuote(outfile)
      )
    )

  } else {

    # fallback: Pandoc + LaTeX
    cat("Không có wkhtmltopdf -> dùng Pandoc + LaTeX\n")

    status_pdf <- system2(
      pandoc,
      c(
        shQuote(epub),
        "-f", "epub",
        "--toc",
        "--toc-depth=2",
        "-V", shQuote("documentclass=article"),
        "-V", shQuote("papersize=a5"),
        "-V", shQuote("geometry:top=14mm"),
        "-V", shQuote("geometry:bottom=15mm"),
        "-V", shQuote("geometry:left=17mm"),
        "-V", shQuote("geometry:right=13mm"),
        "-V", shQuote("fontsize=11pt"),
        "-V", shQuote(paste0("mainfont=", main_font)),
        "-V", shQuote("indent=true"),
        "-V", shQuote("lang=vi"),
        "--lua-filter", shQuote(file.path(root, "R", "unicode_fix.lua")),
        "--include-in-header",
        shQuote(file.path(root, "R", "print_a5.tex")),
        "--pdf-engine=xelatex",
        "-o", shQuote(outfile)
      )
    )
  }

  if (status_pdf == 0 && file.exists(outfile)) {
    cat("✅ Đã tạo:\n", outfile, "\n")
  } else {
    warning("Không tạo được PDF: ", basename(outfile))
  }

  invisible(outfile)
}

# ------------------------------------------------------------
# Chạy 2 tập
# ------------------------------------------------------------

results <- lapply(books, convert_one)

cat("\n============================================\n")
cat("HOÀN TẤT\n")
cat("============================================\n\n")

print(
  list.files(
    out_dir,
    pattern = "\\.pdf$",
    full.names = TRUE
  )
)
