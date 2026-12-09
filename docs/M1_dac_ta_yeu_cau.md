# M1 – Đặc tả Yêu cầu Hệ thống (DT04 – Hệ thống Đăng ký Học phần)

- **Học phần:** Đồ án Cơ sở dữ liệu
- **Nhóm thực hiện:** Nhóm 7 – Lớp `75DCHT23` (Trường Đại học Công nghệ Giao thông vận tải)
- **Giảng viên hướng dẫn:** ThS. NCS Trần Đức Thắng
- **Phụ trách mốc M1:** Tống Ngọc Lan (`75DCHT21337` – Trưởng nhóm / Phân tích nghiệp vụ)

---

## 1. Tổng quan bài toán & Phạm vi hệ thống

### 1.1. Bối cảnh và mục tiêu
Hệ thống **DT04 – Đăng ký Học phần** giải quyết bài toán tổ chức đào tạo theo hệ thống tín chỉ tại bậc đại học (áp dụng quy chế điểm chữ 8 bậc và công thức tính điểm tổng kết của Trường Đại học Công nghệ Giao thông vận tải). Vào mỗi đợt mở cổng đăng ký tín chỉ, hàng trăm đến hàng nghìn sinh viên đồng thời truy cập để chọn lớp học phần, dẫn đến các thách thức cốt lõi ở tầng Cơ sở dữ liệu:
1. **Tranh chấp đồng thời (Concurrency / Overbooking):** Khi một lớp học phần chỉ còn đúng 1 chỗ trống nhưng có nhiều sinh viên gửi yêu cầu đăng ký cùng lúc (kịch bản chuẩn: 50 sinh viên / 1 chỗ), CSDL phải bảo đảm tuyệt đối chỉ đúng 1 giao dịch thành công và không phát sinh vượt sĩ số hoặc deadlock.
2. **Toàn vẹn lịch học và tài nguyên:** Một sinh viên không thể đăng ký 2 lớp trùng lịch; một phòng học hoặc một giảng viên không thể dạy 2 lớp trùng thứ, trùng tiết trong cùng khung tuần của cùng học kỳ.
3. **Ràng buộc học vụ & tính điểm tích lũy:** Quản lý danh mục học phần, quan hệ tiên quyết đa cấp (truy vết bằng Recursive CTE), giới hạn tín chỉ mỗi học kỳ, quy trình nhập điểm thành phần của giảng viên → duyệt điểm của bộ phận đào tạo, quy đổi điểm chữ/hệ 4, tính GPA tích lũy + xếp hạng bằng Window Function, và chính sách cho phép đăng ký học lại/cải thiện các môn từ điểm `C` trở xuống.
4. **Kiểm toán và phân quyền tối thiểu:** Ghi nhận bất biến nhật ký kiểm toán (`nhat_ky_kiem_toan`) với mọi thao tác đăng ký/hủy/nhập điểm và tách biệt quyền truy cập CSDL theo từng vai trò.

### 1.2. Phạm vi triển khai
- **Trong phạm vi:** Quản lý danh mục (Khoa, Ngành học, Phòng học, Học kỳ, Học phần, Tiên quyết, Thang điểm 8 bậc); Quản lý tài khoản và phân quyền 4 vai trò; Mở lớp học phần & xếp lịch phòng học; Đăng ký/Hủy học phần thời gian thực; Thời khóa biểu tuần; Tra cứu chuỗi môn tiên quyết (Recursive CTE); Nhập điểm 3 thành phần (Giảng viên) và Duyệt điểm (Bộ phận đào tạo); Bảng điểm chi tiết, GPA tích lũy, xếp hạng ngành và gợi ý học cải thiện; Nhật ký kiểm toán & thống kê hệ thống; Sao lưu và phục hồi CSDL.
- **Ngoài phạm vi:** Cổng thanh toán học phí trực tuyến, quản lý ký túc xá, quản lý thư viện và xếp lịch thi cuối kỳ tự động.

### 1.3. Lựa chọn công nghệ và lý do
- **Hệ quản trị CSDL:** **Microsoft SQL Server 2022** (đã được giảng viên hướng dẫn ThS. NCS Trần Đức Thắng chấp thuận cho Nhóm 7 sử dụng thay cho MySQL trong bảng danh mục gốc) vì hỗ trợ mạnh T-SQL Stored Procedure, `WITH (UPDLOCK, ROWLOCK)`, `READ_COMMITTED_SNAPSHOT`, Filtered Index + Covering Index (`INCLUDE`), Table-Valued Function đệ quy (`WITH CTE`), Database Role `GRANT/REVOKE` chi tiết và công cụ `BACKUP/RESTORE` chuẩn doanh nghiệp.
- **Backend & ORM:** Python 3.12 + Django 5.2 LTS + Django REST Framework + `drf-spectacular` (OpenAPI/Swagger), kết nối SQL Server qua `mssql-django` và `pyodbc` (ODBC Driver 18).
- **Frontend & Triển khai:** Nginx + Django Templates + Tailwind CSS CDN; đóng gói đồng bộ bằng Docker Compose (`sqlserver`, `khoi_tao_csdl`, `backend`, `frontend`).

---

## 2. Danh sách tác nhân (4 tác nhân ≥ ngưỡng tối thiểu 3)

| Mã tác nhân | Tên tác nhân | Mô tả vai trò & quyền hạn nghiệp vụ | Role SQL Server tương ứng |
| :---: | :--- | :--- | :--- |
| **A1** | **Sinh viên** (`SINH_VIEN`) | Xem tổng quan tiến độ học tập, tìm kiếm/lọc lớp học phần mở, đăng ký/hủy học phần trong thời gian mở cổng, xem thời khóa biểu tuần, tra cứu chuỗi môn tiên quyết, xem bảng điểm chi tiết, GPA và gợi ý học cải thiện. | `role_sinh_vien` |
| **A2** | **Giảng viên** (`GIANG_VIEN`) | Xem danh sách các lớp học phần được phân công giảng dạy và lịch dạy trong kỳ, xem danh sách sinh viên trong lớp, nhập điểm 3 thành phần (`CC`, `GK`, `CK`) và gửi sang Phòng Đào tạo chờ duyệt. | `role_bo_phan_dao_tao` (phạm vi lớp phụ trách, kiểm soát thêm ở tầng ứng dụng) |
| **A3** | **Bộ phận đào tạo** (`BO_PHAN_DAO_TAO`) | Quản lý danh mục học phần và ràng buộc tiên quyết; quản lý học kỳ và đóng/mở cổng đăng ký; mở lớp, sửa/xóa lớp và xếp lịch/phòng học; duyệt hoặc từ chối bảng điểm giảng viên đã nộp; xem thống kê kết quả học kỳ. | `role_bo_phan_dao_tao` |
| **A4** | **Quản trị viên hệ thống** (`QUAN_TRI_VIEN`) | Quản lý tài khoản người dùng (tạo tài khoản, đổi trạng thái hoạt động, phân vai trò); tra cứu nhật ký kiểm toán (`nhat_ky_kiem_toan`); theo dõi thống kê tổng quan toàn hệ thống; vận hành sao lưu và phục hồi CSDL. | `role_quan_tri_vien` |

---

## 3. Sơ đồ và Danh sách Use Case (18 Use Case ≥ ngưỡng tối thiểu 15)

```mermaid
flowchart LR
    SV((Sinh viên))
    GV((Giảng viên))
    DT((Bộ phận đào tạo))
    QT((Quản trị viên))

    subgraph XacThuc["Nhóm 1: Xác thực & Tra cứu chung"]
        UC01["UC01: Đăng nhập / Đăng xuất"]
        UC02["UC02: Xem thông tin cá nhân & đổi học kỳ"]
        UC03["UC03: Tra cứu chuỗi tiên quyết (CTE đệ quy)"]
    end

    subgraph NghiepVuSV["Nhóm 2: Nghiệp vụ Sinh viên"]
        UC04["UC04: Xem tổng quan KPI & tiến độ tín chỉ"]
        UC05["UC05: Tìm kiếm & lọc lớp học phần đang mở"]
        UC06["UC06: Đăng ký lớp học phần (SP khóa đồng thời)"]
        UC07["UC07: Hủy đăng ký học phần"]
        UC08["UC08: Xem thời khóa biểu tuần & lịch sử ĐK"]
        UC09["UC09: Xem bảng điểm, GPA & gợi ý cải thiện"]
    end

    subgraph NghiepVuGV["Nhóm 3: Nghiệp vụ Giảng viên"]
        UC10["UC10: Xem lớp giảng dạy & lịch dạy theo kỳ"]
        UC11["UC11: Nhập điểm 3 thành phần gửi chờ duyệt"]
    end

    subgraph NghiepVuDT["Nhóm 4: Nghiệp vụ Bộ phận Đào tạo"]
        UC12["UC12: Quản lý danh mục học phần & tiên quyết"]
        UC13["UC13: Quản lý học kỳ & đóng/mở cổng đăng ký"]
        UC14["UC14: Mở, sửa, xóa lớp học phần & xếp lịch phòng"]
        UC15["UC15: Duyệt / Từ chối bảng điểm sinh viên"]
    end

    subgraph NghiepVuQT["Nhóm 5: Quản trị & Kiểm toán"]
        UC16["UC16: Quản lý tài khoản người dùng"]
        UC17["UC17: Tra cứu nhật ký kiểm toán (Audit Log)"]
        UC18["UC18: Xem thống kê hệ thống & Sao lưu/Phục hồi"]
    end

    SV --> UC01 & UC02 & UC03 & UC04 & UC05 & UC06 & UC07 & UC08 & UC09
    GV --> UC01 & UC02 & UC03 & UC10 & UC11
    DT --> UC01 & UC02 & UC03 & UC12 & UC13 & UC14 & UC15
    QT --> UC01 & UC02 & UC03 & UC16 & UC17 & UC18
```

### Bảng đặc tả chi tiết 18 Use Case

| Mã UC | Tên Use Case | Tác nhân | Tiền điều kiện | Luồng sự kiện chính & Hậu điều kiện | Đối tượng CSDL tác động |
| :---: | :--- | :--- | :--- | :--- | :--- |
| **UC01** | Đăng nhập / Đăng xuất hệ thống | A1, A2, A3, A4 | Tài khoản tồn tại và `dang_hoat_dong = 1` | Kiểm tra tên đăng nhập, đối chiếu mật khẩu băm Argon2/Bcrypt, cập nhật `lan_dang_nhap_cuoi`, cấp session an toàn. Đăng xuất hủy session. | `tai_khoan`, `nhat_ky_kiem_toan` |
| **UC02** | Xem thông tin cá nhân & chọn học kỳ làm việc | A1, A2, A3, A4 | Đã đăng nhập | Hiển thị họ tên, mã SV/GV, vai trò và tải danh sách học kỳ để lọc toàn bộ dữ liệu theo học kỳ được chọn. | `tai_khoan`, `sinh_vien`, `giang_vien`, `hoc_ky` |
| **UC03** | Tra cứu chuỗi môn tiên quyết nhiều bậc | A1, A2, A3, A4 | Đã đăng nhập | Chọn 1 học phần bất kỳ (mặc định `IT499`), hệ thống gọi TVF Recursive CTE `fn_lay_chuoi_tien_quyet` liệt kê đầy đủ các bậc tiên quyết, đường dẫn đệ quy và trạng thái đạt của sinh viên. | `hoc_phan`, `tien_quyet`, `fn_lay_chuoi_tien_quyet` |
| **UC04** | Xem tổng quan tiến độ học tập (Dashboard) | A1 | Đăng nhập vai trò Sinh viên | Tính số tín chỉ đã ĐK / tối đa trong kỳ, GPA tích lũy, thứ hạng ngành (Window Function `RANK()`), số môn đạt và trạng thái cổng ĐK. | `dang_ky_hoc_phan`, `ket_qua_hoc_tap`, `fn_tinh_gpa_tich_luy` |
| **UC05** | Tìm kiếm & lọc lớp học phần đang mở | A1 | Đăng nhập vai trò Sinh viên | Lọc lớp theo học kỳ, từ khóa mã/tên môn, khoa, thứ trong tuần; hiển thị sĩ số còn lại, cảnh báo trùng lịch, trạng thái đạt `≥ C+` hoặc đủ điều kiện học lại `≤ C`. | `vw_lop_hoc_phan_con_cho`, `lich_hoc`, `ket_qua_hoc_tap` |
| **UC06** | Đăng ký lớp học phần | A1 | Học kỳ & lớp đang mở (`MO_DANG_KY`), trong hạn ĐK | Gọi `sp_dang_ky_hoc_phan`: kiểm tra trạng thái SV, học kỳ/lớp mở, trùng môn trong kỳ, chặn môn đã đạt `≥ C+`, kiểm tra hạn mức tín chỉ, kiểm tra trùng lịch, khóa `UPDLOCK, ROWLOCK` kiểm tra sĩ số rồi ghi nhận `DA_DANG_KY`. Trigger tự ghi audit log. | `sp_dang_ky_hoc_phan`, `dang_ky_hoc_phan`, `trg_kiem_toan_dang_ky_hoc_phan` |
| **UC07** | Hủy đăng ký học phần | A1 | Lớp đã ở trạng thái `DA_DANG_KY`, chưa có điểm, đang trong hạn ĐK | Gọi `sp_huy_dang_ky_hoc_phan`: chuyển `trang_thai = 'DA_HUY'`, ghi `thoi_gian_huy`, `ly_do_huy`, giải phóng 1 chỗ trống. Trigger tự ghi audit log. | `sp_huy_dang_ky_hoc_phan`, `dang_ky_hoc_phan`, `trg_kiem_toan_dang_ky_hoc_phan` |
| **UC08** | Xem thời khóa biểu tuần & lịch sử ĐK | A1 | Đăng nhập vai trò Sinh viên | Hiển thị lưới thời khóa biểu Thứ 2 – Thứ 7 theo 4 ca học từ `vw_thoi_khoa_bieu_sinh_vien` và danh sách giao dịch đăng ký/hủy trong kỳ. | `vw_thoi_khoa_bieu_sinh_vien`, `dang_ky_hoc_phan` |
| **UC09** | Xem bảng điểm chi tiết, GPA & gợi ý cải thiện | A1 | Đăng nhập vai trò Sinh viên | Hiển thị các điểm đã được Đào tạo duyệt từ `vw_bang_diem_chi_tiet`, tính GPA tích lũy, xếp hạng ngành và liệt kê các học phần có điểm cao nhất từ `C` trở xuống kèm dự kiến tăng GPA. | `vw_bang_diem_chi_tiet`, `fn_tinh_gpa_tich_luy`, `thang_diem` |
| **UC10** | Xem danh sách lớp giảng dạy & lịch dạy | A2 | Đăng nhập vai trò Giảng viên | Liệt kê các lớp học phần được phân công theo học kỳ, sĩ số hiện tại, lịch/phòng học và danh sách sinh viên trong lớp. | `lop_hoc_phan`, `lich_hoc`, `dang_ky_hoc_phan` |
| **UC11** | Nhập điểm 3 thành phần gửi chờ duyệt | A2 | Giảng viên phụ trách lớp, sinh viên đang `DA_DANG_KY` | Gọi `sp_nhap_diem_hoc_phan` với `diem_chuyen_can`, `diem_giua_ky`, `diem_cuoi_ky` (0–10) và `trang_thai_duyet = 'CHO_DUYET'`. Điểm chưa công bố lên bảng điểm chính thức cho đến khi được duyệt. | `sp_nhap_diem_hoc_phan`, `ket_qua_hoc_tap`, `trg_kiem_toan_ket_qua_hoc_tap` |
| **UC12** | Quản lý danh mục học phần & tiên quyết | A3 | Đăng nhập vai trò Đào tạo / Quản trị | Thêm mới, cập nhật học phần (số tín chỉ, số tiết LT/TH, khoa quản lý) và quản lý các cặp ràng buộc tiên quyết/song hành. | `hoc_phan`, `tien_quyet`, `khoa` |
| **UC13** | Quản lý học kỳ & đóng/mở cổng đăng ký | A3 | Đăng nhập vai trò Đào tạo / Quản trị | Chuyển trạng thái `dang_mo_dang_ky` của học kỳ; khi đóng cổng tự động chuyển lớp `MO_DANG_KY` sang `DA_KHOA` và khi mở cổng mở lại lớp `DA_KHOA` sang `MO_DANG_KY`. | `hoc_ky`, `lop_hoc_phan` |
| **UC14** | Mở, sửa, xóa lớp học phần & xếp lịch phòng | A3 | Đăng nhập vai trò Đào tạo / Quản trị | Tạo mới, chỉnh sửa sĩ số/giảng viên/trạng thái hoặc xóa lớp chưa có sinh viên; xếp lịch học theo phòng và ca. Trigger `trg_chan_trung_lich_va_phong` tự động chặn trùng phòng học (`51001`) và trùng lịch giảng viên (`51002`). | `lop_hoc_phan`, `lich_hoc`, `phong_hoc`, `trg_chan_trung_lich_va_phong` |
| **UC15** | Duyệt / Từ chối bảng điểm sinh viên | A3 | Có bản ghi điểm `CHO_DUYET` | Bộ phận đào tạo rà soát danh sách điểm giảng viên gửi, gọi `sp_duyet_diem_hoc_phan` cập nhật `DA_DUYET` (công bố lên `vw_bang_diem_chi_tiet` và tính GPA) hoặc `TU_CHOI` kèm lý do để giảng viên chỉnh sửa. | `sp_duyet_diem_hoc_phan`, `ket_qua_hoc_tap`, `vw_bang_diem_chi_tiet` |
| **UC16** | Quản lý tài khoản người dùng | A4 | Đăng nhập vai trò Quản trị viên | Tra cứu tài khoản theo vai trò/từ khóa, tạo mới tài khoản (băm Argon2), khóa/mở khóa trạng thái `dang_hoat_dong`. | `tai_khoan`, `sinh_vien`, `giang_vien` |
| **UC17** | Tra cứu nhật ký kiểm toán (Audit Log) | A4 | Đăng nhập vai trò Quản trị viên | Lọc lịch sử thao tác trên 105.000+ bản ghi theo bảng tác động, hành động, trạng thái (`THANH_CONG`/`THAT_BAI`), tài khoản và khoảng thời gian (tối ưu bằng 3 chỉ mục trên `nhat_ky_kiem_toan`). | `nhat_ky_kiem_toan` |
| **UC18** | Thống kê hệ thống & Sao lưu/Phục hồi CSDL | A4 | Đăng nhập vai trò Quản trị viên | Gọi `sp_thong_ke_ket_qua_hoc_ky` xem tỷ lệ lấp đầy, điểm TB, tỷ lệ đạt/rớt theo từng lớp; thực thi script `BACKUP DATABASE` / `RESTORE DATABASE` phục hồi sự cố xóa nhầm dữ liệu. | `sp_thong_ke_ket_qua_hoc_ky`, `sql/backup/` |

---

## 4. Quy tắc nghiệp vụ đánh mã (14 quy tắc `BR01`–`BR14` ≥ ngưỡng tối thiểu 10)

| Mã BR | Tên quy tắc nghiệp vụ | Mô tả chi tiết | Cơ chế thực thi trong CSDL SQL Server |
| :---: | :--- | :--- | :--- |
| **BR01** | Trạng thái sinh viên hợp lệ | Chỉ sinh viên có trạng thái học tập `DANG_HOC` mới được phép đăng ký học phần. | `sp_dang_ky_hoc_phan` (Bước 1, mã lỗi `50001`), `ck_sinh_vien_trang_thai`. |
| **BR02** | Thời hạn và trạng thái cổng đăng ký | Chỉ được đăng ký/hủy khi học kỳ đang bật `dang_mo_dang_ky = 1`, lớp có `trang_thai = 'MO_DANG_KY'` và thời điểm hiện tại nằm trong `[han_bat_dau_dang_ky, han_ket_thuc_dang_ky]`. Đóng cổng học kỳ tự động đồng bộ trạng thái lớp sang `DA_KHOA`. | `sp_dang_ky_hoc_phan` (Bước 2, `50002`), `ck_hoc_ky_han_dk_hop_le`, đồng bộ tại `KhoDaoTao.cap_nhat_cong_dang_ky`. |
| **BR03** | Không đăng ký trùng lớp hoặc trùng môn trong cùng kỳ | Trong cùng 1 học kỳ, mỗi sinh viên chỉ được giữ tối đa 1 lượt `DA_DANG_KY` cho cùng 1 học phần; cặp `(sinh_vien_id, lop_hoc_phan_id)` là duy nhất. | `uq_dang_ky_sv_lop`, `sp_dang_ky_hoc_phan` (Bước 3, `50003`). |
| **BR04** | Chính sách học lại và học cải thiện theo điểm | Sinh viên **được phép** đăng ký học lại / học cải thiện đối với các học phần có điểm cao nhất đã duyệt từ **`C` trở xuống** (`C`, `D+`, `D`, `F` — hệ 4 ≤ `2.00`); **chặn** đăng ký lại các học phần đã đạt từ **`C+` trở lên** (`C+`, `B`, `B+`, `A` — hệ 4 ≥ `2.50`). | `sp_dang_ky_hoc_phan` (Bước 3b, `HAVING MAX(td.diem_he_4) >= 2.50`, mã lỗi `50008`). |
| **BR05** | Hạn mức tín chỉ tối đa trong học kỳ | Tổng số tín chỉ các lớp `DA_DANG_KY` của một sinh viên trong một học kỳ không được vượt quá `hoc_ky.so_tin_chi_toi_da` (mặc định `24` tín chỉ, biên cho phép `1–30`). | `ck_hoc_ky_tin_chi_toi_da`, `sp_dang_ky_hoc_phan` (Bước 4, `50004`). |
| **BR06** | Chống trùng thời khóa biểu sinh viên | Không cho phép sinh viên đăng ký lớp học phần mới có bất kỳ buổi học nào trùng `thu_trong_tuan`, giao nhau về khoảng tiết `[tiet_bat_dau, tiet_ket_thuc]` và giao nhau về khoảng tuần `[tuan_bat_dau, tuan_ket_thuc]` với lớp đã đăng ký trong cùng học kỳ. | `sp_dang_ky_hoc_phan` (Bước 5, `50006`). |
| **BR07** | Giới hạn sĩ số và chống overbooking đồng thời | Số sinh viên `DA_DANG_KY` của mỗi lớp không bao giờ vượt quá `si_so_toi_da`. Khi 50 sinh viên đăng ký đồng thời vào 1 chỗ trống cuối cùng, đúng 1 giao dịch thành công và 49 giao dịch nhận lỗi hết chỗ. | `sp_dang_ky_hoc_phan` (Bước 7: khóa hàng `WITH (UPDLOCK, ROWLOCK)` trên `dbo.lop_hoc_phan`, mã lỗi `50007`) + `READ_COMMITTED_SNAPSHOT`. |
| **BR08** | Điều kiện hủy đăng ký hợp lệ | Chỉ được hủy lớp đang ở trạng thái `DA_DANG_KY`, học kỳ đang mở đăng ký, và lượt đăng ký đó chưa có điểm trong `ket_qua_hoc_tap`. Khi ở trạng thái `DA_HUY` bắt buộc có `thoi_gian_huy`. | `sp_huy_dang_ky_hoc_phan` (`50011`, `50012`), `ck_dang_ky_thoi_gian_huy`. |
| **BR09** | Chống trùng phòng học và trùng lịch giảng viên | Trong cùng học kỳ, hai lớp học phần đang hoạt động không được xếp trùng phòng học hoặc trùng giảng viên tại cùng thứ, giao tiết và giao tuần. | Trigger `trg_chan_trung_lich_va_phong` (`51001` trùng phòng, `51002` trùng giảng viên). |
| **BR10** | Công thức điểm 3 thành phần & thang điểm ĐH Công nghệ GTVT | Điểm tổng kết môn = `0,2 × Chuyên cần + 0,3 × Giữa kỳ + 0,5 × Cuối kỳ` (làm tròn 2 chữ số, mỗi thành phần `0,00–10,00`). Quy đổi sang 8 bậc chữ chuẩn ĐH Công nghệ GTVT: `A (8,50–10,00 → 4,0)`, `B+ (8,00–8,49 → 3,5)`, `B (7,00–7,99 → 3,0)`, `C+ (6,50–6,99 → 2,5)`, `C (5,50–6,49 → 2,0)`, `D+ (5,00–5,49 → 1,5)`, `D (4,00–4,99 → 1,0)`, `F (< 4,00 → 0,0)`. | `fn_tinh_diem_tong_ket`, bảng `thang_diem`, `ck_ket_qua_diem_cc/gk/ck`. |
| **BR11** | Quy trình nhập điểm 2 cấp (Giảng viên → Đào tạo) | Giảng viên nhập điểm lưu ở trạng thái `CHO_DUYET` (chưa hiển thị ở bảng điểm chính thức và chưa tính vào GPA). Bộ phận đào tạo duyệt thành `DA_DUYET` mới chính thức ghi nhận vào bảng điểm và tính GPA; nếu sai có thể `TU_CHOI`. | `sp_nhap_diem_hoc_phan`, `sp_duyet_diem_hoc_phan`, `vw_bang_diem_chi_tiet`, `fn_tinh_gpa_tich_luy`, `ck_ket_qua_trang_thai_duyet`. |
| **BR12** | Tính GPA tích lũy lấy điểm cao nhất mỗi học phần | Khi sinh viên học lại / học cải thiện một học phần nhiều lần, `fn_tinh_gpa_tich_luy` chỉ lấy `MAX(diem_he_4)` đã duyệt của từng học phần nhân số tín chỉ chia tổng tín chỉ các môn đã có điểm duyệt. | `fn_tinh_gpa_tich_luy` (`GROUP BY lhp.hoc_phan_id`). |
| **BR13** | Cấu trúc tiên quyết không tự tham chiếu & không chu trình | Một học phần không được là tiên quyết của chính nó; cặp `(hoc_phan_id, hoc_phan_tien_quyet_id)` là duy nhất; truy vết chuỗi tiên quyết đa cấp bằng Recursive CTE có cơ chế chống lặp vòng vô hạn. | `ck_tien_quyet_khac_nhau`, `uq_tien_quyet_cap`, `fn_lay_chuoi_tien_quyet` (kiểm tra `dau_vet` + `cap_do < 10`). |
| **BR14** | Kiểm toán bất biến và bảo mật quyền tối thiểu | Mọi thao tác đăng ký/hủy/nhập điểm tự động ghi vào `nhat_ky_kiem_toan`; tài khoản ứng dụng `dt4_app_user` bị `DENY UPDATE, DELETE` trên `nhat_ky_kiem_toan`; người dùng ứng dụng chỉ đăng nhập bằng mật khẩu băm Argon2/Bcrypt và tuyệt đối không dùng tài khoản `sa`. | `trg_kiem_toan_dang_ky_hoc_phan`, `trg_kiem_toan_ket_qua_hoc_tap`, `001_phan_quyen_va_vai_tro.sql`, `Argon2PasswordHasher`. |

---

## 5. Kế hoạch thực hiện 15 tuần & Quản lý tiến độ (GitHub Projects)

| Mốc | Tuần | Trọng tâm sản phẩm | Chủ trì | Phối hợp & Review |
| :---: | :---: | :--- | :--- | :--- |
| **M1** | Tuần 1–2 | Chốt đề tài DT04 (SQL Server 2022), hoàn thiện Đặc tả yêu cầu (4 tác nhân, 18 UC, 14 BR), khởi tạo Repo + `README.md` + `CONTRIBUTING.md`. | **Tống Ngọc Lan** | Cả nhóm review nghiệp vụ |
| **M2** | Tuần 3–5 | Thiết kế ERD 15 thực thể (`.mmd`, `.drawio`), chứng minh chuẩn hóa 3NF, Từ điển dữ liệu, viết DDL & Django Migrations (`0001`–`0004`). | **Nguyễn Thị Thuỳ Linh** | Lan rà soát BR; Duy Linh rà soát ràng buộc |
| **M3** | Tuần 6–7 | Hoàn thiện 20 truy vấn nghiệp vụ (`queries.sql` — 4 câu/thành viên), 4 View, 3 Function (Recursive CTE), 5 SP (`UPDLOCK`), 3 Trigger, 3 Role `GRANT/REVOKE`, Backup/Restore. | **Phan Duy Linh** | Cả 5 thành viên commit 4 câu SQL riêng & PR review |
| **M4** | Tuần 8–10 | Sinh dữ liệu mẫu 12k & 105k, tạo 6 chỉ mục + đo `STATISTICS IO/TIME`, tái hiện & test 50 SV / 1 chỗ, 18 ca pytest, tích hợp Django ORM + DRF Swagger + Frontend + Docker. | **Nguyễn Duy Mạnh** & **Nguyễn Tiến Lộc** | Lan nghiệm thu đầu–cuối |
| **Hoàn thiện** | Tuần 11–12 | Chốt báo cáo PDF (30–50 trang, 8 chương), Slide 15 phút, Video demo ≤ 7 phút, rà soát commit/PR của 5 thành viên và gắn tag `final`. | **Tống Ngọc Lan** | Cả nhóm hoàn thiện chương phụ trách |
| **Bảo vệ** | Tuần 13–15 | Trình bày 15 phút, Demo 10 phút (2 kịch bản DT04 + Backup/Restore + App), Vấn đáp cá nhân 15 phút (mỗi thành viên giải thích lược đồ và SQL của mình). | **Toàn bộ 5 thành viên** | Đánh giá chéo ẩn danh |
