-- Tao tai khoan dang nhap SQL Server rieng cho ung dung Django (khong dung sa)
IF SUSER_ID(N'$(DB_USER)') IS NULL
BEGIN
    CREATE LOGIN [$(DB_USER)]
        WITH PASSWORD = N'$(DB_PASSWORD)',
             DEFAULT_DATABASE = [dt4hocphan],
             CHECK_EXPIRATION = OFF,
             CHECK_POLICY = ON;
END
ELSE
BEGIN
    ALTER LOGIN [$(DB_USER)]
        WITH PASSWORD = N'$(DB_PASSWORD)';
END
GO

USE [dt4hocphan];
GO

-- Tao 3 database role phan quyen theo nguyen tac toi thieu
IF DATABASE_PRINCIPAL_ID(N'role_sinh_vien') IS NULL
    CREATE ROLE [role_sinh_vien];
IF DATABASE_PRINCIPAL_ID(N'role_bo_phan_dao_tao') IS NULL
    CREATE ROLE [role_bo_phan_dao_tao];
IF DATABASE_PRINCIPAL_ID(N'role_quan_tri_vien') IS NULL
    CREATE ROLE [role_quan_tri_vien];
GO

-- Cap quyen cho role_sinh_vien: chi doc danh muc, View an thong tin nhay cam va goi SP dang ky/huy
GRANT SELECT ON dbo.khoa TO [role_sinh_vien];
GRANT SELECT ON dbo.nganh_hoc TO [role_sinh_vien];
GRANT SELECT ON dbo.hoc_phan TO [role_sinh_vien];
GRANT SELECT ON dbo.tien_quyet TO [role_sinh_vien];
GRANT SELECT ON dbo.hoc_ky TO [role_sinh_vien];
GRANT SELECT ON dbo.phong_hoc TO [role_sinh_vien];
GRANT SELECT ON dbo.lop_hoc_phan TO [role_sinh_vien];
GRANT SELECT ON dbo.lich_hoc TO [role_sinh_vien];
GRANT SELECT ON dbo.thang_diem TO [role_sinh_vien];
GRANT SELECT ON dbo.vw_sinh_vien_cong_khai TO [role_sinh_vien];
GRANT SELECT ON dbo.vw_lop_hoc_phan_con_cho TO [role_sinh_vien];
GRANT SELECT ON dbo.vw_thoi_khoa_bieu_sinh_vien TO [role_sinh_vien];
GRANT SELECT ON dbo.vw_bang_diem_chi_tiet TO [role_sinh_vien];
GRANT SELECT ON dbo.fn_lay_chuoi_tien_quyet TO [role_sinh_vien];

GRANT EXECUTE ON dbo.sp_dang_ky_hoc_phan TO [role_sinh_vien];
GRANT EXECUTE ON dbo.sp_huy_dang_ky_hoc_phan TO [role_sinh_vien];
GRANT EXECUTE ON dbo.fn_tinh_diem_tong_ket TO [role_sinh_vien];
GRANT EXECUTE ON dbo.fn_tinh_gpa_tich_luy TO [role_sinh_vien];

DENY SELECT, INSERT, UPDATE, DELETE ON dbo.tai_khoan TO [role_sinh_vien];
DENY SELECT, INSERT, UPDATE, DELETE ON dbo.nhat_ky_kiem_toan TO [role_sinh_vien];
DENY INSERT, UPDATE, DELETE ON dbo.ket_qua_hoc_tap TO [role_sinh_vien];
DENY INSERT, UPDATE, DELETE ON dbo.hoc_phan TO [role_sinh_vien];
DENY INSERT, UPDATE, DELETE ON dbo.lop_hoc_phan TO [role_sinh_vien];
DENY INSERT, UPDATE, DELETE ON dbo.hoc_ky TO [role_sinh_vien];
DENY INSERT, UPDATE, DELETE ON dbo.phong_hoc TO [role_sinh_vien];
GO

-- Cap quyen cho role_bo_phan_dao_tao: quan ly hoc phan, lop, lich, nhap diem; chan doc mat_khau_bam va chan xoa log
GRANT SELECT ON dbo.khoa TO [role_bo_phan_dao_tao];
GRANT SELECT ON dbo.nganh_hoc TO [role_bo_phan_dao_tao];
GRANT SELECT ON dbo.sinh_vien TO [role_bo_phan_dao_tao];
GRANT SELECT ON dbo.giang_vien TO [role_bo_phan_dao_tao];
GRANT SELECT ON dbo.dang_ky_hoc_phan TO [role_bo_phan_dao_tao];
GRANT SELECT (id, ten_dang_nhap, email, ho_ten, so_dien_thoai, vai_tro, dang_hoat_dong) ON dbo.tai_khoan TO [role_bo_phan_dao_tao];

GRANT SELECT, INSERT, UPDATE ON dbo.hoc_phan TO [role_bo_phan_dao_tao];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.tien_quyet TO [role_bo_phan_dao_tao];
GRANT SELECT, INSERT, UPDATE ON dbo.hoc_ky TO [role_bo_phan_dao_tao];
GRANT SELECT, INSERT, UPDATE ON dbo.phong_hoc TO [role_bo_phan_dao_tao];
GRANT SELECT, INSERT, UPDATE ON dbo.lop_hoc_phan TO [role_bo_phan_dao_tao];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.lich_hoc TO [role_bo_phan_dao_tao];
GRANT SELECT, INSERT, UPDATE ON dbo.ket_qua_hoc_tap TO [role_bo_phan_dao_tao];
GRANT SELECT, INSERT, UPDATE ON dbo.thang_diem TO [role_bo_phan_dao_tao];

GRANT SELECT ON dbo.vw_sinh_vien_cong_khai TO [role_bo_phan_dao_tao];
GRANT SELECT ON dbo.vw_lop_hoc_phan_con_cho TO [role_bo_phan_dao_tao];
GRANT SELECT ON dbo.vw_thoi_khoa_bieu_sinh_vien TO [role_bo_phan_dao_tao];
GRANT SELECT ON dbo.vw_bang_diem_chi_tiet TO [role_bo_phan_dao_tao];
GRANT SELECT ON dbo.fn_lay_chuoi_tien_quyet TO [role_bo_phan_dao_tao];

GRANT EXECUTE ON dbo.sp_nhap_diem_hoc_phan TO [role_bo_phan_dao_tao];
GRANT EXECUTE ON dbo.sp_duyet_diem_hoc_phan TO [role_bo_phan_dao_tao];
GRANT EXECUTE ON dbo.sp_thong_ke_ket_qua_hoc_ky TO [role_bo_phan_dao_tao];
GRANT EXECUTE ON dbo.fn_tinh_diem_tong_ket TO [role_bo_phan_dao_tao];
GRANT EXECUTE ON dbo.fn_tinh_gpa_tich_luy TO [role_bo_phan_dao_tao];

DENY SELECT ON dbo.tai_khoan (mat_khau_bam) TO [role_bo_phan_dao_tao];
DENY UPDATE, DELETE ON dbo.nhat_ky_kiem_toan TO [role_bo_phan_dao_tao];
GO

-- Cap quyen cho role_quan_tri_vien: toan quyen tren 14 bang nghiep vu, chi SELECT/INSERT tren nhat_ky_kiem_toan (bat bien log)
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.khoa TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.nganh_hoc TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.tai_khoan TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.sinh_vien TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.giang_vien TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.hoc_phan TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.tien_quyet TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.hoc_ky TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.phong_hoc TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.lop_hoc_phan TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.lich_hoc TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.dang_ky_hoc_phan TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.ket_qua_hoc_tap TO [role_quan_tri_vien];
GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.thang_diem TO [role_quan_tri_vien];
GRANT SELECT, INSERT ON dbo.nhat_ky_kiem_toan TO [role_quan_tri_vien];
DENY UPDATE, DELETE ON dbo.nhat_ky_kiem_toan TO [role_quan_tri_vien];

GRANT SELECT ON dbo.vw_sinh_vien_cong_khai TO [role_quan_tri_vien];
GRANT SELECT ON dbo.vw_lop_hoc_phan_con_cho TO [role_quan_tri_vien];
GRANT SELECT ON dbo.vw_thoi_khoa_bieu_sinh_vien TO [role_quan_tri_vien];
GRANT SELECT ON dbo.vw_bang_diem_chi_tiet TO [role_quan_tri_vien];
GRANT SELECT ON dbo.fn_lay_chuoi_tien_quyet TO [role_quan_tri_vien];

GRANT EXECUTE ON dbo.sp_dang_ky_hoc_phan TO [role_quan_tri_vien];
GRANT EXECUTE ON dbo.sp_huy_dang_ky_hoc_phan TO [role_quan_tri_vien];
GRANT EXECUTE ON dbo.sp_nhap_diem_hoc_phan TO [role_quan_tri_vien];
GRANT EXECUTE ON dbo.sp_duyet_diem_hoc_phan TO [role_quan_tri_vien];
GRANT EXECUTE ON dbo.sp_thong_ke_ket_qua_hoc_ky TO [role_quan_tri_vien];
GRANT EXECUTE ON dbo.fn_tinh_diem_tong_ket TO [role_quan_tri_vien];
GRANT EXECUTE ON dbo.fn_tinh_gpa_tich_luy TO [role_quan_tri_vien];
GO

-- Tao 3 database user khong can login de kiem thu phan quyen EXECUTE AS USER
IF DATABASE_PRINCIPAL_ID(N'user_test_sinh_vien') IS NULL
    CREATE USER [user_test_sinh_vien] WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'user_test_dao_tao') IS NULL
    CREATE USER [user_test_dao_tao] WITHOUT LOGIN;
IF DATABASE_PRINCIPAL_ID(N'user_test_quan_tri') IS NULL
    CREATE USER [user_test_quan_tri] WITHOUT LOGIN;

ALTER ROLE [role_sinh_vien] ADD MEMBER [user_test_sinh_vien];
ALTER ROLE [role_bo_phan_dao_tao] ADD MEMBER [user_test_dao_tao];
ALTER ROLE [role_quan_tri_vien] ADD MEMBER [user_test_quan_tri];
GO

-- Gan user ung dung Django vao role_quan_tri_vien (khong cap sysadmin hay db_owner)
IF DATABASE_PRINCIPAL_ID(N'$(DB_USER)') IS NULL
    CREATE USER [$(DB_USER)] FOR LOGIN [$(DB_USER)];

ALTER ROLE [role_quan_tri_vien] ADD MEMBER [$(DB_USER)];

-- Cap quyen thao tac cac bang he thong noi bo cua Django neu da duoc khoi tao
DECLARE @ds_bang_django TABLE (ten_bang SYSNAME);
INSERT INTO @ds_bang_django (ten_bang)
VALUES
    (N'django_migrations'),
    (N'django_content_type'),
    (N'django_session'),
    (N'django_admin_log'),
    (N'auth_permission'),
    (N'auth_group'),
    (N'auth_group_permissions'),
    (N'auth_user'),
    (N'auth_user_groups'),
    (N'auth_user_user_permissions');

DECLARE @sql_cap_quyen NVARCHAR(MAX) = N'';
SELECT @sql_cap_quyen = @sql_cap_quyen
    + N'GRANT SELECT, INSERT, UPDATE, DELETE ON dbo.' + QUOTENAME(t.ten_bang)
    + N' TO ' + QUOTENAME(N'$(DB_USER)') + N';' + CHAR(10)
FROM @ds_bang_django t
WHERE OBJECT_ID(N'dbo.' + t.ten_bang, N'U') IS NOT NULL;

IF LEN(@sql_cap_quyen) > 0
    EXEC(@sql_cap_quyen);
GO
