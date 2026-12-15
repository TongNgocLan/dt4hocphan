USE [dt4hocphan];
GO

-- Cau 09: Nhung sinh vien dang ky tu 6 tin chi tro len trong hoc ky dang mo (GROUP BY + HAVING)
SELECT TOP (20)
    sv.ma_sinh_vien,
    tk.ho_ten,
    COUNT(dk.id) AS so_lop_da_dang_ky,
    SUM(hp.so_tin_chi) AS tong_tin_chi
FROM dbo.sinh_vien sv
INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.sinh_vien_id = sv.id AND dk.trang_thai = N'DA_DANG_KY'
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_ky hk ON hk.id = lhp.hoc_ky_id AND hk.dang_mo_dang_ky = 1
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
GROUP BY sv.ma_sinh_vien, tk.ho_ten
HAVING SUM(hp.so_tin_chi) >= 6
ORDER BY tong_tin_chi DESC, sv.ma_sinh_vien;
GO

-- Cau 10: Cac hoc phan co ty le khong dat mon > 5% tren tong luot da cham diem (GROUP BY + HAVING)
SELECT
    hp.ma_hoc_phan,
    hp.ten_hoc_phan,
    COUNT(kq.id) AS tong_luot_cham_diem,
    SUM(CASE WHEN td.dat_mon = 0 THEN 1 ELSE 0 END) AS so_luot_rot,
    CAST(100.0 * SUM(CASE WHEN td.dat_mon = 0 THEN 1 ELSE 0 END) / COUNT(kq.id) AS DECIMAL(5,2)) AS ty_le_rot_phan_tram
FROM dbo.ket_qua_hoc_tap kq
INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.id = kq.dang_ky_id AND dk.trang_thai = N'DA_DANG_KY'
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.thang_diem td
    ON dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
       BETWEEN td.diem_toi_thieu AND td.diem_toi_da
GROUP BY hp.ma_hoc_phan, hp.ten_hoc_phan
HAVING 100.0 * SUM(CASE WHEN td.dat_mon = 0 THEN 1 ELSE 0 END) / COUNT(kq.id) > 5.0
ORDER BY ty_le_rot_phan_tram DESC;
GO

-- Cau 11: Thong ke cac khoa co tong luot dang ky hop le > 500 va diem tong ket trung binh (GROUP BY + HAVING)
SELECT
    kh.ma_khoa,
    kh.ten_khoa,
    COUNT(dk.id) AS tong_luot_dang_ky,
    CAST(AVG(
        CASE
            WHEN kq.id IS NOT NULL
                THEN dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
        END
    ) AS DECIMAL(4,2)) AS diem_tb_toan_khoa
FROM dbo.khoa kh
INNER JOIN dbo.hoc_phan hp ON hp.khoa_id = kh.id
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.hoc_phan_id = hp.id
INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.lop_hoc_phan_id = lhp.id AND dk.trang_thai = N'DA_DANG_KY'
LEFT JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
GROUP BY kh.ma_khoa, kh.ten_khoa
HAVING COUNT(dk.id) > 500
ORDER BY tong_luot_dang_ky DESC;
GO

-- Cau 12: Sinh vien co diem trung binh tich luy he 10 cao hon muc trung binh cua chinh nganh minh (Correlated Subquery)
SELECT TOP (20)
    sv.ma_sinh_vien,
    tk.ho_ten,
    nh.ten_nganh,
    CAST(AVG(dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)) AS DECIMAL(4,2)) AS diem_tb_sv
FROM dbo.sinh_vien sv
INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
INNER JOIN dbo.nganh_hoc nh ON nh.id = sv.nganh_hoc_id
INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.sinh_vien_id = sv.id AND dk.trang_thai = N'DA_DANG_KY'
INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
INNER JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
GROUP BY sv.id, sv.ma_sinh_vien, tk.ho_ten, sv.nganh_hoc_id, nh.ten_nganh
HAVING AVG(dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)) > (
    SELECT AVG(dbo.fn_tinh_diem_tong_ket(kq2.diem_chuyen_can, kq2.diem_giua_ky, kq2.diem_cuoi_ky))
    FROM dbo.sinh_vien sv2
    INNER JOIN dbo.dang_ky_hoc_phan dk2 ON dk2.sinh_vien_id = sv2.id AND dk2.trang_thai = N'DA_DANG_KY'
    INNER JOIN dbo.lop_hoc_phan lhp2 ON lhp2.id = dk2.lop_hoc_phan_id
    INNER JOIN dbo.hoc_phan hp2 ON hp2.id = lhp2.hoc_phan_id
    INNER JOIN dbo.ket_qua_hoc_tap kq2 ON kq2.dang_ky_id = dk2.id
    WHERE sv2.nganh_hoc_id = sv.nganh_hoc_id
)
ORDER BY diem_tb_sv DESC;
GO
