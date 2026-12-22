# M4 – Dữ liệu mẫu, Chỉ mục Tối ưu Hiệu năng, Giao dịch Đồng thời & Kiểm thử

- **Đề tài:** DT04 – Hệ thống Đăng ký Học phần (`dt4hocphan` – Microsoft SQL Server 2022)
- **Phụ trách mảng Dữ liệu mẫu, Hiệu năng & Kiểm thử:** Nguyễn Duy Mạnh (`75DCHT21364`)

---

## 1. Dữ liệu mẫu tiếng Việt Idempotent (`sql/seed/`)

Toàn bộ script đều chạy lại nhiều lần không trùng lặp (`WHERE NOT EXISTS` / `MERGE`), tuân thủ 100% ràng buộc 3NF, không dùng dữ liệu cá nhân thật:
- **`001_du_lieu_danh_muc.sql`:** 6 khoa, 10 ngành học, 8 bậc thang điểm ĐH Công nghệ GTVT (`A..F`), 6 học kỳ (5 học kỳ kết thúc + `2025_2026_HK2` đang mở), 30 phòng học, 40 học phần, chuỗi tiên quyết nhiều bậc (sâu tới 6 bậc ở `IT403`, 5 bậc ở `IT499`), 1.200 sinh viên, 30 giảng viên, 240 lớp học phần kèm lịch học; riêng lớp `LHP_2025_2026_HK2_IT101` có `si_so_toi_da = 51` và đã nạp 50 sinh viên để luôn còn đúng **1 chỗ trống**.
- **`002_du_lieu_giao_dich_va_hieu_nang.sql`:**
  - **12.000 dòng** trong bảng giao dịch chính `dbo.dang_ky_hoc_phan` (≥ ngưỡng 10.000 dòng), phân hoạch toán học không trùng lịch sinh viên.
  - Bảng điểm 3 thành phần (`diem_chuyen_can`, `diem_giua_ky`, `diem_cuoi_ky`, `trang_thai_duyet = N'DA_DUYET'`) cho 5 học kỳ đã kết thúc.
  - **105.000 dòng** trong bảng `dbo.nhat_ky_kiem_toan` (≥ ngưỡng 100.000 dòng) bằng Tally CTE phục vụ đo hiệu năng chỉ mục.

---

## 2. Thiết kế 6 Chỉ mục Tối ưu (`sql/performance/001_chi_muc_toi_uu.sql`)

| STT | Tên chỉ mục | Bảng | Loại chỉ mục | Lý do thiết kế |
| :-: | :--- | :--- | :--- | :--- |
| 1 | `ix_nhat_ky_bang_hanh_dong_thoi_gian` | `nhat_ky_kiem_toan` | Composite + Covering (`INCLUDE`) | Tăng tốc tra cứu audit log theo bảng tác động, loại hành động và khoảng thời gian mà không cần Key Lookup. |
| 2 | `ix_nhat_ky_that_bai_filtered` | `nhat_ky_kiem_toan` | **Filtered (Partial) `WHERE trang_thai = N'THAT_BAI'`** + Covering | Chỉ đánh chỉ mục tập con bản ghi lỗi, kích thước cực nhỏ nhưng truy vấn sự cố tức thì. |
| 3 | `ix_nhat_ky_tai_khoan_thoi_gian` | `nhat_ky_kiem_toan` | Composite + Covering (`INCLUDE`) | Tăng tốc thống kê lịch sử thao tác theo từng `tai_khoan_id`. |
| 4 | `ix_dang_ky_lop_hieu_luc_filtered` | `dang_ky_hoc_phan` | **Filtered (Partial) `WHERE trang_thai = N'DA_DANG_KY'`** | Tối ưu `COUNT(*)` kiểm tra sĩ số bên trong khóa `UPDLOCK, ROWLOCK` của `sp_dang_ky_hoc_phan`. |
| 5 | `ix_dang_ky_sv_trang_thai` | `dang_ky_hoc_phan` | Composite + Covering | Tăng tốc kiểm tra trùng môn, trùng lịch và tổng hợp TKB của 1 sinh viên. |
| 6 | `ix_lich_hoc_phong_thu_tiet` | `lich_hoc` | Composite + Covering | Tăng tốc Trigger `trg_chan_trung_lich_va_phong` khi đối chiếu xung đột phòng và tiết học. |

---

## 3. Kết quả đo `STATISTICS IO, TIME` Trước và Sau Chỉ mục (`002_do_hieu_nang_truy_van.sql`)

Đo trên SQL Server 2022 sau khi làm sạch bộ đệm (`CHECKPOINT; DBCC DROPCLEANBUFFERS;`) với bảng `nhat_ky_kiem_toan` > 105.000 dòng:

| Truy vấn kiểm chuẩn | Chỉ mục sử dụng | Logical Reads (Trước → Sau) | Mức giảm IO | Thời gian Elapsed (Trước → Sau) | Kế hoạch thực thi (Trước → Sau) |
| :--- | :--- | :---: | :---: | :---: | :--- |
| **Truy vấn 1** (Lọc bảng + hành động + ngày) | `ix_nhat_ky_bang_hanh_dong_thoi_gian` | `2.522` → `22` | **-99,1%** | `37 ms` → `1 ms` | Clustered Index Scan → Nonclustered Index Seek (Covering) |
| **Truy vấn 2** (Lọc sự cố `THAT_BAI` gần nhất) | `ix_nhat_ky_that_bai_filtered` | `2.522` → `28` | **-98,9%** | `27 ms` → `1 ms` | Clustered Index Scan → Filtered Index Seek |
| **Truy vấn 3** (Thống kê thao tác theo tài khoản) | `ix_nhat_ky_tai_khoan_thoi_gian` | `273` → `6` | **-97,8%** | `2 ms` → `1 ms` | Index Scan → Nonclustered Index Seek (Covering) |

---

## 4. Xử lý Giao dịch & Đồng thời – Kịch bản 50 SV / 1 chỗ trống

### 4.1. Nguyên nhân lỗi Overbooking (Check-Then-Act / Lost Update)
Nếu thực hiện `SELECT COUNT(*)` kiểm tra sĩ số mà **không có khóa ghi**, nhiều phiên đồng thời cùng đọc thấy `so_da_dang_ky = 50 < 51` ở mức cô lập `READ COMMITTED`, sau đó đồng loạt `INSERT INTO dbo.dang_ky_hoc_phan`, làm sĩ số thực tế vượt quá giới hạn `si_so_toi_da`.

### 4.2. Giải pháp khắc phục trong SQL Server 2022
1. Bật `READ_COMMITTED_SNAPSHOT ON` trên `dt4hocphan` để các truy vấn đọc danh sách lớp không bị chặn lẫn nhau.
2. Trong `dbo.sp_dang_ky_hoc_phan`, đặt khóa bi quan cấp dòng **`WITH (UPDLOCK, ROWLOCK)`** ngay tại bước đọc dòng lớp mục tiêu trong `dbo.lop_hoc_phan`:
   - 50 giao dịch đồng thời vào cùng 1 `lop_hoc_phan_id` sẽ xếp hàng tuần tự trên đúng 1 khóa dòng đó (không khóa cả bảng, không gây deadlock).
   - Giao dịch đầu tiên đọc `COUNT(*) = 0 < 1`, thực hiện `INSERT` và `COMMIT`.
   - 49 giao dịch tiếp theo lần lượt nhận khóa, đọc lại `COUNT(*) = 1 >= 1` và bị chặn tức thì với mã lỗi `50007` (*"Lớp học phần đã đủ sĩ số tối đa."*).

### 4.3. Kết quả kiểm thử thực tế (`tests/kiem_thu_dong_thoi_50_sv.py`)
Sử dụng `ThreadPoolExecutor(max_workers=50)` kết hợp `threading.Barrier(50)` để giải phóng đồng thời đúng 50 kết nối `pyodbc` vào lớp tạm có `si_so_toi_da = 1`:
- Tổng số luồng đồng thời: **50**
- Số đăng ký thành công: **1**
- Số bị chặn hợp lệ với mã lỗi `50007`: **49**
- Số lỗi khác / Deadlock: **0**
- Số dòng `DA_DANG_KY` thực tế trong DB: **1 / 1** (PASS 100%, không overbooking).

---

## 5. Bộ kiểm thử tự động tầng dữ liệu (18 ca `pytest` ≥ ngưỡng 15)

Chạy trực tiếp trên SQL Server 2022 thật (`tests/test_tang_du_lieu.py`):
- `test_01` – `test_02`: Xác minh đủ 15 bảng vật lý 3NF và quy mô dữ liệu ≥ 10.000 & ≥ 100.000 dòng.
- `test_03` – `test_10`: Kiểm thử vi phạm ràng buộc `CHECK` (tín chỉ, tự tiên quyết, điểm > 10, trạng thái hủy thiếu thời gian), `UNIQUE` (mã HP, cặp SV–lớp), `FOREIGN KEY` không tồn tại và `ON DELETE CASCADE` (`lop_hoc_phan → lich_hoc`).
- `test_11` – `test_12`: Kiểm thử Trigger chặn trùng phòng học (`51001`) và trùng lịch giảng viên (`51002`).
- `test_13` – `test_15`: Kiểm thử SP nhập điểm 3 thành phần (`CHO_DUYET`) → Đào tạo duyệt (`DA_DUYET`), quy tắc chặn học lại môn `≥ C+` (`50008`) & cho phép học lại môn `≤ C`, chặn trùng TKB sinh viên (`50006`), hủy đăng ký và Trigger ghi nhật ký kiểm toán.
- `test_16` – `test_18`: Kiểm thử TVF Recursive CTE (`IT499` sâu 5 bậc, 12 nhánh), hàm GPA tích lũy, phân quyền ẩn cột nhạy cảm `vw_sinh_vien_cong_khai`, tính bất biến `nhat_ky_kiem_toan` (`DENY UPDATE/DELETE`), đủ 6 chỉ mục tối ưu và bài test đồng thời 50 SV / 1 chỗ.
