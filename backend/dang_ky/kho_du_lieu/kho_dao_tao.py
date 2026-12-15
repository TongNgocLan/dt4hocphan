from decimal import Decimal
from django.db import connection
from dang_ky.models import DangKyHocPhan, LopHocPhan


class KhoDaoTao:
    @staticmethod
    def kiem_tra_lop_cua_giang_vien(lop_hoc_phan_id: int, giang_vien_id: int) -> bool:
        return LopHocPhan.objects.filter(id=lop_hoc_phan_id, giang_vien_id=giang_vien_id).exists()

    @staticmethod
    def kiem_tra_dang_ky_thuoc_giang_vien(dang_ky_id: int, giang_vien_id: int) -> bool:
        return DangKyHocPhan.objects.filter(id=dang_ky_id, lop_hoc_phan__giang_vien_id=giang_vien_id).exists()

    @staticmethod
    def lay_lop_giang_day(giang_vien_id: int, hoc_ky_id: int | None = None) -> list[dict]:
        dieu_kien = ["v.giang_vien_id = %s"]
        tham_so: list = [giang_vien_id]
        if hoc_ky_id:
            dieu_kien.append("v.hoc_ky_id = %s")
            tham_so.append(hoc_ky_id)

        sql = f"""
            SELECT
                v.lop_hoc_phan_id,
                v.ma_lop_hoc_phan,
                v.trang_thai_lop,
                v.si_so_toi_da,
                v.so_da_dang_ky,
                v.hoc_phan_id,
                v.ma_hoc_phan,
                v.ten_hoc_phan,
                v.so_tin_chi,
                v.hoc_ky_id,
                v.ma_hoc_ky,
                v.ten_hoc_ky,
                v.lich_hoc_tom_tat,
                v.phong_hoc_tom_tat,
                (
                    SELECT COUNT(*)
                    FROM dbo.dang_ky_hoc_phan dk
                    INNER JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
                    WHERE dk.lop_hoc_phan_id = v.lop_hoc_phan_id
                      AND dk.trang_thai = N'DA_DANG_KY'
                ) AS so_da_cham_diem,
                (
                    SELECT COUNT(*)
                    FROM dbo.dang_ky_hoc_phan dk
                    INNER JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
                    WHERE dk.lop_hoc_phan_id = v.lop_hoc_phan_id
                      AND dk.trang_thai = N'DA_DANG_KY'
                      AND kq.trang_thai_duyet = N'CHO_DUYET'
                ) AS so_cho_duyet,
                (
                    SELECT COUNT(*)
                    FROM dbo.dang_ky_hoc_phan dk
                    INNER JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
                    WHERE dk.lop_hoc_phan_id = v.lop_hoc_phan_id
                      AND dk.trang_thai = N'DA_DANG_KY'
                      AND kq.trang_thai_duyet = N'DA_DUYET'
                ) AS so_da_duyet
            FROM dbo.vw_lop_hoc_phan_con_cho v
            WHERE {' AND '.join(dieu_kien)}
            ORDER BY v.ma_hoc_phan, v.ma_lop_hoc_phan
        """
        with connection.cursor() as cursor:
            cursor.execute(sql, tham_so)
            cot = [c[0] for c in cursor.description]
            return [dict(zip(cot, row)) for row in cursor.fetchall()]

    @staticmethod
    def lay_lich_giang_day(giang_vien_id: int, hoc_ky_id: int | None = None) -> list[dict]:
        dieu_kien = ["lhp.giang_vien_id = %s", "lhp.trang_thai <> N'DA_HUY'"]
        tham_so: list = [giang_vien_id]
        if hoc_ky_id:
            dieu_kien.append("lhp.hoc_ky_id = %s")
            tham_so.append(hoc_ky_id)

        sql = f"""
            SELECT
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
                ph.toa_nha
            FROM dbo.lop_hoc_phan lhp
            INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
            INNER JOIN dbo.lich_hoc lh ON lh.lop_hoc_phan_id = lhp.id
            INNER JOIN dbo.phong_hoc ph ON ph.id = lh.phong_hoc_id
            WHERE {' AND '.join(dieu_kien)}
            ORDER BY lh.thu_trong_tuan, lh.tiet_bat_dau, lhp.ma_lop_hoc_phan
        """
        with connection.cursor() as cursor:
            cursor.execute(sql, tham_so)
            cot = [c[0] for c in cursor.description]
            return [dict(zip(cot, row)) for row in cursor.fetchall()]

    @staticmethod
    def lay_sinh_vien_trong_lop(lop_hoc_phan_id: int) -> list[dict]:
        with connection.cursor() as cursor:
            cursor.execute(
                """
                SELECT
                    dk.id AS dang_ky_id,
                    kq.id AS ket_qua_id,
                    sv.id AS sinh_vien_id,
                    sv.ma_sinh_vien,
                    tk.ho_ten,
                    sv.lop_hanh_chinh,
                    dk.trang_thai,
                    kq.diem_chuyen_can,
                    kq.diem_giua_ky,
                    kq.diem_cuoi_ky,
                    CASE
                        WHEN kq.id IS NOT NULL
                            THEN dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
                        ELSE NULL
                    END AS diem_tong_ket,
                    td.diem_chu,
                    td.diem_he_4,
                    td.dat_mon,
                    kq.trang_thai_duyet,
                    tk_duyet.ho_ten AS ten_nguoi_duyet,
                    kq.ngay_duyet,
                    kq.ghi_chu
                FROM dbo.dang_ky_hoc_phan dk
                INNER JOIN dbo.sinh_vien sv ON sv.id = dk.sinh_vien_id
                INNER JOIN dbo.tai_khoan tk ON tk.id = sv.tai_khoan_id
                LEFT JOIN dbo.ket_qua_hoc_tap kq ON kq.dang_ky_id = dk.id
                LEFT JOIN dbo.tai_khoan tk_duyet ON tk_duyet.id = kq.nguoi_duyet_id
                LEFT JOIN dbo.thang_diem td
                    ON kq.id IS NOT NULL
                   AND dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
                       BETWEEN td.diem_toi_thieu AND td.diem_toi_da
                WHERE dk.lop_hoc_phan_id = %s
                  AND dk.trang_thai = N'DA_DANG_KY'
                ORDER BY sv.ma_sinh_vien
                """,
                [lop_hoc_phan_id],
            )
            cot = [c[0] for c in cursor.description]
            ket_qua = [dict(zip(cot, row)) for row in cursor.fetchall()]

        for dong in ket_qua:
            for truong in ("diem_chuyen_can", "diem_giua_ky", "diem_cuoi_ky", "diem_tong_ket", "diem_he_4"):
                if dong[truong] is not None:
                    dong[truong] = float(dong[truong])
            if dong["dat_mon"] is not None:
                dong["dat_mon"] = bool(dong["dat_mon"])
        return ket_qua

    @staticmethod
    def nhap_diem_hoc_phan(
        dang_ky_id: int,
        diem_chuyen_can: Decimal,
        diem_giua_ky: Decimal,
        diem_cuoi_ky: Decimal,
        nguoi_nhap_id: int,
        ghi_chu: str | None = None,
        trang_thai_duyet: str = "CHO_DUYET",
    ) -> dict:
        with connection.cursor() as cursor:
            cursor.execute(
                """
                EXEC dbo.sp_nhap_diem_hoc_phan
                    @dang_ky_id = %s,
                    @diem_chuyen_can = %s,
                    @diem_giua_ky = %s,
                    @diem_cuoi_ky = %s,
                    @nguoi_nhap_id = %s,
                    @ghi_chu = %s,
                    @trang_thai_duyet = %s
                """,
                [
                    dang_ky_id,
                    diem_chuyen_can,
                    diem_giua_ky,
                    diem_cuoi_ky,
                    nguoi_nhap_id,
                    ghi_chu,
                    trang_thai_duyet,
                ],
            )
            row = cursor.fetchone()
        return {
            "ket_qua_id": row[0],
            "dang_ky_id": row[1],
            "diem_tong_ket": float(row[2]),
            "diem_chu": row[3],
            "diem_he_4": float(row[4]),
            "dat_mon": bool(row[5]),
            "trang_thai_duyet": row[6],
        }

    @staticmethod
    def lay_danh_sach_duyet_diem(
        hoc_ky_id: int | None = None,
        lop_hoc_phan_id: int | None = None,
        trang_thai_duyet: str = "CHO_DUYET",
    ) -> list[dict]:
        dieu_kien = ["dk.trang_thai = N'DA_DANG_KY'"]
        tham_so: list = []
        if hoc_ky_id:
            dieu_kien.append("lhp.hoc_ky_id = %s")
            tham_so.append(hoc_ky_id)
        if lop_hoc_phan_id:
            dieu_kien.append("lhp.id = %s")
            tham_so.append(lop_hoc_phan_id)
        if trang_thai_duyet:
            dieu_kien.append("kq.trang_thai_duyet = %s")
            tham_so.append(trang_thai_duyet)

        sql = f"""
            SELECT TOP (200)
                kq.id AS ket_qua_id,
                dk.id AS dang_ky_id,
                lhp.id AS lop_hoc_phan_id,
                lhp.ma_lop_hoc_phan,
                hp.ma_hoc_phan,
                hp.ten_hoc_phan,
                tk_gv.ho_ten AS ten_giang_vien,
                tk_nhap.ho_ten AS ten_nguoi_nhap,
                sv.ma_sinh_vien,
                tk_sv.ho_ten,
                sv.lop_hanh_chinh,
                kq.diem_chuyen_can,
                kq.diem_giua_ky,
                kq.diem_cuoi_ky,
                dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky) AS diem_tong_ket,
                td.diem_chu,
                td.diem_he_4,
                td.dat_mon,
                kq.trang_thai_duyet,
                kq.ngay_cap_nhat,
                tk_duyet.ho_ten AS ten_nguoi_duyet,
                kq.ngay_duyet,
                kq.ghi_chu
            FROM dbo.ket_qua_hoc_tap kq
            INNER JOIN dbo.dang_ky_hoc_phan dk ON dk.id = kq.dang_ky_id
            INNER JOIN dbo.sinh_vien sv ON sv.id = dk.sinh_vien_id
            INNER JOIN dbo.tai_khoan tk_sv ON tk_sv.id = sv.tai_khoan_id
            INNER JOIN dbo.lop_hoc_phan lhp ON lhp.id = dk.lop_hoc_phan_id
            INNER JOIN dbo.hoc_phan hp ON hp.id = lhp.hoc_phan_id
            INNER JOIN dbo.giang_vien gv ON gv.id = lhp.giang_vien_id
            INNER JOIN dbo.tai_khoan tk_gv ON tk_gv.id = gv.tai_khoan_id
            LEFT JOIN dbo.tai_khoan tk_nhap ON tk_nhap.id = kq.nguoi_nhap_id
            LEFT JOIN dbo.tai_khoan tk_duyet ON tk_duyet.id = kq.nguoi_duyet_id
            INNER JOIN dbo.thang_diem td
                ON dbo.fn_tinh_diem_tong_ket(kq.diem_chuyen_can, kq.diem_giua_ky, kq.diem_cuoi_ky)
                   BETWEEN td.diem_toi_thieu AND td.diem_toi_da
            WHERE {' AND '.join(dieu_kien)}
            ORDER BY
                CASE kq.trang_thai_duyet WHEN N'CHO_DUYET' THEN 0 WHEN N'TU_CHOI' THEN 1 ELSE 2 END,
                kq.ngay_cap_nhat DESC,
                lhp.ma_lop_hoc_phan,
                sv.ma_sinh_vien
        """
        with connection.cursor() as cursor:
            cursor.execute(sql, tham_so)
            cot = [c[0] for c in cursor.description]
            ket_qua = [dict(zip(cot, row)) for row in cursor.fetchall()]

        for dong in ket_qua:
            for truong in ("diem_chuyen_can", "diem_giua_ky", "diem_cuoi_ky", "diem_tong_ket", "diem_he_4"):
                if dong[truong] is not None:
                    dong[truong] = float(dong[truong])
            dong["dat_mon"] = bool(dong["dat_mon"])
        return ket_qua

    @staticmethod
    def duyet_diem_hoc_phan(
        ket_qua_id: int,
        trang_thai_duyet: str,
        nguoi_duyet_id: int,
        ghi_chu: str | None = None,
    ) -> dict:
        with connection.cursor() as cursor:
            cursor.execute(
                """
                EXEC dbo.sp_duyet_diem_hoc_phan
                    @ket_qua_id = %s,
                    @trang_thai_duyet = %s,
                    @nguoi_duyet_id = %s,
                    @ghi_chu = %s
                """,
                [ket_qua_id, trang_thai_duyet, nguoi_duyet_id, ghi_chu],
            )
            row = cursor.fetchone()
        return {
            "ket_qua_id": row[0],
            "dang_ky_id": row[1],
            "diem_tong_ket": float(row[2]),
            "diem_chu": row[3],
            "diem_he_4": float(row[4]),
            "dat_mon": bool(row[5]),
            "trang_thai_duyet": row[6],
        }
