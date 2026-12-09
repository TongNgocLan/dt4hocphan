USE [dt4hocphan];
GO

SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
GO

-- View phan quyen an thong tin nhay cam (bo mat_khau_bam, che email va so dien thoai)
CREATE OR ALTER VIEW dbo.vw_sinh_vien_cong_khai
AS
SELECT
    sv.id AS sinh_vien_id,
    sv.ma_sinh_vien,
    tk.ho_ten,
    sv.lop_hanh_chinh,
    sv.khoa_nhap_hoc,
    sv.trang_thai_hoc_tap,
    nh.ma_nganh,
    nh.ten_nganh,
    kh.ma_khoa,
    kh.ten_khoa,
    CASE
        WHEN CHARINDEX(N'@', tk.email) > 2
            THEN CONCAT(LEFT(tk.email, 2), N'***', SUBSTRING(tk.email, CHARINDEX(N'@', tk.email), 150))
        ELSE N'***'
    END AS email_che,
    CASE
        WHEN tk.so_dien_thoai IS NULL THEN NULL
        WHEN LEN(tk.so_dien_thoai) >= 7
            THEN CONCAT(LEFT(tk.so_dien_thoai, 3), N'****', RIGHT(tk.so_dien_thoai, 3))
        ELSE N'***'
    END AS so_dien_thoai_che
FROM dbo.sinh_vien sv
INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
INNER JOIN dbo.nganh_hoc nh ON nh.id = sv.nganh_hoc_id
INNER JOIN dbo.khoa kh ON kh.id = nh.khoa_id;
GO

-- View tra cuu lop hoc phan kem so da dang ky, so cho con lai va lich hoc tom tat
CREATE OR ALTER VIEW dbo.vw_lop_hoc_phan_con_cho
AS
SELECT
    lhp.id AS lop_hoc_phan_id,
    lhp.ma_lop_hoc_phan,
    lhp.trang_thai AS trang_thai_lop,
    lhp.si_so_toi_da,
    ISNULL(dk_dem.so_da_dang_ky, 0) AS so_da_dang_ky,
    lhp.si_so_toi_da - ISNULL(dk_dem.so_da_dang_ky, 0) AS so_cho_con_lai,
    hp.id AS hoc_phan_id,
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    hp.so_tin_chi,
    kh.ma_khoa,
    kh.ten_khoa,
    hk.id AS hoc_ky_id,
    hk.ma_hoc_ky,
    hk.ten_hoc_ky,
    hk.dang_mo_dang_ky,
    gv.id AS giang_vien_id,
    gv.ma_giang_vien,
    tk_gv.ho_ten AS ten_giang_vien,
    lh_agg.lich_hoc_tom_tat,
    lh_agg.phong_hoc_tom_tat
FROM dbo.lop_hoc_phan lhp
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.khoa kh ON kh.id = hp.khoa_id
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
INNER JOIN dbo.giang_vien gv ON gv.id = lhp.giang_vien_id
INNER JOIN dbo.tai_khoan tk_gv ON tk_gv.id = gv.tai_khoan_id
OUTER APPLY (
    SELECT COUNT(*) AS so_da_dang_ky
    FROM dbo.dang_ky_hoc_phan dk
    WHERE dk.lop_hoc_phan_id = lhp.id
      AND dk.trang_thai = N'DA_DANG_KY'
) dk_dem
OUTER APPLY (
    SELECT
        STRING_AGG(
            CONCAT(N'Thứ ', lh.thu_trong_tuan, N' (tiết ', lh.tiet_bat_dau, N'-', lh.tiet_ket_thuc, N')'),
            N'; '
        ) WITHIN GROUP (ORDER BY lh.thu_tu_buoi) AS lich_hoc_tom_tat,
        STRING_AGG(
            CONCAT(ph.ma_phong, N' - ', ph.toa_nha),
            N'; '
        ) WITHIN GROUP (ORDER BY lh.thu_tu_buoi) AS phong_hoc_tom_tat
    FROM dbo.lich_hoc lh
    INNER JOIN dbo.phong_hoc ph ON ph.id = lh.phong_hoc_id
    WHERE lh.lop_hoc_phan_id = lhp.id
) lh_agg;
GO

-- View thoi khoa bieu chi tiet theo tung buoi hoc cho cac dang ky dang hieu luc
CREATE OR ALTER VIEW dbo.vw_thoi_khoa_bieu_sinh_vien
AS
SELECT
    dk.id AS dang_ky_id,
    sv.id AS sinh_vien_id,
    sv.ma_sinh_vien,
    tk_sv.ho_ten AS ten_sinh_vien,
    hk.id AS hoc_ky_id,
    hk.ma_hoc_ky,
    lhp.id AS lop_hoc_phan_id,
    lhp.ma_lop_hoc_phan,
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    hp.so_tin_chi,
    lh.thu_tu_buoi,
    lh.thu_trong_tuan,
    lh.tiet_bat_dau,
    lh.tiet_ket_thuc,
    lh.tuan_bat_dau,
    lh.tuan_ket_thuc,
    ph.ma_phong,
    ph.toa_nha,
    tk_gv.ho_ten AS ten_giang_vien
FROM dbo.dang_ky_hoc_phan dk
INNER JOIN dbo.sinh_vien sv ON sv.id = dk.sinh_vien_id
INNER JOIN dbo.tai_khoan tk_sv ON tk_sv.id = sv.tai_khoan_id
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
INNER JOIN dbo.giang_vien gv ON gv.id = lhp.giang_vien_id
INNER JOIN dbo.tai_khoan tk_gv ON tk_gv.id = gv.tai_khoan_id
INNER JOIN dbo.lich_hoc lh ON lh.lop_hoc_phan_id = lhp.id
INNER JOIN dbo.phong_hoc ph ON ph.id = lh.phong_hoc_id
WHERE dk.trang_thai = N'DA_DANG_KY'
  AND lhp.trang_thai <> N'DA_HUY';
GO

-- View bang diem chi tiet tinh dong diem tong ket (0.2*CC + 0.3*GK + 0.5*CK) va quy doi thang diem UTT
CREATE OR ALTER VIEW dbo.vw_bang_diem_chi_tiet
AS
SELECT
    kq.id AS ket_qua_id,
    dk.id AS dang_ky_id,
    sv.id AS sinh_vien_id,
    sv.ma_sinh_vien,
    tk_sv.ho_ten AS ten_sinh_vien,
    hk.id AS hoc_ky_id,
    hk.ma_hoc_ky,
    hk.nam_hoc_bat_dau,
    hk.thu_tu_hoc_ky,
    hp.id AS hoc_phan_id,
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    hp.so_tin_chi,
    kq.diem_chuyen_can,
    kq.diem_giua_ky,
    kq.diem_cuoi_ky,
    d.diem_tong_ket,
    td.diem_chu,
    td.diem_he_4,
    td.dat_mon,
    kq.ngay_cap_nhat
FROM dbo.ket_qua_hoc_tap kq
INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.id = kq.dang_ky_id
INNER JOIN dbo.sinh_vien sv ON sv.id = dk.sinh_vien_id
INNER JOIN dbo.tai_khoan tk_sv ON tk_sv.id = sv.tai_khoan_id
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
CROSS APPLY (
    SELECT CAST(
        ROUND(
            kq.diem_chuyen_can * 0.20
            + kq.diem_giua_ky * 0.30
            + kq.diem_cuoi_ky * 0.50,
            2
        ) AS DECIMAL(4,2)
    ) AS diem_tong_ket
) d
INNER JOIN dbo.thang_diem td
    ON d.diem_tong_ket BETWEEN td.diem_toi_thieu AND td.diem_toi_da
WHERE dk.trang_thai = N'DA_DANG_KY'
  AND kq.trang_thai_duyet = N'DA_DUYET';
GO
