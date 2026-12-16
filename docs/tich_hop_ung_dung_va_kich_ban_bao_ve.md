# M4 – Tích hợp Ứng dụng & Kịch bản Trình diễn Bảo vệ DT04

- **Đề tài:** DT04 – Hệ thống Đăng ký Học phần (`dt4hocphan` – Microsoft SQL Server 2022)
- **Phụ trách mảng Ứng dụng, Docker & Kịch bản CTE đệ quy:** Nguyễn Tiến Lộc (`75DCEN21253`)

---

## 1. Kiến trúc 3 tầng & Ánh xạ ORM (`backend/`, `frontend/`)

- **Tầng CSDL (`sqlserver`):** Microsoft SQL Server 2022 lưu 15 bảng 3NF, Views, Functions, Stored Procedures, Triggers và Roles.
- **Tầng Backend (`backend/` – Django 5.2 + DRF + `drf-spectacular`):**
  - Ánh xạ 15 bảng vật lý trong `backend/dang_ky/models.py` (`db_table` trùng khớp 100% tên bảng SQL Server) và 4 migration (`0001`–`0004`).
  - Tổ chức tầng truy cập dữ liệu theo **Repository Pattern** (`backend/dang_ky/kho_du_lieu/`): `kho_tai_khoan.py`, `kho_hoc_phan.py`, `kho_dang_ky.py`, `kho_dao_tao.py`, `kho_quan_tri.py`.
  - Gọi trực tiếp Stored Procedure (`sp_dang_ky_hoc_phan`, `sp_huy_dang_ky_hoc_phan`, `sp_nhap_diem_hoc_phan`, `sp_duyet_diem_hoc_phan`, `sp_thong_ke_ket_qua_hoc_ky`), TVF Recursive CTE (`fn_lay_chuoi_tien_quyet`), Window Function (`RANK() OVER`) và các View qua tham số hóa `%s` (tuyệt đối không nối chuỗi SQL).
  - Mật khẩu băm bằng `Argon2PasswordHasher` / `BCryptSHA256PasswordHasher`; toàn bộ thông tin kết nối đọc từ biến môi trường `.env` với tài khoản quyền tối thiểu `dt4_app_user`.
  - Tài liệu OpenAPI / Swagger tự động tại `http://localhost:8000/api/docs/` (và qua Nginx tại `http://localhost:8080/api/docs/`).
- **Tầng Frontend (`frontend/` – Nginx + Django Templates + Tailwind CSS + JS thuần):**
  - Đáp ứng đủ 4 vai trò: **Sinh viên** (Tổng quan, Đăng ký học phần, Thời khóa biểu, Bảng điểm & Gợi ý cải thiện, Chuỗi tiên quyết), **Giảng viên** (Lớp giảng dạy, Nhập điểm gửi duyệt), **Bộ phận đào tạo** (Quản lý học phần, Mở/Sửa/Xóa lớp & Xếp lịch, Duyệt điểm sinh viên, Chuỗi tiên quyết), **Quản trị viên** (Tài khoản, Nhật ký kiểm toán, Thống kê, Chuỗi tiên quyết).

### Danh sách ≥ 6 nghiệp vụ chính chạy đầu–cuối qua ORM & Stored Procedure
1. Xác thực & phân quyền 4 vai trò (Argon2 + Cookie Session).
2. Tra cứu, lọc lớp học phần theo học kỳ/khoa/thứ và kiểm tra điều kiện đăng ký (tính trạng thái trùng lịch, học lại `≤ C`, chặn `≥ C+`).
3. Đăng ký học phần qua `EXEC dbo.sp_dang_ky_hoc_phan` & Hủy đăng ký qua `EXEC dbo.sp_huy_dang_ky_hoc_phan`.
4. Xem thời khóa biểu tuần (`vw_thoi_khoa_bieu_sinh_vien`) & Bảng điểm / GPA tích lũy / Xếp hạng ngành / Gợi ý học cải thiện.
5. **Tra cứu chuỗi môn tiên quyết nhiều bậc bằng Recursive CTE (`fn_lay_chuoi_tien_quyet`)** qua Web UI (`/chuoi-tien-quyet/`) và API (`/api/hoc-phan/<id>/tien-quyet/`).
6. Mở/sửa/xóa lớp & xếp lịch phòng (Trigger chống trùng phòng/GV), đóng/mở cổng đăng ký học kỳ.
7. Quy trình nhập điểm 2 cấp: Giảng viên nhập 3 thành phần (`CHO_DUYET`) → Bộ phận đào tạo duyệt (`DA_DUYET`).
8. Tra cứu 105.000+ bản ghi nhật ký kiểm toán (`nhat_ky_kiem_toan`) & thống kê hệ thống.

---

## 2. Kịch bản Trình diễn Bảo vệ Bắt buộc cho DT04 (10 phút Demo)

### Kịch bản 1: Lớp còn 1 chỗ, 50 sinh viên đăng ký cùng lúc (Nguyễn Duy Mạnh thực hiện)
1. **Chạy lệnh trình diễn trực tiếp:**
   ```bash
   docker compose exec backend python /tests/kiem_thu_dong_thoi_50_sv.py
   ```
2. **Kết quả quan sát & giải thích:**
   - 50 luồng đồng thời được giữ tại `threading.Barrier(50)` và đồng loạt gọi `EXEC dbo.sp_dang_ky_hoc_phan` vào lớp có `si_so_toi_da = 1`.
   - Đúng **1 sinh viên thành công**, **49 sinh viên bị chặn hợp lệ (`50007`)**, **0 deadlock**, số dòng `DA_DANG_KY` thực tế trong CSDL = **1**.
   - Giải thích cơ chế khóa `WITH (UPDLOCK, ROWLOCK)` trên `dbo.lop_hoc_phan` + `READ_COMMITTED_SNAPSHOT` + Filtered Index `ix_dang_ky_lop_hieu_luc_filtered`.

### Kịch bản 2: CTE đệ quy liệt kê chuỗi môn tiên quyết (Nguyễn Tiến Lộc thực hiện)
Có thể trình diễn đồng thời cả **3 lớp (T-SQL → API Swagger → Giao diện Web)**:
1. **Chạy gộp cả 2 kịch bản bảo vệ bằng 1 lệnh duy nhất:**
   ```bash
   docker compose exec backend python /tests/demo_bao_ve_dt04.py
   ```
   Hiển thị cây đệ quy 5 bậc (12 nhánh) của `IT499 – Khóa luận tốt nghiệp` (`IT499 → IT304/IT401 → IT302/IT301 → IT202/IT201/IT203 → IT102/IT103 → IT101`) và danh sách 15 học phần có chuỗi tiên quyết sâu ≥ 3 bậc (tối đa 6 bậc ở `IT403`).
2. **Chạy trực tiếp truy vấn T-SQL (Câu 15 & Câu 16 trong `sql/queries.sql` hoặc `dbo.fn_lay_chuoi_tien_quyet`):**
   ```sql
   SELECT cap_do, ma_hoc_phan_cha, ma_hoc_phan, ten_hoc_phan, loai_rang_buoc, duong_dan
   FROM dbo.fn_lay_chuoi_tien_quyet((SELECT id FROM dbo.hoc_phan WHERE ma_hoc_phan = N'IT499'))
   ORDER BY cap_do, duong_dan;
   ```
   Giải thích phần neo (Anchor Member `cap_do = 1`), phần đệ quy (`UNION ALL` với `cap_do + 1`), và điều kiện chống vòng lặp vô hạn (`CHARINDEX(CONCAT('|', hp_tq.id, '|'), dau_vet) = 0 AND cap_do < 10`).
3. **Trình diễn trực quan trên Web UI & Swagger:**
   - Mở `http://localhost:8080/chuoi-tien-quyet/` (đăng nhập bằng `sv0002`, `daotao01`, hoặc `admin`), chọn `IT499` hoặc `IT403` để xem sơ đồ phân cấp theo bậc + bảng đường dẫn đệ quy.
   - Mở Swagger `http://localhost:8080/api/docs/` gọi `GET /api/hoc-phan/{id}/tien-quyet/`.

### Kịch bản bổ sung trong phần Demo 10 phút
- **Phan Duy Linh:** Thử xếp trùng phòng/trùng GV trên `/dao-tao/mo-lop/` để thấy Trigger chặn lỗi `51001`/`51002`, sau đó chạy kịch bản Backup → xóa nhầm → Restore `.bak`.
- **Nguyễn Duy Mạnh:** Chạy `pytest /tests -v -o cache_dir=/tmp/pytest_cache` (18/18 PASS) và đối chiếu số đo `STATISTICS IO/TIME` giảm >97,8% Logical Reads.
- **Nguyễn Tiến Lộc / Tống Ngọc Lan:** Demo luồng đăng ký học phần (`sv0002` bị chặn học lại `IT106` đạt `C+` với lỗi `50008`, `sv0420` được phép đăng ký học lại `IT210` điểm `C`) và luồng Giảng viên `gv001` nhập điểm → Đào tạo `daotao01` duyệt điểm.
