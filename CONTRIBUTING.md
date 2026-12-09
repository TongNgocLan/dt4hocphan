# Hướng dẫn Đóng góp & Phân công Nhiệm vụ (Nhóm 7 – 75DCHT23)

Tài liệu này quy định phân công công việc đồng đều giữa 5 thành viên **Nhóm 7** (lớp **75DCHT23**, GVHD: **ThS. NCS Trần Đức Thắng**) cho đồ án môn Cơ sở dữ liệu **DT04 – Hệ thống Đăng ký Học phần** (Microsoft SQL Server 2022 — đã được GVHD chấp thuận), chia cân bằng trực tiếp theo **tệp T-SQL trọng tâm (~16%–23% số dòng SQL độc lập mỗi thành viên)** kèm phần tài liệu và ứng dụng gắn với nghiệp vụ đó.

---

## 1. Phân công đóng góp theo file SQL & Ứng dụng (~20% / thành viên)

Mỗi thành viên tự viết, commit, giải thích nhóm file SQL phụ trách và **4 câu truy vấn trong `sql/queries/`** (tổng 20 câu được gộp vào `sql/queries.sql`).

| STT | Họ và tên | Mã SV | Vai trò chính | Tệp SQL phụ trách (Tỷ lệ dòng SQL) | Tài liệu & Tệp Ứng dụng đi kèm | Nhánh Git đề xuất |
| :-: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | **Tống Ngọc Lan** | `75DCHT21337` | Trưởng nhóm / Phân tích nghiệp vụ (M1), View, Function & Phân quyền | `001_views.sql` (4 View), `002_functions.sql` (3 Function, có CTE đệ quy), `001_phan_quyen_va_vai_tro.sql` (3 Role `GRANT/REVOKE`, `dt4_app_user`), Câu 01–04 (`01_truy_van_join_nghiep_vu.sql`) — **570 dòng SQL (19,5%)** | `README.md`, `CONTRIBUTING.md`, `.gitignore`, `docs/M1_dac_ta_yeu_cau.md`, luồng Sinh viên & Xác thực (`xac_thuc.py`, `kho_tai_khoan.py`, `kho_dang_ky.py`, `xu_ly_dang_ky.js`, 4 màn hình SV) | `feat/m1_dac_ta_view_function_bao_mat` |
| 2 | **Nguyễn Thị Thuỳ Linh** | `75DCHT21344` | Thiết kế CSDL (M2: ERD, 3NF, DDL, Migration & Trigger) | `000_khoi_tao_database.sql`, `001_khoi_tao_luoc_do.sql` (15 bảng 3NF), `004_triggers.sql` (3 Trigger chặn trùng phòng/GV & audit log), Câu 05–08 (`02_truy_van_outer_join_va_nhom.sql`) — **632 dòng SQL (21,6%)** | `docs/erd_dt4hocphan.mmd`, `docs/erd_dt4hocphan.drawio`, `docs/thiet_ke_csdl_3nf_va_tu_dien.md`, `models.py`, Django `migrations/` (`0001`–`0004`), `kho_hoc_phan.py`, `chuoi_tien_quyet.html` | `feat/m2_thiet_ke_luoc_do_trigger` |
| 3 | **Phan Duy Linh** | `75DCHT21346` | Lập trình Stored Procedure & Nghiệp vụ Đào tạo / Giảng viên | `003_stored_procedures.sql` (toàn bộ 5 SP: đăng ký khóa `UPDLOCK, ROWLOCK` & học lại `≤ C`, hủy ĐK, nhập điểm, duyệt điểm 2 cấp, thống kê), Câu 09–12 (`03_truy_van_thong_ke_va_tuong_quan.sql`) — **669 dòng SQL (22,9%)** | `docs/lap_trinh_csdl_va_bao_mat.md`, luồng Đào tạo & Giảng viên (`kho_dao_tao.py`, `xu_ly_dao_tao.js`, `xu_ly_giang_vien.js`, 5 template ĐT/GV) | `feat/m3_stored_procedures_va_dao_tao` |
| 4 | **Nguyễn Duy Mạnh** | `75DCHT21364` | Dữ liệu giao dịch, Chỉ mục, Hiệu năng, Backup/Restore & Đồng thời | `002_du_lieu_giao_dich_va_hieu_nang.sql` (12k ĐK & 105k audit), `001_chi_muc_toi_uu.sql` (6 Index), `002_do_hieu_nang_truy_van.sql`, `backup/` (`001`, `002`), Câu 17–20 (`05_truy_van_window_va_phep_chia.sql`) — **478 dòng SQL (16,4%)** + 548 dòng test SQL | `docs/hieu_nang_va_dong_thoi.md`, `ket_qua_do_hieu_nang.md`, `nap_du_lieu_mau.py`, `tests/test_tang_du_lieu.py`, `tests/kiem_thu_dong_thoi_50_sv.py`, luồng Quản trị (`kho_quan_tri.py`, `xu_ly_quan_tri.js`, 3 template QT), `docker-compose.yml`, `.env.example`, Nginx | `feat/m4_hieu_nang_chi_muc_backup_dong_thoi` |
| 5 | **Nguyễn Tiến Lộc** | `75DCEN21253` | Dữ liệu danh mục, Truy vấn CTE đệ quy & Tích hợp API / Swagger | `001_du_lieu_danh_muc.sql` (thang điểm 8 bậc UTT, cây tiên quyết 6 bậc, 1.200 SV, 240 lớp), Câu 13–16 (`04_truy_van_tuong_quan_va_cte_de_quy.sql`), file gộp `sql/queries.sql` — **574 dòng SQL (19,6%)** | `docs/tich_hop_ung_dung_va_kich_ban_bao_ve.md`, `tests/demo_bao_ve_dt04.py`, tầng Backend API/Swagger (`cau_hinh/*`, `views.py`, `serializers.py`, `urls.py`, `views_giao_dien.py`, `Dockerfile`), Frontend shell (`base.html`, `dang_nhap.html`, `chung.js`, `dang_nhap.js`, CSS) | `feat/m4_seed_danh_muc_cte_va_api` |

---

## 2. Phân công chương báo cáo & phần trình diễn khi bảo vệ

| Thành viên | Chương báo cáo phụ trách (30–50 trang) | Nội dung demo & vấn đáp SQL trực tiếp khi bảo vệ |
| :--- | :--- | :--- |
| **Tống Ngọc Lan** | Chương 1 (Tổng quan), Chương 2 (Phân tích yêu cầu), Chương 8 (Kết luận), Phụ lục phân công & AI | Giải thích M1 (18 UC, 14 BR), 4 View (`vw_sinh_vien_cong_khai`), 3 Function (`fn_tinh_diem_tong_ket`, `fn_tinh_gpa_tich_luy`, `fn_lay_chuoi_tien_quyet`), phân quyền 3 Role `GRANT/REVOKE` & Câu 01–04 |
| **Nguyễn Thị Thuỳ Linh** | Chương 3 (Thiết kế CSDL: ERD, 3NF, Lược đồ vật lý), Phụ lục Từ điển dữ liệu 15 bảng | Giải thích ERD 15 bảng, chứng minh 3NF, DDL & `ON DELETE CASCADE/SET NULL/NO ACTION`, demo 3 Trigger chặn trùng phòng/GV (`51001`/`51002`) & Câu 05–08 |
| **Phan Duy Linh** | Chương 4 (Cài đặt Stored Procedure, xử lý lỗi & giao dịch, luồng duyệt điểm 2 cấp) | Giải thích 5 Stored Procedure, cơ chế khóa `WITH (UPDLOCK, ROWLOCK)`, quy tắc học lại từ điểm `C` trở xuống (`50008`), demo duyệt điểm 2 cấp & Câu 09–12 |
| **Nguyễn Duy Mạnh** | Chương 5 (Truy vấn & Tối ưu chỉ mục), Chương 6 (Giao dịch, Đồng thời & Backup/Restore) | **Kịch bản bảo vệ 1 (DT04):** chạy 50 SV / 1 chỗ (`kiem_thu_dong_thoi_50_sv.py`), chạy `pytest` 18 ca, trình bày `STATISTICS IO/TIME` giảm >97,8% IO, diễn tập Backup/Restore `.bak` & Câu 17–20 |
| **Nguyễn Tiến Lộc** | Chương 7 (Tích hợp ứng dụng ORM, API Swagger, Frontend, Docker) & dựng Video demo ≤ 7 phút | **Kịch bản bảo vệ 2 (DT04):** chạy CTE đệ quy chuỗi tiên quyết (`IT499`) trên SQL + Swagger + `/chuoi-tien-quyet/`, giải thích dữ liệu danh mục 8 bậc UTT, API & Câu 13–16 |

---

## 3. Quy chuẩn đặt tên, chú thích & bảo mật

1. **Đặt tên nghiệp vụ:** Sử dụng tiếng Việt không dấu `snake_case` (ví dụ: `dang_ky_hoc_phan`, `fn_lay_chuoi_tien_quyet`, `xu_ly_dang_ky.js`). Giữ nguyên tiếng Anh đối với tên/từ khóa chuẩn của framework và hệ thống (`models.py`, `views.py`, `docker-compose.yml`, `README.md`, `CONTRIBUTING.md`, `queries.sql`).
2. **Quy tắc chú thích trong mã nguồn:** Trong toàn bộ file code (`.py`, `.sql`, `.html`, `.js`, `.css`), tuyệt đối không ghi tên thành viên và không viết khung tiêu đề giới thiệu ở đầu file; chỉ chú thích ngắn gọn logic xử lý.
3. **Vệ sinh Git & Bảo mật:**
   - Tuyệt đối không commit file `.env`, mật khẩu thật hoặc file backup `*.bak` / `*.mdf` / `*.ldf`.
   - Mỗi thành viên dùng đúng tài khoản Git cá nhân, làm việc trên nhánh riêng (`feat/...`), tạo Pull Request có ít nhất 1 thành viên khác review rồi mới merge vào `main`.
   - Chỉ gắn tag `final` sau khi toàn bộ 5 thành viên đã merge đủ code, tài liệu `docs/`, báo cáo PDF và slide bảo vệ.
