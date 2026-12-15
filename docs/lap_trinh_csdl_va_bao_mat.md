# M3 – Lập trình Cơ sở dữ liệu, Phân quyền & Sao lưu/Phục hồi

- **Đề tài:** DT04 – Hệ thống Đăng ký Học phần (`dt4hocphan` – Microsoft SQL Server 2022)
- **Phụ trách mảng lập trình CSDL / DBA:** Phan Duy Linh (`75DCHT21346`)

---

## 1. Hệ thống View (4 View ≥ ngưỡng 3) – `sql/programmability/001_views.sql`

| Tên View | Mục đích & Phạm vi nghiệp vụ | Bảo mật / Phân quyền |
| :--- | :--- | :--- |
| `dbo.vw_sinh_vien_cong_khai` | **View phân quyền ẩn cột nhạy cảm:** trả về thông tin học vụ sinh viên (`ma_sinh_vien`, `ho_ten`, `lop_hanh_chinh`, `nganh_hoc`, `khoa`) và loại bỏ hoàn toàn `mat_khau_bam`, `so_dien_thoai`, `ngay_sinh`, `lan_dang_nhap_cuoi`. | Cấp `SELECT` cho `role_sinh_vien`; chặn truy cập trực tiếp bảng `tai_khoan`. |
| `dbo.vw_lop_hoc_phan_con_cho` | Tổng hợp danh sách lớp học phần kèm sĩ số tối đa, số đã đăng ký, số chỗ còn lại, lịch học tóm tắt (`STRING_AGG`) và phòng học. | Cấp `SELECT` cho `role_sinh_vien` và `role_bo_phan_dao_tao`. |
| `dbo.vw_thoi_khoa_bieu_sinh_vien` | Chi tiết các buổi học (`thu_trong_tuan`, `tiet_bat_dau..tiet_ket_thuc`, `tuan_bat_dau..tuan_ket_thuc`, phòng, giảng viên) của các lượt đăng ký `DA_DANG_KY`. | Cấp `SELECT` cho `role_sinh_vien` và `role_bo_phan_dao_tao`. |
| `dbo.vw_bang_diem_chi_tiet` | Bảng điểm chính thức của sinh viên: chỉ hiển thị bản ghi có `trang_thai_duyet = N'DA_DUYET'`, tính `diem_tong_ket` qua `fn_tinh_diem_tong_ket` và quy đổi sang `thang_diem` (8 bậc UTT). | Cấp `SELECT` cho `role_sinh_vien` và `role_bo_phan_dao_tao`. |

---

## 2. Hệ thống Function (3 Function ≥ ngưỡng 2) – `sql/programmability/002_functions.sql`

| Tên Function | Loại | Logic xử lý chính |
| :--- | :--- | :--- |
| `dbo.fn_tinh_diem_tong_ket(@cc, @gk, @ck)` | Scalar | Tính điểm tổng kết theo quy chế ĐH Công nghệ GTVT: `ROUND(0.20*@cc + 0.30*@gk + 0.50*@ck, 2)`. |
| `dbo.fn_tinh_gpa_tich_luy(@sinh_vien_id)` | Scalar | Lấy `MAX(td.diem_he_4)` theo từng `hoc_phan_id` đối với các kết quả đã duyệt (`DA_DUYET`), tính trung bình có trọng số tín chỉ `SUM(max_he_4 * so_tin_chi) / SUM(so_tin_chi)`. |
| `dbo.fn_lay_chuoi_tien_quyet(@hoc_phan_id)` | Inline TVF (**Recursive CTE**) | Duyệt đệ quy toàn bộ cây môn tiên quyết đa cấp từ bảng `tien_quyet`, trả về `cap_do`, `ma_hoc_phan_cha`, `ma_hoc_phan`, `ten_hoc_phan`, `loai_rang_buoc`, `diem_toi_thieu_dat`, `duong_dan`; chống lặp vòng bằng chuỗi `dau_vet` và giới hạn `cap_do < 10`. |

---

## 3. Hệ thống Stored Procedure (5 SP ≥ ngưỡng 3) – `sql/programmability/003_stored_procedures.sql`

Toàn bộ SP đều bật `SET NOCOUNT ON; SET XACT_ABORT ON;`, có khối `BEGIN TRY ... BEGIN TRAN ... COMMIT ... END TRY BEGIN CATCH ... ROLLBACK; THROW; END CATCH`.

| Tên Stored Procedure | Nghiệp vụ & Cơ chế giao dịch | Mã lỗi chuẩn hóa |
| :--- | :--- | :--- |
| `dbo.sp_dang_ky_hoc_phan` | Thực thi 7 bước kiểm tra trong 1 giao dịch duy nhất: (1) SV `DANG_HOC`; (2) lớp & học kỳ đang mở trong hạn ĐK; (3) chưa trùng lớp/môn trong kỳ; (3b) **chặn đăng ký lại nếu môn đã đạt từ `C+` trở lên (`HAVING MAX(td.diem_he_4) >= 2.50`), cho phép học lại từ `C` trở xuống**; (4) kiểm tra hạn mức tín chỉ kỳ; (5) chống trùng lịch học SV; (7) khóa hàng `WITH (UPDLOCK, ROWLOCK)` trên `dbo.lop_hoc_phan` để đếm sĩ số và chèn/khôi phục bản ghi `DA_DANG_KY`. | `50001` (SV không hợp lệ), `50002` (đóng cổng), `50003` (trùng môn/lớp), `50004` (vượt tín chỉ), `50006` (trùng lịch), `50007` (hết chỗ), `50008` (đã đạt `≥ C+`) |
| `dbo.sp_huy_dang_ky_hoc_phan` | Kiểm tra lượt đăng ký tồn tại (`DA_DANG_KY`), cổng học kỳ còn mở, chưa có điểm trong `ket_qua_hoc_tap`; cập nhật `trang_thai = N'DA_HUY'`, `thoi_gian_huy`, `ly_do_huy`. | `50011`, `50012` |
| `dbo.sp_nhap_diem_hoc_phan` | Giảng viên nhập 3 điểm thành phần `(CC, GK, CK)` lưu vào `ket_qua_hoc_tap` với trạng thái `CHO_DUYET` (hoặc Đào tạo nhập trực tiếp); trả về điểm tổng kết và quy đổi điểm chữ. | `50021`, `50022` |
| `dbo.sp_duyet_diem_hoc_phan` | Bộ phận đào tạo duyệt (`DA_DUYET`) hoặc từ chối (`TU_CHOI`) bản ghi điểm, ghi nhận `nguoi_duyet_id`, `ngay_duyet`, `ghi_chu`. | `50023`, `50024` |
| `dbo.sp_thong_ke_ket_qua_hoc_ky` | Thống kê theo học kỳ: sĩ số, tỷ lệ lấp đầy, điểm TB, số đạt/rớt từng lớp học phần. | — |

---

## 4. Hệ thống Trigger (3 Trigger ≥ ngưỡng 2) – `sql/programmability/004_triggers.sql`

1. **`dbo.trg_chan_trung_lich_va_phong`** (`AFTER INSERT, UPDATE` trên `dbo.lich_hoc`): Chặn xếp trùng phòng học (`51001`) và chặn trùng lịch giảng viên (`51002`) khi 2 lớp khác nhau trong cùng học kỳ giao nhau về thứ, tiết và tuần — quy tắc liên bảng/liên dòng mà ràng buộc `CHECK` không thể diễn đạt.
2. **`dbo.trg_kiem_toan_dang_ky_hoc_phan`** (`AFTER INSERT, UPDATE` trên `dbo.dang_ky_hoc_phan`): Tự động ghi nhật ký `DANG_KY` / `HUY_DANG_KY` kèm JSON `du_lieu_cu`, `du_lieu_moi`, `dia_chi_ip` (đọc từ `SESSION_CONTEXT(N'dia_chi_ip')`) vào `dbo.nhat_ky_kiem_toan`.
3. **`dbo.trg_kiem_toan_ket_qua_hoc_tap`** (`AFTER INSERT, UPDATE` trên `dbo.ket_qua_hoc_tap`): Tự động ghi nhật ký `NHAP_DIEM` khi có nhập hoặc duyệt điểm.

---

## 5. Bảo mật & Phân quyền theo vai trò – `sql/security/001_phan_quyen_va_vai_tro.sql`

- Tạo 3 Database Role chuẩn theo nguyên tắc **quyền tối thiểu (Least Privilege)**:
  - `role_sinh_vien`: Chỉ `SELECT` danh mục và 4 View (gồm `vw_sinh_vien_cong_khai` ẩn cột mật khẩu), `EXECUTE` trên `sp_dang_ky_hoc_phan`, `sp_huy_dang_ky_hoc_phan`, `fn_lay_chuoi_tien_quyet`, `fn_tinh_gpa_tich_luy`. **Bị chặn** đọc trực tiếp `tai_khoan` và không được sửa bảng điểm.
  - `role_bo_phan_dao_tao`: Quản lý học phần, học kỳ, lớp học phần, lịch học, `EXECUTE` trên `sp_nhap_diem_hoc_phan`, `sp_duyet_diem_hoc_phan`, `sp_thong_ke_ket_qua_hoc_ky`.
  - `role_quan_tri_vien`: Quản trị tài khoản và đọc `nhat_ky_kiem_toan`.
- **Tài khoản ứng dụng riêng `dt4_app_user`** (Backend KHÔNG sử dụng `sa`): được gán quyền vận hành tối thiểu và áp dụng **`DENY UPDATE, DELETE ON dbo.nhat_ky_kiem_toan TO [dt4_app_user]`** đảm bảo tính bất biến của bảng kiểm toán.

---

## 6. Kịch bản trình diễn Sao lưu & Phục hồi (Backup / Restore)

1. **Sao lưu toàn phần (`sql/backup/001_sao_luu_dt4hocphan.sql`):**
   ```bash
   docker compose exec -T sqlserver /opt/mssql-tools18/bin/sqlcmd -C -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -i /var/opt/mssql/backup/001_sao_luu_dt4hocphan.sql
   ```
   Tạo file `/var/opt/mssql/backup/dt4hocphan_full.bak` kèm `CHECKSUM, STATS = 10` và kiểm chứng toàn vẹn bằng `RESTORE VERIFYONLY`.
2. **Giả lập sự cố xóa nhầm dữ liệu:** Xóa 1 nhóm dữ liệu thử nghiệm (ví dụ bản ghi bảng `ket_qua_hoc_tap` hoặc 1 học phần thử) và xác nhận số dòng giảm.
3. **Phục hồi dữ liệu (`sql/backup/002_khoi_phuc_dt4hocphan.sql`):**
   Chuyển DB về `SINGLE_USER WITH ROLLBACK IMMEDIATE`, chạy `RESTORE DATABASE [dt4hocphan] FROM DISK = N'/var/opt/mssql/backup/dt4hocphan_full.bak' WITH REPLACE, RECOVERY`, rồi trả về `MULTI_USER` và kiểm tra lại số lượng bản ghi khớp 100% trước sự cố.
