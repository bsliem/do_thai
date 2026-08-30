# do_thai – EPUB tiếng Việt cho Kindle

Project dùng R để sửa định dạng EPUB tiếng Việt nhằm đọc ổn định hơn trên Kindle.

## Vấn đề cần sửa

Một số EPUB cũ có CSS khiến Kindle:

- giãn khoảng cách giữa các từ;
- căn đều hai lề quá mạnh;
- xuống dòng bất thường;
- hiển thị font tiếng Việt không đẹp;
- kế thừa font nhúng cũ không tương thích Kindle.

Script sẽ ưu tiên:

- UTF-8;
- Georgia / Times New Roman;
- `letter-spacing: normal`;
- `word-spacing: normal`;
- `text-align: left`;
- line-height phù hợp cho Kindle.

## Cấu trúc project

```text
do_thai/
├── do_thai.Rproj
├── README.md
├── R/
│   └── fix_epub_kindle.R
├── cau chuyen do thai tap 1.epub
└── cau chuyen do thai tap 2.epub
```

## Chạy

Mở project `do_thai.Rproj`, sau đó chạy trong RStudio Console:

```r
source("R/fix_epub_kindle.R", encoding = "UTF-8")
```

Script tự tìm tất cả file `.epub` trong thư mục project.

Ví dụ:

```text
cau chuyen do thai tap 1.epub
```

sẽ tạo:

```text
cau chuyen do thai tap 1_kindle.epub
```

File gốc không bị thay đổi.

## Kiểm tra nhanh

```r
list.files(pattern = "\\.epub$")
```

Sau khi chạy:

```r
list.files(pattern = "_kindle\\.epub$")
```

## Lưu ý

Không nên chạy script trực tiếp lên file `_kindle.epub`; script tự bỏ qua các file đã xử lý.

---

# Hiểu script `fix_epub_kindle.R`

## Ý tưởng tổng quát

EPUB thực chất gần giống một file ZIP chứa:

- HTML/XHTML: nội dung sách;
- CSS: font, căn lề, khoảng cách chữ;
- hình ảnh;
- metadata;
- file `mimetype`;
- `content.opf` và mục lục.

Script làm theo quy trình:

```text
EPUB gốc
   ↓
unzip
   ↓
sửa CSS + UTF-8
   ↓
zip lại đúng chuẩn EPUB
   ↓
*_kindle.epub
```

## 1. `root <- getwd()`

```r
root <- getwd()
```

`getwd()` lấy thư mục project hiện tại.

Ví dụ:

```text
/Users/mac/Documents/do_thai
```

Nhờ vậy script không cần ghi cứng đường dẫn từng máy.

Mẹo nhớ:

> `getwd()` = get working directory.

## 2. Tìm tất cả EPUB

```r
epubs <- list.files(
  root,
  pattern = "\\.epub$",
  full.names = TRUE,
  ignore.case = TRUE
)
```

Ý nghĩa:

- `list.files()` = liệt kê file;
- `pattern = "\\.epub$"` = chỉ lấy file kết thúc bằng `.epub`;
- `full.names = TRUE` = lấy đường dẫn đầy đủ;
- `ignore.case = TRUE` = chấp nhận `.epub`, `.EPUB`, v.v.

Dấu `$` trong regex nghĩa là **cuối tên file**.

## 3. Không sửa lại file đã xử lý

```r
epubs <- epubs[
  !grepl("_kindle\\.epub$", epubs, ignore.case = TRUE)
]
```

`grepl()` kiểm tra chuỗi có khớp mẫu hay không.

Dấu `!` nghĩa là **NOT**.

Vì vậy:

```text
ten_sach.epub
```

được xử lý, còn:

```text
ten_sach_kindle.epub
```

được bỏ qua.

Mẹo nhớ:

> `grepl()` = GREP logical → trả TRUE/FALSE.

## 4. Kiểm tra EPUB chuẩn

```r
is_real_epub <- function(file) {
  x <- tryCatch(
    utils::unzip(file, list = TRUE),
    error = function(e) NULL
  )

  !is.null(x) && nrow(x) > 0
}
```

EPUB chuẩn về cơ bản là một ZIP.

`unzip(..., list = TRUE)` thử đọc danh sách file bên trong mà chưa cần bung ra.

`tryCatch()` giúp script không bị dừng nếu gặp file hỏng.

Nếu file đọc được và có nội dung thì trả `TRUE`.

Nếu không thì trả `FALSE`.

Đây là lý do file:

```text
cau chuyen do thai tap 1.epub
```

đã bị bỏ qua vì nó không phải EPUB/ZIP chuẩn.

## 5. Tạo thư mục tạm

```r
tmp <- tempfile("epub_kindle_")
dir.create(tmp, recursive = TRUE)
```

`tempfile()` tạo một đường dẫn tạm.

Script dùng thư mục này để bung EPUB mà không đụng tới file gốc.

## 6. Bung EPUB

```r
utils::unzip(epub_file, exdir = tmp)
```

`unzip()` giải nén EPUB vào thư mục tạm.

Sau bước này script có thể chỉnh:

```text
stylesheet.css
page_styles.css
index_split_001.html
content.opf
...
```

## 7. Tìm CSS

```r
css_files <- list.files(
  tmp,
  pattern = "\\.css$",
  recursive = TRUE,
  full.names = TRUE
)
```

`recursive = TRUE` rất quan trọng vì CSS có thể nằm trong thư mục con.

## 8. Sửa lỗi giãn chữ

Các EPUB cũ có thể chứa:

```css
letter-spacing: ...;
word-spacing: ...;
text-align: justify;
```

Trên Kindle, đặc biệt với tiếng Việt, `justify` đôi khi kéo khoảng trắng giữa các từ rất rộng.

Script thay bằng:

```css
letter-spacing: normal;
word-spacing: normal;
text-align: left;
```

Phần R dùng:

```r
gsub(...)
```

`gsub()` = tìm và thay thế tất cả.

Mẹo nhớ:

> `gsub()` = global substitution.

## 9. Ép font dễ đọc trên Kindle

Script thêm CSS:

```css
font-family: Georgia, "Times New Roman", serif !important;
```

Ý nghĩa:

1. ưu tiên Georgia;
2. nếu không có thì Times New Roman;
3. cuối cùng dùng font serif mặc định của máy.

`!important` giúp quy tắc mới thắng CSS cũ trong sách.

## 10. `letter-spacing` và `word-spacing`

```css
letter-spacing: normal !important;
word-spacing: normal !important;
```

- `letter-spacing`: khoảng cách giữa các ký tự;
- `word-spacing`: khoảng cách giữa các từ.

Hai dòng này đặc biệt hữu ích với lỗi chữ bị kéo giãn trên Kindle.

## 11. `text-align: left`

```css
text-align: left !important;
```

Không căn đều hai lề giúp Kindle không kéo khoảng trắng quá mức.

Đây là một trong những sửa đổi quan trọng nhất cho EPUB đang dùng.

## 12. Khoảng cách dòng

```css
line-height: 1.45 !important;
```

`line-height` là khoảng cách giữa hai dòng.

`1.45` giúp tiếng Việt dễ đọc hơn mà không quá thưa.

## 13. Thụt đầu dòng

```css
text-indent: 1.2em;
```

`text-indent` tạo thụt đầu dòng cho đoạn văn.

`em` là đơn vị tương đối theo kích thước chữ.

## 14. Chuẩn hóa UTF-8

```r
txt <- enc2utf8(txt)
```

UTF-8 hỗ trợ đầy đủ tiếng Việt:

```text
ă â đ ê ô ơ ư
á à ả ã ạ
ấ ầ ẩ ẫ ậ
ế ề ể ễ ệ
...
```

Đây là phần quan trọng để tránh lỗi encoding.

## 15. Sửa charset

```r
txt <- gsub(
  "charset=[A-Za-z0-9_-]+",
  "charset=UTF-8",
  txt,
  ignore.case = TRUE
)
```

Nếu HTML khai báo charset cũ, script chuyển sang:

```text
charset=UTF-8
```

## 16. Tạo tên file mới

```r
outfile <- file.path(
  dirname(epub_file),
  paste0(
    tools::file_path_sans_ext(basename(epub_file)),
    "_kindle.epub"
  )
)
```

Ví dụ:

```text
cau chuyen do thai tap 2.epub
```

thành:

```text
cau chuyen do thai tap 2_kindle.epub
```

`basename()` = lấy tên file.

`dirname()` = lấy thư mục.

`file_path_sans_ext()` = bỏ phần mở rộng `.epub`.

## 17. Vì sao `mimetype` phải zip riêng?

EPUB có một yêu cầu đặc biệt:

```text
mimetype
```

phải:

1. nằm đầu tiên trong file EPUB;
2. không được nén.

Vì vậy script chạy:

```r
system2(
  "zip",
  c("-X0", shQuote(outfile), "mimetype")
)
```

Sau đó mới thêm các file còn lại bằng:

```r
system2(
  "zip",
  c("-Xr9D", shQuote(outfile), shQuote(other_files))
)
```

Nếu chỉ zip tất cả theo cách thông thường, một số máy đọc sách có thể xem EPUB là không hợp lệ.

## 18. `lapply()` xử lý nhiều sách

```r
results <- lapply(epubs, fix_epub_kindle)
```

`lapply()` lấy từng EPUB trong danh sách rồi gọi:

```r
fix_epub_kindle()
```

Nghĩ đơn giản:

```text
sách 1 → fix
sách 2 → fix
sách 3 → fix
```

## 19. Lệnh dùng hàng ngày

Không cần nhớ toàn bộ code.

Chỉ cần nhớ:

```r
source("R/fix_epub_kindle.R", encoding = "UTF-8")
```

`source()` nghĩa là chạy toàn bộ code trong một file R.

## 20. Kiểm tra file đã tạo

```r
list.files(
  pattern = "_kindle\\.epub$",
  full.names = TRUE
)
```

File kết thúc bằng:

```text
_kindle.epub
```

là bản đã được xử lý.

## Tóm tắt để nhớ

```text
getwd()      → đang ở đâu?
list.files() → có những EPUB nào?
unzip()      → bung EPUB
gsub()       → sửa CSS
enc2utf8()   → chuẩn hóa tiếng Việt
system2(zip) → đóng EPUB lại
lapply()     → làm lần lượt nhiều sách
source()     → chạy toàn bộ script
```

### Công thức nhớ

> **Tìm → Bung → Sửa → UTF-8 → Đóng → Kindle**

## Kết quả hiện tại

Các file đã xử lý thành công:

```text
8600-cau-chuyen-do-thai-tap-1-thuviensach.vn_kindle.epub
cau chuyen do thai tap 2_kindle.epub
```

File `cau chuyen do thai tap 1.epub` bị bỏ qua vì không phải cấu trúc EPUB ZIP chuẩn.
