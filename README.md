# DT04 – Hệ thống Đăng ký Học phần

Đồ án môn Cơ sở dữ liệu – **Nhóm 7 (Lớp 75DCHT23)**  
Trường Đại học Công nghệ Giao thông vận tải (UTT)  
Giảng viên hướng dẫn: **ThS. NCS Trần Đức Thắng**

---

## 1. Kiến trúc hệ thống

Hệ thống **DT04** được thiết kế theo kiến trúc 3 tầng tách biệt, triển khai đồng bộ qua Docker Compose với cơ sở dữ liệu trung tâm **Microsoft SQL Server 2022** (`dt4hocphan`, đã được giảng viên hướng dẫn chấp thuận thay cho MySQL trong danh mục gốc để khai thác T-SQL, `UPDLOCK/ROWLOCK`, `READ_COMMITTED_SNAPSHOT`, Filtered Index và phân quyền `role_*`).

```mermaid
flowchart LR
    ND["Trình duyệt Web (Sinh viên / Giảng viên / Đào tạo / Quản trị)"] --> FE["Frontend Nginx + Templates + Tailwind (frontend/)"]
    FE -->|REST JSON + Cookie Session| BE["Backend Django 5.2 + DRF + Swagger (backend/)"]
    BE -->|mssql-django + pyodbc + ODBC Driver 18| DB[("SQL Server 2022 - Database: dt4hocphan")]
    DB -->|Views / Stored Procedures / Triggers / Functions| TSQL["Tầng nghiệp vụ & bảo mật T-SQL (sql/)"]
```

### Đặc điểm kỹ thuật trọng tâm
- **Database `dt4hocphan`:** **15 bảng chuẩn hóa 3NF**, bật `READ_COMMITTED_SNAPSHOT` kết hợp khóa bi quan (`WITH (UPDLOCK, ROWLOCK)`) trong `sp_dang_ky_hoc_phan` nhằm chống overbooking khi 50 sinh viên đăng ký cùng lúc vào 1 chỗ cuối.
- **Tầng T-SQL (`sql/`):** 15 bảng vật lý, 12.000 lượt đăng ký, 105.000 dòng nhật ký kiểm toán, 20 truy vấn nghiệp vụ (`queries.sql` & `queries/`), 4 View, 3 Function (có TVF Recursive CTE `fn_lay_chuoi_tien_quyet`), 5 Stored Procedure (có duyệt điểm 2 cấp GV → Đào tạo và học lại từ điểm `C` trở xuống theo thang 8 bậc ĐH Công nghệ GTVT), 3 Trigger, 3 Role CSDL (`role_*`), 6 chỉ mục tối ưu và bộ script Backup/Restore.
- **Tầng Backend (`backend/`):** Python 3.12 + Django 5.2 + DRF + `drf-spectacular` (Swagger/OpenAPI), mô hình Repository, truy vấn tham số hóa, mật khẩu Argon2/Bcrypt, kết nối bằng tài khoản ứng dụng quyền tối thiểu `dt4_app_user`.
- **Tầng Frontend (`frontend/`):** Nginx + Django Templates + Tailwind CSS phục vụ đủ 4 tác nhân: Sinh viên, Giảng viên, Bộ phận đào tạo, Quản trị viên (bao gồm trang tra cứu **Chuỗi tiên quyết Recursive CTE** tại `/chuoi-tien-quyet/`).

---

## 2. Phiên bản công nghệ sử dụng

| Thành phần | Công nghệ / Gói | Phiên bản sử dụng |
| :--- | :--- | :--- |
| Ngôn ngữ Backend | Python | 3.12 (`python:3.12-slim-bookworm`) |
| Web Framework | Django | 5.2 LTS (`>=5.2,<5.3`) |
| REST API & Tài liệu | Django REST Framework & `drf-spectacular` | DRF `>=3.15`, `drf-spectacular >=0.28` |
| Driver kết nối SQL Server | `mssql-django`, `pyodbc`, Microsoft ODBC Driver 18 | `mssql-django >=1.6`, `pyodbc >=5.1`, `msodbcsql18` |
| Hệ quản trị CSDL | Microsoft SQL Server 2022 (được GVHD chấp thuận) | `mcr.microsoft.com/mssql/server:2022-latest` |
| Bảo mật mật khẩu | `argon2-cffi`, `bcrypt` | Argon2 / Bcrypt |
| Reverse Proxy / Frontend | Nginx + Django Templates + Tailwind CSS CDN | `nginx:1.27-alpine` |
| Hạ tầng Container | Docker Engine & Docker Compose | Compose v2+ |
| Kiểm thử | `pytest`, `pytest-django`, Python đa luồng (`threading.Barrier`) | `pytest >=8.3` |

---

## 3. Cấu trúc thư mục dự án

```text
dt4hocphan/
├── sql/
│   ├── migrations/          # Script khởi tạo DB (000) và lược đồ vật lý 15 bảng 3NF (001)
│   ├── seed/                # Dữ liệu mẫu tiếng Việt idempotent (12.000 ĐK & 105.000 audit log)
│   ├── programmability/     # 4 View, 3 Function (Recursive CTE), 5 Stored Procedure, 3 Trigger
│   ├── security/            # 3 Role (role_sinh_vien, role_bo_phan_dao_tao, role_quan_tri_vien) & dt4_app_user
│   ├── performance/         # 6 Chỉ mục tối ưu & báo cáo STATISTICS IO/TIME trước/sau
│   ├── backup/              # Script BACKUP / RESTORE (file .bak không commit lên Git)
│   ├── queries/             # 5 file truy vấn tách theo mảng nghiệp vụ (4 câu/file)
│   └── queries.sql          # Tổng hợp đủ 20 truy vấn nghiệp vụ T-SQL
├── backend/                 # Django 5.2 + ORM + Repository + DRF API + Swagger
├── frontend/                # Nginx + Templates + JS cho 4 vai trò & màn hình CTE đệ quy
├── docs/                    # Đặc tả M1, ERD (.mmd, .drawio), 3NF, Từ điển dữ liệu, tài liệu kỹ thuật
├── tests/                   # 18 ca pytest trên CSDL thật, test đồng thời 50 SV, demo bảo vệ DT04
├── docker-compose.yml       # Dựng đồng bộ sqlserver + khoi_tao_csdl + backend + frontend
├── .env.example             # Mẫu biến môi trường (không chứa mật khẩu thật)
├── CONTRIBUTING.md          # Phân công chi tiết 5 thành viên & quy chuẩn Git/Code
└── README.md
```

---

## 4. Hướng dẫn chạy toàn bộ hệ thống trên Docker (≤ 5 lệnh)

Từ máy sạch đã cài đặt **Docker** và **Docker Compose**, chạy lần lượt tại thư mục gốc dự án:

1. **Tạo file cấu hình `.env` từ mẫu** *(cập nhật mật khẩu mạnh SQL Server trong `.env`, tránh ký tự `$`)*:
   ```bash
   cp .env.example .env
   ```
   *(PowerShell: `Copy-Item .env.example .env`)*

2. **Khởi dựng toàn bộ container (`sqlserver`, `khoi_tao_csdl`, `backend`, `frontend`):**
   ```bash
   docker compose up -d --build
   ```

3. **Áp dụng lược đồ, lập trình CSDL, phân quyền và Django Migrations:**
   ```bash
   docker compose exec backend python manage.py migrate
   ```

4. **Nạp dữ liệu mẫu (12.000+ lượt đăng ký & 105.000+ nhật ký kiểm toán):**
   ```bash
   docker compose exec backend python manage.py nap_du_lieu_mau
   ```

5. **Chạy 18 ca kiểm thử tự động & kịch bản bảo vệ DT04 (50 SV / 1 chỗ + CTE đệ quy):**
   ```bash
   docker compose exec backend pytest /tests -v -o cache_dir=/tmp/pytest_cache
   ```

### Lệnh chạy nhanh 2 kịch bản trình diễn bảo vệ DT04
```bash
docker compose exec backend python /tests/demo_bao_ve_dt04.py
```

### Địa chỉ truy cập
- **Giao diện Web:** `http://localhost:8080`
- **Màn hình tra cứu CTE đệ quy chuỗi tiên quyết:** `http://localhost:8080/chuoi-tien-quyet/`
- **Backend REST API:** `http://localhost:8000/api/`
- **Swagger UI (OpenAPI):** `http://localhost:8000/api/docs/`
- **SQL Server 2022:** `localhost:1433` (Database: `dt4hocphan`)

---

## 5. Tài khoản demo mẫu (mật khẩu chung: `Dt4@Demo2025!`)
- **Sinh viên:** `sv0002` (môn `IT106` đạt `C+` bị chặn học lại), `sv0420` (có môn `IT210` điểm `C` và `IT106` điểm `D` được phép đăng ký học cải thiện)
- **Giảng viên:** `gv001` (nhập điểm thành phần gửi duyệt)
- **Bộ phận đào tạo:** `daotao01` (quản lý học phần, mở lớp & xếp lịch, duyệt điểm sinh viên)
- **Quản trị viên:** `admin` (quản lý tài khoản, nhật ký kiểm toán, thống kê hệ thống)

---

## 6. Nguồn tham khảo

1. Microsoft Learn – *Configure and customize SQL Server Linux container images*: https://learn.microsoft.com/en-us/sql/linux/sql-server-linux-docker-container-configure
2. Microsoft Learn – *Install the Microsoft ODBC driver for SQL Server (Linux)*: https://learn.microsoft.com/en-us/sql/connect/odbc/linux-mac/installing-the-microsoft-odbc-driver-for-sql-server
3. Microsoft `mssql-django` – *Official SQL Server backend for Django*: https://github.com/microsoft/mssql-django
4. `pyodbc` Documentation – *Python DB API 2.0 Module for ODBC*: https://github.com/mkleehammer/pyodbc/wiki
5. Django Documentation (5.2 LTS) – *Models, Migrations & Transactions*: https://docs.djangoproject.com/en/5.2/
6. Django REST Framework & `drf-spectacular` – *OpenAPI 3 Schema & Swagger UI*: https://drf-spectacular.readthedocs.io/
7. Microsoft Learn – *Transaction Locking and Row Versioning Guide (`UPDLOCK`, `ROWLOCK`, `READ_COMMITTED_SNAPSHOT`)*: https://learn.microsoft.com/en-us/sql/relational-databases/sql-server-transaction-locking-and-row-versioning-guide
8. OWASP Cheat Sheet Series – *SQL Injection Prevention & Password Storage*: https://cheatsheetseries.owasp.org/
9. Quy chế đào tạo đại học hệ chính quy theo hệ thống tín chỉ – Trường Đại học Công nghệ Giao thông vận tải (UTT).
