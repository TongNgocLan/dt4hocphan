import pytest
import pyodbc

from kiem_thu_dong_thoi_50_sv import chay_kiem_thu_dong_thoi_50_sv, tao_chuoi_ket_noi_pyodbc


@pytest.fixture(scope="module")
def db_conn():
    conn = pyodbc.connect(tao_chuoi_ket_noi_pyodbc(), autocommit=True, timeout=30)
    yield conn
    conn.close()


def _tao_lop_tam(cur, ma_lop: str, ma_hp: str = "IT101", ma_gv: str = "GV030", si_so: int = 10) -> int:
    cur.execute(
        """
        DELETE dk FROM dbo.dang_ky_hoc_phan dk
        INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
        WHERE lhp.ma_lop_hoc_phan = ?
        """,
        [ma_lop],
    )
    cur.execute("DELETE FROM dbo.lop_hoc_phan WHERE ma_lop_hoc_phan = ?", [ma_lop])
    cur.execute(
        """
        INSERT INTO dbo.lop_hoc_phan (ma_lop_hoc_phan, hoc_phan_id, hoc_ky_id, giang_vien_id, si_so_toi_da, trang_thai)
        SELECT
            ?,
            (SELECT id FROM dbo.hoc_phan WHERE ma_hoc_phan = ?),
            (SELECT id FROM dbo.hoc_ky WHERE ma_hoc_ky = N'2025_2026_HK2'),
            (SELECT id FROM dbo.giang_vien WHERE ma_giang_vien = ?),
            ?,
            N'MO_DANG_KY'
        """,
        [ma_lop, ma_hp, ma_gv, si_so],
    )
    cur.execute("SELECT id FROM dbo.lop_hoc_phan WHERE ma_lop_hoc_phan = ?", [ma_lop])
    return cur.fetchone()[0]


def test_01_du_15_bang_vat_ly_3nf(db_conn):
    cur = db_conn.cursor()
    ds_bang = {
        "khoa", "nganh_hoc", "tai_khoan", "sinh_vien", "giang_vien",
        "hoc_phan", "tien_quyet", "hoc_ky", "phong_hoc", "lop_hoc_phan",
        "lich_hoc", "dang_ky_hoc_phan", "ket_qua_hoc_tap", "thang_diem", "nhat_ky_kiem_toan",
    }
    cur.execute("SELECT name FROM sys.tables WHERE is_ms_shipped = 0")
    hien_co = {r[0] for r in cur.fetchall()}
    assert ds_bang.issubset(hien_co)


def test_02_quy_mo_du_lieu_mau_10k_va_100k(db_conn):
    cur = db_conn.cursor()
    cur.execute("SELECT COUNT(*) FROM dbo.dang_ky_hoc_phan")
    so_dk = cur.fetchone()[0]
    cur.execute("SELECT COUNT(*) FROM dbo.nhat_ky_kiem_toan")
    so_log = cur.fetchone()[0]
    assert so_dk >= 10000
    assert so_log >= 100000


def test_03_vi_pham_check_so_tin_chi_hoc_phan(db_conn):
    cur = db_conn.cursor()
    with pytest.raises(pyodbc.Error) as exc_info:
        cur.execute(
            """
            INSERT INTO dbo.hoc_phan (ma_hoc_phan, ten_hoc_phan, khoa_id, so_tin_chi)
            SELECT N'TEST_CK01', N'Môn test lỗi', (SELECT TOP 1 id FROM dbo.khoa), 0
            """
        )
    assert "ck_hoc_phan_tin_chi" in str(exc_info.value) or "CHECK constraint" in str(exc_info.value)


def test_04_vi_pham_check_tu_tien_quyet_chinh_minh(db_conn):
    cur = db_conn.cursor()
    with pytest.raises(pyodbc.Error) as exc_info:
        cur.execute(
            """
            INSERT INTO dbo.tien_quyet (hoc_phan_id, hoc_phan_tien_quyet_id, loai_rang_buoc, diem_toi_thieu_dat)
            SELECT id, id, N'TIEN_QUYET', 4.00 FROM dbo.hoc_phan WHERE ma_hoc_phan = N'IT101'
            """
        )
    assert "ck_tien_quyet_khac_nhau" in str(exc_info.value) or "CHECK constraint" in str(exc_info.value)


def test_05_vi_pham_check_diem_vuot_nguong_10(db_conn):
    cur = db_conn.cursor()
    cur.execute("SELECT TOP 1 id FROM dbo.dang_ky_hoc_phan dk WHERE NOT EXISTS (SELECT 1 FROM dbo.ket_qua_hoc_tap kq WHERE kq.dang_ky_id = dk.id)")
    dk_id = cur.fetchone()[0]
    with pytest.raises(pyodbc.Error) as exc_info:
        cur.execute(
            "INSERT INTO dbo.ket_qua_hoc_tap (dang_ky_id, diem_chuyen_can, diem_giua_ky, diem_cuoi_ky) VALUES (?, 9.00, 8.00, 11.50)",
            [dk_id],
        )
    assert "ck_ket_qua_diem_ck" in str(exc_info.value) or "CHECK constraint" in str(exc_info.value)


def test_06_vi_pham_check_trang_thai_huy_thieu_thoi_gian(db_conn):
    cur = db_conn.cursor()
    lop_id = _tao_lop_tam(cur, "LHP_TEST_CK06")
    try:
        cur.execute("SELECT id FROM dbo.sinh_vien WHERE ma_sinh_vien = N'SV0001'")
        sv_id = cur.fetchone()[0]
        with pytest.raises(pyodbc.Error) as exc_info:
            cur.execute(
                "INSERT INTO dbo.dang_ky_hoc_phan (sinh_vien_id, lop_hoc_phan_id, trang_thai, thoi_gian_huy) VALUES (?, ?, N'DA_HUY', NULL)",
                [sv_id, lop_id],
            )
        assert "ck_dang_ky_thoi_gian_huy" in str(exc_info.value) or "CHECK constraint" in str(exc_info.value)
    finally:
        cur.execute("DELETE FROM dbo.lop_hoc_phan WHERE id = ?", [lop_id])


def test_07_vi_pham_unique_ma_hoc_phan(db_conn):
    cur = db_conn.cursor()
    with pytest.raises(pyodbc.Error) as exc_info:
        cur.execute(
            """
            INSERT INTO dbo.hoc_phan (ma_hoc_phan, ten_hoc_phan, khoa_id, so_tin_chi)
            SELECT N'IT101', N'Trùng mã học phần', (SELECT TOP 1 id FROM dbo.khoa), 3
            """
        )
    assert "UNIQUE KEY" in str(exc_info.value) or "duplicate key" in str(exc_info.value).lower()


def test_08_vi_pham_unique_sinh_vien_lop_hoc_phan(db_conn):
    cur = db_conn.cursor()
    cur.execute("SELECT TOP 1 sinh_vien_id, lop_hoc_phan_id FROM dbo.dang_ky_hoc_phan")
    sv_id, lop_id = cur.fetchone()
    with pytest.raises(pyodbc.Error) as exc_info:
        cur.execute(
            "INSERT INTO dbo.dang_ky_hoc_phan (sinh_vien_id, lop_hoc_phan_id) VALUES (?, ?)",
            [sv_id, lop_id],
        )
    assert "uq_dang_ky_sv_lop" in str(exc_info.value) or "UNIQUE" in str(exc_info.value)


def test_09_vi_pham_khoa_ngoai_khong_ton_tai(db_conn):
    cur = db_conn.cursor()
    with pytest.raises(pyodbc.Error) as exc_info:
        cur.execute(
            """
            INSERT INTO dbo.lop_hoc_phan (ma_lop_hoc_phan, hoc_phan_id, hoc_ky_id, giang_vien_id, si_so_toi_da)
            SELECT N'LHP_FK_ERR', 9999999, (SELECT TOP 1 id FROM dbo.hoc_ky), (SELECT TOP 1 id FROM dbo.giang_vien), 30
            """
        )
    assert "FOREIGN KEY" in str(exc_info.value)


def test_10_fk_cascade_xoa_lop_tu_xoa_lich_hoc(db_conn):
    cur = db_conn.cursor()
    lop_id = _tao_lop_tam(cur, "LHP_TEST_CASCADE")
    cur.execute(
        """
        INSERT INTO dbo.lich_hoc (lop_hoc_phan_id, thu_tu_buoi, phong_hoc_id, thu_trong_tuan, tiet_bat_dau, tiet_ket_thuc, tuan_bat_dau, tuan_ket_thuc)
        SELECT ?, 1, (SELECT id FROM dbo.phong_hoc WHERE ma_phong = N'C310'), 8, 7, 9, 1, 15
        """,
        [lop_id],
    )
    cur.execute("DELETE FROM dbo.lop_hoc_phan WHERE id = ?", [lop_id])
    cur.execute("SELECT COUNT(*) FROM dbo.lich_hoc WHERE lop_hoc_phan_id = ?", [lop_id])
    assert cur.fetchone()[0] == 0


def test_11_trigger_chan_trung_phong_hoc(db_conn):
    cur = db_conn.cursor()
    lop_id = _tao_lop_tam(cur, "LHP_TEST_TRUNG_PHONG", ma_gv="GV029")
    try:
        cur.execute(
            """
            SELECT lh.phong_hoc_id, lh.thu_trong_tuan, lh.tiet_bat_dau, lh.tiet_ket_thuc
            FROM dbo.lich_hoc lh
            INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = lh.lop_hoc_phan_id
            WHERE lhp.ma_lop_hoc_phan = N'LHP_2025_2026_HK2_IT101'
            """
        )
        phong_id, thu, bd, kt = cur.fetchone()
        with pytest.raises(pyodbc.Error) as exc_info:
            cur.execute(
                "INSERT INTO dbo.lich_hoc (lop_hoc_phan_id, thu_tu_buoi, phong_hoc_id, thu_trong_tuan, tiet_bat_dau, tiet_ket_thuc) VALUES (?, 1, ?, ?, ?, ?)",
                [lop_id, phong_id, thu, bd, kt],
            )
        assert "51001" in str(exc_info.value)
    finally:
        cur.execute("DELETE FROM dbo.lop_hoc_phan WHERE id = ?", [lop_id])


def test_12_trigger_chan_trung_lich_giang_vien(db_conn):
    cur = db_conn.cursor()
    cur.execute(
        """
        SELECT lhp.giang_vien_id, lh.thu_trong_tuan, lh.tiet_bat_dau, lh.tiet_ket_thuc
        FROM dbo.lich_hoc lh
        INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = lh.lop_hoc_phan_id
        WHERE lhp.ma_lop_hoc_phan = N'LHP_2025_2026_HK2_IT101'
        """
    )
    gv_id, thu, bd, kt = cur.fetchone()
    cur.execute("SELECT ma_giang_vien FROM dbo.giang_vien WHERE id = ?", [gv_id])
    ma_gv = cur.fetchone()[0]
    lop_id = _tao_lop_tam(cur, "LHP_TEST_TRUNG_GV", ma_gv=ma_gv)
    try:
        cur.execute("SELECT id FROM dbo.phong_hoc WHERE ma_phong = N'C310'")
        phong_khac_id = cur.fetchone()[0]
        with pytest.raises(pyodbc.Error) as exc_info:
            cur.execute(
                "INSERT INTO dbo.lich_hoc (lop_hoc_phan_id, thu_tu_buoi, phong_hoc_id, thu_trong_tuan, tiet_bat_dau, tiet_ket_thuc) VALUES (?, 1, ?, ?, ?, ?)",
                [lop_id, phong_khac_id, thu, bd, kt],
            )
        assert "51002" in str(exc_info.value)
    finally:
        cur.execute("DELETE FROM dbo.lop_hoc_phan WHERE id = ?", [lop_id])


def test_13_sp_nhap_diem_va_duyet_diem_phong_dao_tao(db_conn):
    cur = db_conn.cursor()
    cur.execute("SELECT diem_chu, CAST(diem_he_4 AS FLOAT) FROM dbo.thang_diem ORDER BY diem_toi_thieu DESC")
    thang = [(r[0], r[1]) for r in cur.fetchall()]
    assert [r[0] for r in thang] == ["A", "B+", "B", "C+", "C", "D+", "D", "F"]
    assert thang[0] == ("A", 4.0)

    lop_id = _tao_lop_tam(cur, "LHP_TEST_DIEM_13", ma_hp="IT104", ma_gv="GV030", si_so=10)
    lop_da_hoc_id = _tao_lop_tam(cur, "LHP_TEST_CHAN_MON_13", ma_hp="IT106", ma_gv="GV029", si_so=10)
    lop_cai_thien_id = _tao_lop_tam(cur, "LHP_TEST_CAI_THIEN_13", ma_hp="IT210", ma_gv="GV028", si_so=10)
    try:
        cur.execute("SELECT id FROM dbo.sinh_vien WHERE ma_sinh_vien = N'SV0001'")
        sv1_id = cur.fetchone()[0]
        cur.execute("SELECT id FROM dbo.sinh_vien WHERE ma_sinh_vien = N'SV0002'")
        sv2_id = cur.fetchone()[0]
        cur.execute("SELECT TOP 1 id FROM dbo.tai_khoan WHERE ten_dang_nhap = N'gv030'")
        gv_tk_id = cur.fetchone()[0]
        cur.execute("SELECT TOP 1 id FROM dbo.tai_khoan WHERE ten_dang_nhap = N'daotao01'")
        dt_tk_id = cur.fetchone()[0]

        cur.execute("EXEC dbo.sp_dang_ky_hoc_phan @sinh_vien_id = ?, @lop_hoc_phan_id = ?", [sv1_id, lop_id])
        dk_id = cur.fetchone()[1]

        # Giang vien gui diem -> luu CHO_DUYET, chua xuat hien o bang diem chinh thuc
        cur.execute(
            "EXEC dbo.sp_nhap_diem_hoc_phan @dang_ky_id = ?, @diem_chuyen_can = 8.00, @diem_giua_ky = 7.50, @diem_cuoi_ky = 9.00, @nguoi_nhap_id = ?, @trang_thai_duyet = N'CHO_DUYET'",
            [dk_id, gv_tk_id],
        )
        kq1 = cur.fetchone()
        ket_qua_id = kq1[0]
        assert float(kq1[2]) == 8.35 and kq1[3] == "B+" and float(kq1[4]) == 3.5 and kq1[6] == "CHO_DUYET"

        cur.execute("SELECT COUNT(*) FROM dbo.vw_bang_diem_chi_tiet WHERE dang_ky_id = ?", [dk_id])
        assert cur.fetchone()[0] == 0

        # Phong Dao tao duyet -> DA_DUYET, xuat hien tren bang diem chinh thuc
        cur.execute(
            "EXEC dbo.sp_duyet_diem_hoc_phan @ket_qua_id = ?, @trang_thai_duyet = N'DA_DUYET', @nguoi_duyet_id = ?",
            [ket_qua_id, dt_tk_id],
        )
        kq2 = cur.fetchone()
        assert kq2[6] == "DA_DUYET"

        cur.execute("SELECT diem_tong_ket, diem_chu FROM dbo.vw_bang_diem_chi_tiet WHERE dang_ky_id = ?", [dk_id])
        row_view = cur.fetchone()
        assert row_view is not None and float(row_view[0]) == 8.35 and row_view[1] == "B+"

        # Mon da dat tu C+ tro len (SV0002 hoc IT106 dat C+) -> chan dang ky lai voi ma loi 50008
        with pytest.raises(pyodbc.Error) as exc_info:
            cur.execute("EXEC dbo.sp_dang_ky_hoc_phan @sinh_vien_id = ?, @lop_hoc_phan_id = ?", [sv2_id, lop_da_hoc_id])
        assert "50008" in str(exc_info.value)

        # Mon dat C tro xuong (SV0420 hoc IT210 dat C hoac thap hon) -> cho phep dang ky hoc cai thien
        cur.execute("SELECT id FROM dbo.sinh_vien WHERE ma_sinh_vien = N'SV0420'")
        sv3_id = cur.fetchone()[0]
        cur.execute(
            "INSERT INTO dbo.lich_hoc (lop_hoc_phan_id, thu_tu_buoi, phong_hoc_id, thu_trong_tuan, tiet_bat_dau, tiet_ket_thuc, tuan_bat_dau, tuan_ket_thuc) SELECT ?, 1, (SELECT id FROM dbo.phong_hoc WHERE ma_phong = N'C310'), 8, 10, 12, 1, 15",
            [lop_cai_thien_id],
        )
        cur.execute("EXEC dbo.sp_dang_ky_hoc_phan @sinh_vien_id = ?, @lop_hoc_phan_id = ?", [sv3_id, lop_cai_thien_id])
        assert cur.fetchone()[0] == 1
    finally:
        ds_lop = [lop_id, lop_da_hoc_id, lop_cai_thien_id]
        cur.execute("DELETE FROM dbo.ket_qua_hoc_tap WHERE dang_ky_id IN (SELECT id FROM dbo.dang_ky_hoc_phan WHERE lop_hoc_phan_id IN (?, ?, ?))", ds_lop)
        cur.execute("DELETE FROM dbo.dang_ky_hoc_phan WHERE lop_hoc_phan_id IN (?, ?, ?)", ds_lop)
        cur.execute("DELETE FROM dbo.lop_hoc_phan WHERE id IN (?, ?, ?)", ds_lop)


def test_14_sp_chan_trung_thoi_khoa_bieu_sinh_vien(db_conn):
    cur = db_conn.cursor()
    lop_a_id = _tao_lop_tam(cur, "LHP_TEST_TRUNG_14A", ma_hp="IT104", ma_gv="GV030", si_so=10)
    lop_b_id = _tao_lop_tam(cur, "LHP_TEST_TRUNG_14B", ma_hp="IT105", ma_gv="GV029", si_so=10)
    try:
        cur.execute(
            "INSERT INTO dbo.lich_hoc (lop_hoc_phan_id, thu_tu_buoi, phong_hoc_id, thu_trong_tuan, tiet_bat_dau, tiet_ket_thuc) SELECT ?, 1, (SELECT id FROM dbo.phong_hoc WHERE ma_phong = N'C310'), 8, 4, 6",
            [lop_a_id],
        )
        cur.execute(
            "INSERT INTO dbo.lich_hoc (lop_hoc_phan_id, thu_tu_buoi, phong_hoc_id, thu_trong_tuan, tiet_bat_dau, tiet_ket_thuc) SELECT ?, 1, (SELECT id FROM dbo.phong_hoc WHERE ma_phong = N'C309'), 8, 5, 7",
            [lop_b_id],
        )
        cur.execute("SELECT id FROM dbo.sinh_vien WHERE ma_sinh_vien = N'SV0001'")
        sv_id = cur.fetchone()[0]
        cur.execute("EXEC dbo.sp_dang_ky_hoc_phan @sinh_vien_id = ?, @lop_hoc_phan_id = ?", [sv_id, lop_a_id])
        assert cur.fetchone()[0] == 1

        with pytest.raises(pyodbc.Error) as exc_info:
            cur.execute("EXEC dbo.sp_dang_ky_hoc_phan @sinh_vien_id = ?, @lop_hoc_phan_id = ?", [sv_id, lop_b_id])
        assert "50006" in str(exc_info.value)
    finally:
        cur.execute("DELETE FROM dbo.dang_ky_hoc_phan WHERE lop_hoc_phan_id IN (?, ?)", [lop_a_id, lop_b_id])
        cur.execute("DELETE FROM dbo.lop_hoc_phan WHERE id IN (?, ?)", [lop_a_id, lop_b_id])


def test_15_sp_dang_ky_huy_va_trigger_ghi_nhat_ky(db_conn):
    cur = db_conn.cursor()
    lop_id = _tao_lop_tam(cur, "LHP_TEST_SP_15", ma_hp="IT104", ma_gv="GV030", si_so=10)
    try:
        cur.execute(
            "INSERT INTO dbo.lich_hoc (lop_hoc_phan_id, thu_tu_buoi, phong_hoc_id, thu_trong_tuan, tiet_bat_dau, tiet_ket_thuc) SELECT ?, 1, (SELECT id FROM dbo.phong_hoc WHERE ma_phong = N'C310'), 8, 1, 3",
            [lop_id],
        )
        cur.execute("SELECT id FROM dbo.sinh_vien WHERE ma_sinh_vien = N'SV0001'")
        sv_id = cur.fetchone()[0]

        cur.execute("EXEC dbo.sp_dang_ky_hoc_phan @sinh_vien_id = ?, @lop_hoc_phan_id = ?, @dia_chi_ip = N'10.88.1.1'", [sv_id, lop_id])
        row_dk = cur.fetchone()
        assert row_dk[0] == 1
        dk_id = row_dk[1]

        cur.execute("EXEC dbo.sp_huy_dang_ky_hoc_phan @sinh_vien_id = ?, @lop_hoc_phan_id = ?, @ly_do_huy = N'Test pytest', @dia_chi_ip = N'10.88.1.1'", [sv_id, lop_id])
        row_huy = cur.fetchone()
        assert row_huy[0] == 1

        cur.execute("SELECT loai_hanh_dong, dia_chi_ip FROM dbo.nhat_ky_kiem_toan WHERE ban_ghi_id = ? ORDER BY id DESC", [dk_id])
        logs = cur.fetchall()
        assert len(logs) >= 2
        assert logs[0][0] == "HUY_DANG_KY" and logs[0][1] == "10.88.1.1"
        assert logs[1][0] == "DANG_KY" and logs[1][1] == "10.88.1.1"
    finally:
        cur.execute("DELETE FROM dbo.dang_ky_hoc_phan WHERE lop_hoc_phan_id = ?", [lop_id])
        cur.execute("DELETE FROM dbo.lop_hoc_phan WHERE id = ?", [lop_id])


def test_16_function_de_quy_tien_quyet_va_tinh_gpa(db_conn):
    cur = db_conn.cursor()
    cur.execute("SELECT MAX(cap_do), COUNT(*) FROM dbo.fn_lay_chuoi_tien_quyet((SELECT id FROM dbo.hoc_phan WHERE ma_hoc_phan = N'IT499'))")
    max_cap, so_dong = cur.fetchone()
    assert max_cap >= 5 and so_dong >= 10

    cur.execute("SELECT dbo.fn_tinh_gpa_tich_luy((SELECT id FROM dbo.sinh_vien WHERE ma_sinh_vien = N'SV0002'))")
    gpa = float(cur.fetchone()[0])
    assert 0.0 < gpa <= 4.0


def test_17_bao_mat_view_va_bat_bien_nhat_ky(db_conn):
    cur = db_conn.cursor()
    cur.execute("SELECT TOP 1 email_che, so_dien_thoai_che FROM dbo.vw_sinh_vien_cong_khai")
    email_che, sdt_che = cur.fetchone()
    assert "***" in email_che and "****" in sdt_che

    cur.execute("SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME = N'vw_sinh_vien_cong_khai'")
    cac_cot = {r[0] for r in cur.fetchall()}
    assert "mat_khau_bam" not in cac_cot

    cur.execute("SELECT SUSER_SNAME(), IS_SRVROLEMEMBER('sysadmin'), IS_ROLEMEMBER('db_owner')")
    login_name, is_sysadmin, is_db_owner = cur.fetchone()
    assert login_name == "dt4_app_user"
    assert is_sysadmin == 0 and is_db_owner == 0

    with pytest.raises(pyodbc.Error) as exc_info:
        cur.execute("DELETE FROM dbo.nhat_ky_kiem_toan WHERE id = -1")
    assert "permission was denied" in str(exc_info.value).lower()


def test_18_chi_muc_va_dong_thoi_50_sinh_vien_1_cho(db_conn):
    cur = db_conn.cursor()
    ds_chi_muc = {
        "ix_nhat_ky_bang_hanh_dong_thoi_gian",
        "ix_nhat_ky_that_bai_filtered",
        "ix_nhat_ky_tai_khoan_thoi_gian",
        "ix_dang_ky_lop_hieu_luc_filtered",
        "ix_dang_ky_sv_trang_thai",
        "ix_lich_hoc_phong_thu_tiet",
    }
    cur.execute("SELECT name FROM sys.indexes WHERE name LIKE N'ix_%'")
    hien_co = {r[0] for r in cur.fetchall()}
    assert ds_chi_muc.issubset(hien_co)

    kq = chay_kiem_thu_dong_thoi_50_sv()
    assert kq["tong_luong"] == 50
    assert kq["so_thanh_cong"] == 1
    assert kq["so_bi_chan_het_cho"] == 49
    assert kq["so_loi_khac"] == 0
    assert kq["so_dong_thuc_te"] == 1
