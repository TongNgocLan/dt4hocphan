# M2 – Thiết kế Cơ sở dữ liệu (ERD, Chứng minh 3NF & Từ điển dữ liệu)

- **Đề tài:** DT04 – Hệ thống Đăng ký Học phần (`dt4hocphan` – Microsoft SQL Server 2022)
- **Phụ trách mốc M2:** Nguyễn Thị Thuỳ Linh (`75DCHT21344` – Thiết kế CSDL)
- **Tệp ERD gốc đính kèm:** [erd_dt4hocphan.mmd](erd_dt4hocphan.mmd) và [erd_dt4hocphan.drawio](erd_dt4hocphan.drawio) *(mở trực tiếp trên `app.diagrams.net` để xuất PNG/SVG cho báo cáo)*

---

## 1. Mô hình khái niệm (ERD – 15 thực thể ≥ ngưỡng 10)

Hệ thống gồm **15 thực thể / bảng vật lý** đáp ứng đủ toàn bộ các dạng quan hệ bắt buộc trong đề cương:
- **Quan hệ phân cấp `1–1` (IS-A):**
  - `tai_khoan (1) — (0..1) sinh_vien` (`uq_sinh_vien_tai_khoan`, `ON DELETE CASCADE`)
  - `tai_khoan (1) — (0..1) giang_vien` (`uq_giang_vien_tai_khoan`, `ON DELETE CASCADE`)
  - `dang_ky_hoc_phan (1) — (0..1) ket_qua_hoc_tap` (`uq_ket_qua_dang_ky`, `ON DELETE CASCADE`)
- **Quan hệ `1–n`:** `khoa → nganh_hoc / giang_vien / hoc_phan`; `nganh_hoc → sinh_vien`; `hoc_phan / hoc_ky / giang_vien → lop_hoc_phan`; `phong_hoc → lich_hoc`; `tai_khoan → nhat_ky_kiem_toan / ket_qua_hoc_tap`.
- **Quan hệ `n–n` (đã phân rã qua bảng liên kết):**
  - `sinh_vien` ↔ `lop_hoc_phan` qua bảng giao dịch `dang_ky_hoc_phan` (`uq_dang_ky_sv_lop`).
  - `hoc_phan` ↔ `hoc_phan` (tự tham chiếu đệ quy) qua bảng `tien_quyet` (`uq_tien_quyet_cap`, `ck_tien_quyet_khac_nhau`).
- **Thực thể yếu (Weak Entity):**
  - `lich_hoc` phụ thuộc hoàn toàn vào sự tồn tại của `lop_hoc_phan`, định danh bộ phận qua cặp `(lop_hoc_phan_id, thu_tu_buoi)` (`uq_lich_hoc_lop_buoi`) và ràng buộc `ON DELETE CASCADE` (xóa lớp tự động xóa toàn bộ buổi học đi kèm).

---

## 2. Chứng minh chuẩn hóa 3NF qua phụ thuộc hàm (4 bảng ≥ ngưỡng 3)

### 2.1. Bảng `sinh_vien`
- **Tập thuộc tính:** $R_1 = (\text{id}, \text{tai\_khoan\_id}, \text{ma\_sinh\_vien}, \text{nganh\_hoc\_id}, \text{lop\_hanh\_chinh}, \text{khoa\_nhap\_hoc}, \text{ngay\_sinh}, \text{gioi\_tinh}, \text{trang\_thai\_hoc\_tap})$.
- **Các khóa dự tuyển:** $\{\text{id}\}$, $\{\text{tai\_khoan\_id}\}$, $\{\text{ma\_sinh\_vien}\}$.
- **Phụ thuộc hàm (FDs):**
  - $\text{id} \to \text{tai\_khoan\_id}, \text{ma\_sinh\_vien}, \text{nganh\_hoc\_id}, \text{lop\_hanh\_chinh}, \text{khoa\_nhap\_hoc}, \text{ngay\_sinh}, \text{gioi\_tinh}, \text{trang\_thai\_hoc\_tap}$
  - $\text{ma\_sinh\_vien} \to \text{tất cả thuộc tính còn lại}$; $\text{tai\_khoan\_id} \to \text{tất cả thuộc tính còn lại}$.
- **Chứng minh 3NF:**
  - **1NF:** Mọi thuộc tính đều nguyên tố (không đa trị, không lặp nhóm).
  - **2NF:** Mọi khóa dự tuyển đều đơn thuộc tính nên không tồn tại phụ thuộc bộ phận.
  - **3NF:** Không lưu `ten_nganh` hay `khoa_id` trong `sinh_vien` (tránh bắc cầu $\text{id} \to \text{nganh\_hoc\_id} \to \text{khoa\_id}$), và tách thông tin đăng nhập sang `tai_khoan` (tránh lặp `email`, `ho_ten`, `mat_khau_bam` hoặc cột `NULL` cho giảng viên/quản trị viên). Mọi vế trái của FD không tầm thường đều là siêu khóa → đạt **3NF / BCNF**.

### 2.2. Bảng `lop_hoc_phan`
- **Tập thuộc tính:** $R_2 = (\text{id}, \text{ma\_lop\_hoc\_phan}, \text{hoc\_phan\_id}, \text{hoc\_ky\_id}, \text{giang\_vien\_id}, \text{si\_so\_toi\_da}, \text{trang\_thai}, \text{ngay\_tao})$.
- **Khóa dự tuyển:** $\{\text{id}\}$, $\{\text{ma\_lop\_hoc\_phan}\}$.
- **Phụ thuộc hàm:** $\text{id} \leftrightarrow \text{ma\_lop\_hoc\_phan} \to \text{hoc\_phan\_id}, \text{hoc\_ky\_id}, \text{giang\_vien\_id}, \text{si\_so\_toi\_da}, \text{trang\_thai}, \text{ngay\_tao}$.
- **Chứng minh 3NF:** Không lưu cột dẫn xuất `so_da_dang_ky` (tính trực tiếp từ `dang_ky_hoc_phan` dưới khóa `UPDLOCK, ROWLOCK` để tránh dị thường cập nhật) và tách thông tin nhiều buổi học/tuần sang thực thể yếu `lich_hoc` để giữ nguyên tính nguyên tố 1NF. Mọi thuộc tính không khóa chỉ phụ thuộc trực tiếp vào khóa chính → đạt **3NF / BCNF**.

### 2.3. Bảng `dang_ky_hoc_phan`
- **Tập thuộc tính:** $R_3 = (\text{id}, \text{sinh\_vien\_id}, \text{lop\_hoc\_phan\_id}, \text{thoi\_gian\_dang\_ky}, \text{trang\_thai}, \text{thoi\_gian\_huy}, \text{ly\_do\_huy})$.
- **Khóa dự tuyển:** $\{\text{id}\}$, $\{\text{sinh\_vien\_id}, \text{lop\_hoc\_phan\_id}\}$.
- **Phụ thuộc hàm:** $\text{id} \leftrightarrow (\text{sinh\_vien\_id}, \text{lop\_hoc\_phan\_id}) \to \text{thoi\_gian\_dang\_ky}, \text{trang\_thai}, \text{thoi\_gian\_huy}, \text{ly\_do\_huy}$.
- **Chứng minh 3NF:** Không lưu `hoc_ky_id`, `so_tin_chi` hay `ten_hoc_phan` trong bảng đăng ký (tránh phụ thuộc bộ phận $\text{lop\_hoc\_phan\_id} \to \text{hoc\_ky\_id}$ vi phạm 2NF). Mọi thuộc tính không khóa phụ thuộc đầy đủ và trực tiếp vào khóa → đạt **3NF / BCNF**.

### 2.4. Bảng `ket_qua_hoc_tap`
- **Tập thuộc tính:** $R_4 = (\text{id}, \text{dang\_ky\_id}, \text{diem\_chuyen\_can}, \text{diem\_giua\_ky}, \text{diem\_cuoi\_ky}, \text{nguoi\_nhap\_id}, \text{ngay\_cap\_nhat}, \text{trang\_thai\_duyet}, \text{nguoi\_duyet\_id}, \text{ngay\_duyet}, \text{ghi\_chu})$.
- **Khóa dự tuyển:** $\{\text{id}\}$, $\{\text{dang\_ky\_id}\}$.
- **Phụ thuộc hàm:** $\text{id} \leftrightarrow \text{dang\_ky\_id} \to \text{diem\_chuyen\_can}, \text{diem\_giua\_ky}, \text{diem\_cuoi\_ky}, \text{nguoi\_nhap\_id}, \text{ngay\_cap\_nhat}, \text{trang\_thai\_duyet}, \text{nguoi\_duyet\_id}, \text{ngay\_duyet}, \text{ghi\_chu}$.
- **Chứng minh 3NF:** Không lưu các cột dẫn xuất `diem_tong_ket`, `diem_chu`, `diem_he_4` trong bảng vì $\text{diem\_tong\_ket} \to \text{diem\_chu} \to \text{diem\_he\_4}$ sẽ gây phụ thuộc bắc cầu (vi phạm 3NF) và dễ sai lệch khi thay đổi quy chế thang điểm. Thay vào đó, tính động qua hàm `fn_tinh_diem_tong_ket` và ánh xạ với bảng `thang_diem` → đạt chuẩn **3NF / BCNF**.

### 2.5. Phương án thiết kế đã cân nhắc và loại bỏ
1. **Gộp `tai_khoan`, `sinh_vien`, `giang_vien` vào 1 bảng duy nhất:** Bị loại vì sinh ra rất nhiều cột `NULL` (quản trị viên không có `nganh_hoc_id`, sinh viên không có `hoc_vi`), làm suy giảm chặt chẽ ràng buộc `NOT NULL` và khóa ngoại.
2. **Lưu trực tiếp cột `so_da_dang_ky` trên `lop_hoc_phan`:** Bị loại vì dễ xảy ra sai lệch số đếm (anomaly) nếu có cập nhật tay; thay bằng đếm trực tiếp trong giao dịch khóa hàng `WITH (UPDLOCK, ROWLOCK)` trên dòng `lop_hoc_phan` kết hợp Filtered Index `ix_dang_ky_lop_hieu_luc_filtered`.
3. **Lưu `thu_trong_tuan`, `tiet_bat_dau`, `phong_hoc_id` trực tiếp trong `lop_hoc_phan`:** Bị loại vì 1 lớp học phần có thể học 2–3 buổi/tuần ở nhiều phòng khác nhau (vi phạm 1NF); tách sang thực thể yếu `lich_hoc`.

---

## 3. Từ điển dữ liệu đầy đủ 15 bảng vật lý (`dbo.*`)

### 3.1. Bảng `dbo.khoa`
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `1` |
| `ma_khoa` | `NVARCHAR(20)` | `NOT NULL`, `UQ` | Mã định danh khoa | `CNTT` |
| `ten_khoa` | `NVARCHAR(120)` | `NOT NULL`, `UQ` | Tên đầy đủ khoa đào tạo | `Khoa Công nghệ thông tin` |
| `email_lien_he` | `NVARCHAR(120)` | `NULL` | Email liên hệ văn phòng khoa | `cntt@dt4.edu.vn` |
| `so_dien_thoai` | `NVARCHAR(20)` | `NULL` | Số điện thoại khoa | `02438541001` |
| `ngay_tao` | `DATETIME2` | `NOT NULL`, `DEFAULT SYSUTCDATETIME()` | Thời điểm tạo bản ghi (UTC) | `2026-01-01 00:00:00` |

### 3.2. Bảng `dbo.nganh_hoc`
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `1` |
| `ma_nganh` | `NVARCHAR(20)` | `NOT NULL`, `UQ` | Mã ngành đào tạo | `75DCHT` |
| `ten_nganh` | `NVARCHAR(150)` | `NOT NULL`, `UQ(khoa_id, ten_nganh)` | Tên ngành học | `Hệ thống thông tin quản lý` |
| `khoa_id` | `BIGINT` | `NOT NULL`, `FK → khoa(id) ON DELETE NO ACTION` | Khoa quản lý ngành | `2` |
| `tong_tin_chi_yeu_cau` | `SMALLINT` | `NOT NULL`, `DEFAULT 130`, `CHECK (60..220)` | Tổng tín chỉ tốt nghiệp | `135` |

### 3.3. Bảng `dbo.tai_khoan`
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `10` |
| `ten_dang_nhap` | `NVARCHAR(50)` | `NOT NULL`, `UQ` | Tên đăng nhập duy nhất | `sv0002` |
| `mat_khau_bam` | `NVARCHAR(255)` | `NOT NULL` | Chuỗi mật khẩu băm Argon2/Bcrypt | `argon2$argon2id$...` |
| `email` | `NVARCHAR(150)` | `NOT NULL`, `UQ` | Email người dùng | `sv0002@dt4.edu.vn` |
| `ho_ten` | `NVARCHAR(120)` | `NOT NULL` | Họ và tên tiếng Việt | `Nguyễn Văn An` |
| `so_dien_thoai` | `NVARCHAR(20)` | `NULL` | Số điện thoại liên hệ | `0912345678` |
| `vai_tro` | `NVARCHAR(20)` | `NOT NULL`, `CHECK IN ('SINH_VIEN','GIANG_VIEN','BO_PHAN_DAO_TAO','QUAN_TRI_VIEN')` | Vai trò phân quyền | `SINH_VIEN` |
| `dang_hoat_dong` | `BIT` | `NOT NULL`, `DEFAULT 1` | Trạng thái hoạt động (1: mở, 0: khóa) | `1` |
| `ngay_tao` | `DATETIME2` | `NOT NULL`, `DEFAULT SYSUTCDATETIME()` | Ngày khởi tạo tài khoản | `2026-01-01 00:00:00` |
| `lan_dang_nhap_cuoi` | `DATETIME2` | `NULL` | Thời điểm đăng nhập gần nhất | `2026-12-07 14:20:00` |

### 3.4. Bảng `dbo.sinh_vien`
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `2` |
| `tai_khoan_id` | `BIGINT` | `NOT NULL`, `UQ`, `FK → tai_khoan(id) ON DELETE CASCADE` | Liên kết 1–1 tài khoản | `41` |
| `ma_sinh_vien` | `NVARCHAR(20)` | `NOT NULL`, `UQ` | Mã số sinh viên | `SV0002` |
| `nganh_hoc_id` | `BIGINT` | `NOT NULL`, `FK → nganh_hoc(id) ON DELETE NO ACTION` | Ngành theo học | `1` |
| `lop_hanh_chinh` | `NVARCHAR(30)` | `NOT NULL` | Lớp hành chính | `75DCHT23` |
| `khoa_nhap_hoc` | `SMALLINT` | `NOT NULL`, `CHECK (2000..2100)` | Năm nhập học | `2024` |
| `ngay_sinh` | `DATE` | `NOT NULL` | Ngày sinh | `2005-05-14` |
| `gioi_tinh` | `NVARCHAR(10)` | `NOT NULL`, `DEFAULT 'NAM'`, `CHECK IN ('NAM','NU','KHAC')` | Giới tính | `NAM` |
| `trang_thai_hoc_tap` | `NVARCHAR(20)` | `NOT NULL`, `DEFAULT 'DANG_HOC'`, `CHECK IN ('DANG_HOC','BAO_LUU','TOT_NGHIEP','THOI_HOC')` | Tình trạng học vụ | `DANG_HOC` |

### 3.5. Bảng `dbo.giang_vien`
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `1` |
| `tai_khoan_id` | `BIGINT` | `NOT NULL`, `UQ`, `FK → tai_khoan(id) ON DELETE CASCADE` | Liên kết 1–1 tài khoản | `11` |
| `ma_giang_vien` | `NVARCHAR(20)` | `NOT NULL`, `UQ` | Mã giảng viên | `GV001` |
| `khoa_id` | `BIGINT` | `NOT NULL`, `FK → khoa(id) ON DELETE NO ACTION` | Khoa công tác | `1` |
| `hoc_vi` | `NVARCHAR(50)` | `NOT NULL`, `DEFAULT N'Thạc sĩ'` | Học vị / học hàm | `Tiến sĩ` |
| `chuyen_mon` | `NVARCHAR(150)` | `NULL` | Lĩnh vực giảng dạy | `Cơ sở dữ liệu` |

### 3.6. Bảng `dbo.hoc_phan`
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `40` |
| `ma_hoc_phan` | `NVARCHAR(20)` | `NOT NULL`, `UQ` | Mã học phần | `IT499` |
| `ten_hoc_phan` | `NVARCHAR(150)` | `NOT NULL` | Tên học phần | `Khóa luận tốt nghiệp` |
| `khoa_id` | `BIGINT` | `NOT NULL`, `FK → khoa(id) ON DELETE NO ACTION` | Khoa phụ trách | `1` |
| `so_tin_chi` | `SMALLINT` | `NOT NULL`, `CHECK (1..15)` | Số tín chỉ | `8` |
| `so_tiet_ly_thuyet` | `SMALLINT` | `NOT NULL`, `DEFAULT 30`, `CHECK (>=0)` | Số tiết lý thuyết | `30` |
| `so_tiet_thuc_hanh` | `SMALLINT` | `NOT NULL`, `DEFAULT 15`, `CHECK (>=0)`, `CHECK (LT+TH>0)` | Số tiết thực hành | `15` |
| `trong_so_qua_trinh` | `DECIMAL(3,2)` | `NOT NULL`, `DEFAULT 0.30`, `CHECK (0.00..0.50)` | Trọng số tham khảo | `0.30` |
| `mo_ta` | `NVARCHAR(MAX)` | `NULL` | Mô tả đề cương tóm tắt | `Học phần tốt nghiệp...` |
| `dang_ap_dung` | `BIT` | `NOT NULL`, `DEFAULT 1` | Đang áp dụng giảng dạy | `1` |

### 3.7. Bảng `dbo.tien_quyet`
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `1` |
| `hoc_phan_id` | `BIGINT` | `NOT NULL`, `FK → hoc_phan(id) ON DELETE NO ACTION`, `UQ(hoc_phan_id, hoc_phan_tien_quyet_id)` | Học phần mục tiêu | `40` (`IT499`) |
| `hoc_phan_tien_quyet_id` | `BIGINT` | `NOT NULL`, `FK → hoc_phan(id) ON DELETE NO ACTION`, `CHECK (<> hoc_phan_id)` | Học phần tiên quyết | `31` (`IT401`) |
| `loai_rang_buoc` | `NVARCHAR(20)` | `NOT NULL`, `DEFAULT 'TIEN_QUYET'`, `CHECK IN ('TIEN_QUYET','SONG_HANH')` | Loại quan hệ | `TIEN_QUYET` |
| `diem_toi_thieu_dat` | `DECIMAL(4,2)` | `NOT NULL`, `DEFAULT 4.00`, `CHECK (0..10)` | Điểm tối thiểu cần đạt | `4.00` |

### 3.8. Bảng `dbo.hoc_ky`
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `6` |
| `ma_hoc_ky` | `NVARCHAR(20)` | `NOT NULL`, `UQ` | Mã học kỳ | `2025_2026_HK2` |
| `ten_hoc_ky` | `NVARCHAR(100)` | `NOT NULL` | Tên học kỳ hiển thị | `Học kỳ 2 năm học 2025-2026` |
| `nam_hoc_bat_dau` | `SMALLINT` | `NOT NULL`, `CHECK (2000..2100)`, `UQ(nam_hoc_bat_dau, thu_tu_hoc_ky)` | Năm bắt đầu năm học | `2025` |
| `nam_hoc_ket_thuc` | `SMALLINT` | `NOT NULL`, `CHECK (= nam_hoc_bat_dau + 1)` | Năm kết thúc năm học | `2026` |
| `thu_tu_hoc_ky` | `SMALLINT` | `NOT NULL`, `CHECK IN (1,2,3)` | Học kỳ 1, 2 hoặc hè (3) | `2` |
| `ngay_bat_dau` | `DATE` | `NOT NULL` | Ngày khai giảng học kỳ | `2026-01-26` |
| `ngay_ket_thuc` | `DATE` | `NOT NULL`, `CHECK (> ngay_bat_dau)` | Ngày kết thúc học kỳ | `2026-06-21` |
| `han_bat_dau_dang_ky` | `DATETIME2` | `NOT NULL` | Thời điểm mở đăng ký | `2025-12-01 00:00:00` |
| `han_ket_thuc_dang_ky` | `DATETIME2` | `NOT NULL`, `CHECK (> han_bat_dau_dang_ky)` | Thời điểm đóng đăng ký | `2027-12-31 23:59:59` |
| `so_tin_chi_toi_da` | `SMALLINT` | `NOT NULL`, `DEFAULT 24`, `CHECK (1..30)` | Hạn mức tín chỉ/kỳ | `24` |
| `dang_mo_dang_ky` | `BIT` | `NOT NULL`, `DEFAULT 0` | Cờ đóng/mở cổng ĐK | `1` |

### 3.9. Bảng `dbo.phong_hoc`
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `1` |
| `ma_phong` | `NVARCHAR(20)` | `NOT NULL`, `UQ` | Mã phòng học | `A101` |
| `toa_nha` | `NVARCHAR(50)` | `NOT NULL` | Tòa nhà | `Nhà A` |
| `tang` | `SMALLINT` | `NOT NULL`, `DEFAULT 1`, `CHECK (1..30)` | Tầng | `1` |
| `suc_chua` | `SMALLINT` | `NOT NULL`, `CHECK (10..500)` | Số chỗ ngồi tối đa | `80` |
| `loai_phong` | `NVARCHAR(20)` | `NOT NULL`, `DEFAULT 'LY_THUYET'`, `CHECK IN ('LY_THUYET','THUC_HANH','HOI_TRUONG')` | Phân loại phòng | `LY_THUYET` |
| `dang_hoat_dong` | `BIT` | `NOT NULL`, `DEFAULT 1` | Trạng thái sử dụng | `1` |

### 3.10. Bảng `dbo.lop_hoc_phan`
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `201` |
| `ma_lop_hoc_phan` | `NVARCHAR(30)` | `NOT NULL`, `UQ` | Mã lớp học phần | `LHP_2025_2026_HK2_IT101` |
| `hoc_phan_id` | `BIGINT` | `NOT NULL`, `FK → hoc_phan(id) ON DELETE NO ACTION` | Học phần được mở | `1` |
| `hoc_ky_id` | `BIGINT` | `NOT NULL`, `FK → hoc_ky(id) ON DELETE NO ACTION` | Học kỳ mở lớp | `6` |
| `giang_vien_id` | `BIGINT` | `NOT NULL`, `FK → giang_vien(id) ON DELETE NO ACTION` | Giảng viên phụ trách | `1` |
| `si_so_toi_da` | `SMALLINT` | `NOT NULL`, `CHECK (1..300)` | Sĩ số tối đa | `51` |
| `trang_thai` | `NVARCHAR(20)` | `NOT NULL`, `DEFAULT 'MO_DANG_KY'`, `CHECK IN ('MO_DANG_KY','DANG_HOC','DA_KHOA','DA_HUY')` | Trạng thái lớp | `MO_DANG_KY` |
| `ngay_tao` | `DATETIME2` | `NOT NULL`, `DEFAULT SYSUTCDATETIME()` | Ngày tạo lớp | `2026-01-10 08:00:00` |

### 3.11. Bảng `dbo.lich_hoc` *(Thực thể yếu phụ thuộc `lop_hoc_phan`)*
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `201` |
| `lop_hoc_phan_id` | `BIGINT` | `NOT NULL`, `FK → lop_hoc_phan(id) ON DELETE CASCADE`, `UQ(lop_hoc_phan_id, thu_tu_buoi)` | Lớp học phần chủ sở hữu | `201` |
| `thu_tu_buoi` | `SMALLINT` | `NOT NULL`, `CHECK (1..10)` | Số thứ tự buổi trong tuần | `1` |
| `phong_hoc_id` | `BIGINT` | `NOT NULL`, `FK → phong_hoc(id) ON DELETE NO ACTION` | Phòng học được xếp | `1` |
| `thu_trong_tuan` | `SMALLINT` | `NOT NULL`, `CHECK (2..8)` | Thứ trong tuần (2=Thứ 2, 8=CN) | `2` |
| `tiet_bat_dau` | `SMALLINT` | `NOT NULL`, `CHECK (1..12)` | Tiết bắt đầu | `1` |
| `tiet_ket_thuc` | `SMALLINT` | `NOT NULL`, `CHECK (1..12)`, `CHECK (>= tiet_bat_dau)` | Tiết kết thúc | `3` |
| `tuan_bat_dau` | `SMALLINT` | `NOT NULL`, `DEFAULT 1`, `CHECK (1..25)` | Tuần bắt đầu | `1` |
| `tuan_ket_thuc` | `SMALLINT` | `NOT NULL`, `DEFAULT 15`, `CHECK (1..25)`, `CHECK (>= tuan_bat_dau)` | Tuần kết thúc | `15` |

### 3.12. Bảng `dbo.dang_ky_hoc_phan` *(Bảng giao dịch chính: 12.000+ dòng)*
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `1025` |
| `sinh_vien_id` | `BIGINT` | `NOT NULL`, `FK → sinh_vien(id) ON DELETE NO ACTION`, `UQ(sinh_vien_id, lop_hoc_phan_id)` | Sinh viên đăng ký | `2` |
| `lop_hoc_phan_id` | `BIGINT` | `NOT NULL`, `FK → lop_hoc_phan(id) ON DELETE NO ACTION` | Lớp học phần đăng ký | `201` |
| `thoi_gian_dang_ky` | `DATETIME2` | `NOT NULL`, `DEFAULT SYSUTCDATETIME()` | Thời điểm đăng ký | `2026-01-15 09:05:12` |
| `trang_thai` | `NVARCHAR(20)` | `NOT NULL`, `DEFAULT 'DA_DANG_KY'`, `CHECK IN ('DA_DANG_KY','DA_HUY')` | Trạng thái đăng ký | `DA_DANG_KY` |
| `thoi_gian_huy` | `DATETIME2` | `NULL`, `CHECK` đồng bộ với `trang_thai` | Thời điểm hủy (NULL nếu chưa hủy) | `NULL` |
| `ly_do_huy` | `NVARCHAR(255)` | `NULL` | Lý do hủy đăng ký | `NULL` |

### 3.13. Bảng `dbo.ket_qua_hoc_tap`
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `501` |
| `dang_ky_id` | `BIGINT` | `NOT NULL`, `UQ`, `FK → dang_ky_hoc_phan(id) ON DELETE CASCADE` | Liên kết 1–1 lượt đăng ký | `1025` |
| `diem_chuyen_can` | `DECIMAL(4,2)` | `NOT NULL`, `CHECK (0.00..10.00)` | Điểm chuyên cần (trọng số 0,2) | `8.50` |
| `diem_giua_ky` | `DECIMAL(4,2)` | `NOT NULL`, `CHECK (0.00..10.00)` | Điểm giữa kỳ (trọng số 0,3) | `7.50` |
| `diem_cuoi_ky` | `DECIMAL(4,2)` | `NOT NULL`, `CHECK (0.00..10.00)` | Điểm cuối kỳ (trọng số 0,5) | `8.00` |
| `nguoi_nhap_id` | `BIGINT` | `NULL`, `FK → tai_khoan(id) ON DELETE SET NULL` | Tài khoản giảng viên nhập điểm | `11` |
| `ngay_cap_nhat` | `DATETIME2` | `NOT NULL`, `DEFAULT SYSUTCDATETIME()` | Thời điểm cập nhật điểm | `2026-06-22 10:15:00` |
| `trang_thai_duyet` | `NVARCHAR(20)` | `NOT NULL`, `DEFAULT 'DA_DUYET'`, `CHECK IN ('CHO_DUYET','DA_DUYET','TU_CHOI')` | Trạng thái duyệt 2 cấp | `DA_DUYET` |
| `nguoi_duyet_id` | `BIGINT` | `NULL`, `FK → tai_khoan(id) ON DELETE NO ACTION` | Tài khoản cán bộ đào tạo duyệt | `4` |
| `ngay_duyet` | `DATETIME2` | `NULL` | Thời điểm phê duyệt điểm | `2026-06-23 09:00:00` |
| `ghi_chu` | `NVARCHAR(255)` | `NULL` | Ghi chú nhập/duyệt/từ chối điểm | `Đã xác nhận bảng điểm` |

### 3.14. Bảng `dbo.thang_diem` *(Quy chế 8 bậc ĐH Công nghệ GTVT)*
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `1` |
| `diem_chu` | `NVARCHAR(5)` | `NOT NULL`, `UQ` | Ký hiệu điểm chữ (`A..F`) | `B+` |
| `diem_toi_thieu` | `DECIMAL(4,2)` | `NOT NULL`, `CHECK (0.00..10.00)` | Ngưỡng điểm hệ 10 thấp nhất | `8.00` |
| `diem_toi_da` | `DECIMAL(4,2)` | `NOT NULL`, `CHECK (0.00..10.00)`, `CHECK (>= diem_toi_thieu)` | Ngưỡng điểm hệ 10 cao nhất | `8.49` |
| `diem_he_4` | `DECIMAL(3,2)` | `NOT NULL`, `CHECK (0.00..4.00)` | Điểm quy đổi hệ 4 | `3.50` |
| `dat_mon` | `BIT` | `NOT NULL` | Trạng thái đạt môn (`1`: đạt, `0`: F) | `1` |

### 3.15. Bảng `dbo.nhat_ky_kiem_toan` *(Bảng đo hiệu năng: 105.000+ dòng)*
| Cột | Kiểu SQL Server | Ràng buộc | Ý nghĩa | Ví dụ |
| :--- | :--- | :--- | :--- | :--- |
| `id` | `BIGINT IDENTITY(1,1)` | `PK` | Khóa chính tự tăng | `105001` |
| `tai_khoan_id` | `BIGINT` | `NULL`, `FK → tai_khoan(id) ON DELETE SET NULL` | Tài khoản thực hiện | `41` |
| `bang_tac_dong` | `NVARCHAR(64)` | `NOT NULL` | Tên bảng bị tác động | `dang_ky_hoc_phan` |
| `ban_ghi_id` | `BIGINT` | `NULL` | ID bản ghi bị tác động | `1025` |
| `loai_hanh_dong` | `NVARCHAR(30)` | `NOT NULL`, `CHECK IN ('THEM','SUA','XOA','DANG_KY','HUY_DANG_KY','NHAP_DIEM','DANG_NHAP')` | Loại thao tác nghiệp vụ | `DANG_KY` |
| `trang_thai` | `NVARCHAR(20)` | `NOT NULL`, `DEFAULT 'THANH_CONG'`, `CHECK IN ('THANH_CONG','THAT_BAI')` | Kết quả thực thi | `THANH_CONG` |
| `du_lieu_cu` | `NVARCHAR(MAX)` | `NULL` | Snapshot dữ liệu cũ (JSON) | `{"trang_thai":"DA_DANG_KY"}` |
| `du_lieu_moi` | `NVARCHAR(MAX)` | `NULL` | Snapshot dữ liệu mới (JSON) | `{"trang_thai":"DA_HUY"}` |
| `dia_chi_ip` | `NVARCHAR(45)` | `NULL` | Địa chỉ IP nguồn | `10.99.0.1` |
| `thoi_gian_thuc_hien` | `DATETIME2` | `NOT NULL`, `DEFAULT SYSUTCDATETIME()` | Thời điểm phát sinh sự kiện | `2026-12-07 15:00:00` |
