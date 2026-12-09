USE [dt4hocphan];
GO

-- Cau 01: Danh sach sinh vien kem thong tin tai khoan, nganh hoc va khoa quan ly (JOIN 4 bang)
SELECT TOP (20)
    sv.ma_sinh_vien,
    tk.ho_ten,
    sv.lop_hanh_chinh,
    sv.khoa_nhap_hoc,
    nh.ma_nganh,
    nh.ten_nganh,
    kh.ten_khoa
FROM dbo.sinh_vien sv
INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
INNER JOIN dbo.nganh_hoc nh ON nh.id = sv.nganh_hoc_id
INNER JOIN dbo.khoa kh ON kh.id = nh.khoa_id
ORDER BY sv.ma_sinh_vien;
GO

-- Cau 02: Thoi khoa bieu hoc ky dang mo dang ky cua sinh vien SV0002 (JOIN 6 bang)
SELECT
    sv.ma_sinh_vien,
    hk.ma_hoc_ky,
    lhp.ma_lop_hoc_phan,
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    hp.so_tin_chi,
    lh.thu_trong_tuan,
    lh.tiet_bat_dau,
    lh.tiet_ket_thuc,
    ph.ma_phong,
    tk_gv.ho_ten AS giang_vien
FROM dbo.dang_ky_hoc_phan dk
INNER JOIN dbo.sinh_vien sv ON sv.id = dk.sinh_vien_id
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.lich_hoc lh ON lh.lop_hoc_phan_id = lhp.id
INNER JOIN dbo.phong_hoc ph ON ph.id = lh.phong_hoc_id
INNER JOIN dbo.giang_vien gv ON gv.id = lhp.giang_vien_id
INNER JOIN dbo.tai_khoan tk_gv ON tk_gv.id = gv.tai_khoan_id
WHERE sv.ma_sinh_vien = N'SV0002'
  AND hk.dang_mo_dang_ky = 1
  AND dk.trang_thai = N'DA_DANG_KY'
ORDER BY lh.thu_trong_tuan, lh.tiet_bat_dau;
GO

-- Cau 03: Bang diem chi tiet va quy doi diem chu cho cac luot da co diem cua sinh vien SV0002 (JOIN 6 bang)
SELECT
    hk.ma_hoc_ky,
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    hp.so_tin_chi,
    kq.diem_chuyen_can,
    kq.diem_giua_ky,
    kq.diem_cuoi_ky,
    dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky) AS diem_tong_ket,
    td.diem_chu,
    td.diem_he_4,
    td.dat_mon
FROM dbo.ket_qua_hoc_tap kq
INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.id = kq.dang_ky_id
INNER JOIN dbo.sinh_vien sv ON sv.id = dk.sinh_vien_id
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
INNER JOIN dbo.thang_diem td
    ON dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
       BETWEEN td.diem_toi_thieu AND td.diem_toi_da
WHERE sv.ma_sinh_vien = N'SV0002'
  AND dk.trang_thai = N'DA_DANG_KY'
ORDER BY hk.nam_hoc_bat_dau, hk.thu_tu_hoc_ky, hp.ma_hoc_phan;
GO

-- Cau 04: Danh sach lop hoc phan dang mo dang ky kem giang vien, phong hoc va si so hien tai (JOIN 5 bang)
SELECT
    lhp.ma_lop_hoc_phan,
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    hp.so_tin_chi,
    tk_gv.ho_ten AS giang_vien,
    ph.ma_phong,
    lh.thu_trong_tuan,
    lh.tiet_bat_dau,
    lh.tiet_ket_thuc,
    lhp.si_so_toi_da
FROM dbo.lop_hoc_phan lhp
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.giang_vien gv ON gv.id = lhp.giang_vien_id
INNER JOIN dbo.tai_khoan tk_gv ON tk_gv.id = gv.tai_khoan_id
INNER JOIN dbo.lich_hoc lh ON lh.lop_hoc_phan_id = lhp.id
INNER JOIN dbo.phong_hoc ph ON ph.id = lh.phong_hoc_id
WHERE hk.dang_mo_dang_ky = 1
  AND lhp.trang_thai = N'MO_DANG_KY'
ORDER BY hp.ma_hoc_phan;
GO
