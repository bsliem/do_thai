# ============================================================
# FIX EPUB TIẾNG VIỆT CHO KINDLE
# Project: do_thai
#
# Chạy:
# source("R/fix_epub_kindle.R", encoding = "UTF-8")
#
# Kết quả:
# ten_sach.epub -> ten_sach_kindle.epub
# ============================================================

library(fs)

root <- getwd()

cat("\n============================================\n")
cat("FIX EPUB TIẾNG VIỆT CHO KINDLE\n")
cat("============================================\n")
cat("Project:", root, "\n\n")

# ------------------------------------------------------------
# Kiểm tra EPUB có phải ZIP/EPUB chuẩn
# ------------------------------------------------------------

is_real_epub <- function(file) {
  x <- tryCatch(
    utils::unzip(file, list = TRUE),
    error = function(e) NULL
  )

  !is.null(x) && nrow(x) > 0
}

# ------------------------------------------------------------
# Hàm sửa một EPUB
# ------------------------------------------------------------

fix_epub_kindle <- function(epub_file) {

  cat("\n--------------------------------------------\n")
  cat("Đang xử lý:\n")
  cat(basename(epub_file), "\n")
  cat("--------------------------------------------\n")

  if (!is_real_epub(epub_file)) {
    warning("Bỏ qua: file không phải EPUB chuẩn: ", basename(epub_file))
    return(invisible(NULL))
  }

  tmp <- tempfile("epub_kindle_")
  dir.create(tmp, recursive = TRUE)

  utils::unzip(epub_file, exdir = tmp)

  # ----------------------------------------------------------
  # CSS dành cho Kindle + tiếng Việt
  # ----------------------------------------------------------

  kindle_css <- paste0(
    "\n\n",
    "/* ===== Vietnamese Kindle fix ===== */\n",
    "html, body {\n",
    "  font-family: Georgia, \"Times New Roman\", serif !important;\n",
    "  font-kerning: normal !important;\n",
    "  font-variant-ligatures: normal !important;\n",
    "  letter-spacing: normal !important;\n",
    "  word-spacing: normal !important;\n",
    "  text-align: left !important;\n",
    "  line-height: 1.45 !important;\n",
    "}\n\n",

    "p, div, span, li, blockquote {\n",
    "  font-family: inherit !important;\n",
    "  letter-spacing: normal !important;\n",
    "  word-spacing: normal !important;\n",
    "}\n\n",

    "p {\n",
    "  margin-top: 0 !important;\n",
    "  margin-bottom: 0.55em !important;\n",
    "  text-indent: 1.2em;\n",
    "}\n\n",

    "h1, h2, h3, h4, h5, h6 {\n",
    "  font-family: Georgia, \"Times New Roman\", serif !important;\n",
    "  letter-spacing: normal !important;\n",
    "  word-spacing: normal !important;\n",
    "  text-align: left !important;\n",
    "  text-indent: 0 !important;\n",
    "}\n\n",

    "em, i {\n",
    "  font-style: italic;\n",
    "}\n\n",

    "strong, b {\n",
    "  font-weight: bold;\n",
    "}\n"
  )

  # ----------------------------------------------------------
  # Tìm CSS
  # ----------------------------------------------------------

  css_files <- list.files(
    tmp,
    pattern = "\\.css$",
    recursive = TRUE,
    full.names = TRUE,
    ignore.case = TRUE
  )

  if (length(css_files) > 0) {

    for (f in css_files) {

      txt <- readLines(
        f,
        warn = FALSE,
        encoding = "UTF-8"
      )

      # Xóa/cân bằng các thiết lập hay làm Kindle giãn chữ
      txt <- gsub(
        "letter-spacing\\s*:[^;}]*;?",
        "letter-spacing: normal;",
        txt,
        ignore.case = TRUE
      )

      txt <- gsub(
        "word-spacing\\s*:[^;}]*;?",
        "word-spacing: normal;",
        txt,
        ignore.case = TRUE
      )

      txt <- gsub(
        "text-align\\s*:\\s*justify\\s*;",
        "text-align: left;",
        txt,
        ignore.case = TRUE
      )

      writeLines(
        c(txt, kindle_css),
        f,
        useBytes = TRUE
      )
    }

  }

  # ----------------------------------------------------------
  # Chuẩn hóa XHTML / HTML sang UTF-8
  # ----------------------------------------------------------

  html_files <- list.files(
    tmp,
    pattern = "\\.(xhtml|html|htm)$",
    recursive = TRUE,
    full.names = TRUE,
    ignore.case = TRUE
  )

  for (f in html_files) {

    txt <- readLines(
      f,
      warn = FALSE,
      encoding = "UTF-8"
    )

    txt <- enc2utf8(txt)

    # --------------------------------------------------------
    # CLEAN PDF-CONVERTED EPUB
    # Bỏ thuviensach.vn + ghép các đoạn bị xuống hàng sai
    # --------------------------------------------------------

    whole <- paste(txt, collapse = "\n")

    # --------------------------------------------------------
    # Bỏ dòng / link thuviensach.vn
    # --------------------------------------------------------

    whole <- gsub(
      "<p[^>]*>\\s*(https?://)?(www\\.)?thuviensach\\.vn/?\\s*</p>",
      "",
      whole,
      ignore.case = TRUE,
      perl = TRUE
    )

    whole <- gsub(
      "(https?://)?(www\\.)?thuviensach\\.vn/?",
      "",
      whole,
      ignore.case = TRUE,
      perl = TRUE
    )

    # --------------------------------------------------------
    # Ghép đoạn bị cắt giữa câu do PDF -> EPUB
    #
    # Ví dụ:
    #   <p>các yếu</p>
    #   <p>tố tôn giáo...</p>
    #
    # thành:
    #   <p>các yếu tố tôn giáo...</p>
    #
    # Chỉ ghép khi đoạn sau bắt đầu bằng chữ thường.
    # Vì vậy tiêu đề/chương bắt đầu chữ hoa vẫn được giữ.
    # --------------------------------------------------------

    lower_vi <- paste0(
      "a-z",
      "àáạảãâầấậẩẫăằắặẳẵ",
      "èéẹẻẽêềếệểễ",
      "ìíịỉĩ",
      "òóọỏõôồốộổỗơờớợởỡ",
      "ùúụủũưừứựửữ",
      "ỳýỵỷỹđ"
    )

    pattern_join <- paste0(
      "</p>\\s*<p(?:\\s+[^>]*)?>\\s*",
      "([",
      lower_vi,
      "])"
    )

    repeat {

      old_whole <- whole

      whole <- gsub(
        pattern_join,
        " \\1",
        whole,
        perl = TRUE
      )

      if (identical(old_whole, whole)) {
        break
      }
    }

    # --------------------------------------------------------
    # Dọn khoảng trắng phát sinh
    # --------------------------------------------------------

    whole <- gsub(
      "[ \\t]+",
      " ",
      whole,
      perl = TRUE
    )

    whole <- gsub(
      " +([,.;:!?])",
      "\\1",
      whole,
      perl = TRUE
    )

    txt <- strsplit(
      whole,
      "\n",
      fixed = TRUE
    )[[1]]


    # Chuẩn hóa charset nếu có
    txt <- gsub(
      "charset=[A-Za-z0-9_-]+",
      "charset=UTF-8",
      txt,
      ignore.case = TRUE
    )

    writeLines(
      txt,
      f,
      useBytes = TRUE
    )
  }

  # ----------------------------------------------------------
  # Tạo EPUB mới
  # mimetype phải đứng đầu và không nén
  # ----------------------------------------------------------

  outfile <- file.path(
    dirname(epub_file),
    paste0(
      tools::file_path_sans_ext(basename(epub_file)),
      "_kindle.epub"
    )
  )

  if (file.exists(outfile)) {
    unlink(outfile)
  }

  oldwd <- getwd()
  on.exit(setwd(oldwd), add = TRUE)

  setwd(tmp)

  if (!file.exists("mimetype")) {
    warning("Không tìm thấy mimetype: ", basename(epub_file))
    return(invisible(NULL))
  }

  # File mimetype phải là file đầu tiên và không nén
  status1 <- system2(
    "zip",
    c(
      "-X0",
      shQuote(outfile),
      "mimetype"
    )
  )

  other_files <- list.files(
    ".",
    recursive = TRUE,
    all.files = TRUE,
    no.. = TRUE
  )

  other_files <- other_files[
    other_files != "mimetype" &
      !dir.exists(other_files)
  ]

  if (length(other_files) > 0) {

    status2 <- system2(
      "zip",
      c(
        "-Xr9D",
        shQuote(outfile),
        shQuote(other_files)
      )
    )
  }

  cat("\n✅ Đã tạo:\n")
  cat(outfile, "\n")

  invisible(outfile)
}

# ============================================================
# CHẠY TOÀN BỘ EPUB TRONG PROJECT
# ============================================================

epubs <- list.files(
  root,
  pattern = "\\.epub$",
  full.names = TRUE,
  ignore.case = TRUE
)

# Không xử lý lại file đã có hậu tố _kindle
epubs <- epubs[!grepl("_kindle\\.epub$", epubs, ignore.case = TRUE)]

if (length(epubs) == 0) {
  cat("Không tìm thấy file EPUB nào.\n")
} else {

  cat("Tìm thấy", length(epubs), "file EPUB:\n\n")
  cat(paste0("  - ", basename(epubs)), sep = "\n")
  cat("\n")

  results <- lapply(epubs, fix_epub_kindle)
}

cat("\n============================================\n")
cat("HOÀN TẤT\n")
cat("============================================\n")

kindle_files <- list.files(
  root,
  pattern = "_kindle\\.epub$",
  full.names = TRUE
)

if (length(kindle_files) > 0) {
  cat("\nFile dùng cho Kindle:\n")
  cat(paste0("  - ", kindle_files), sep = "\n")
  cat("\n")
}
