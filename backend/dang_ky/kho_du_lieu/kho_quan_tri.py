from django.db import connection
from django.db.models import Q
from dang_ky.models import NhatKyKiemToan


class KhoQuanTri:
    @staticmethod
    def lay_nhat_ky_kiem_toan(
        trang: int = 1,
        kich_thuoc: int = 20,
        bang_tac_dong: str = "",
        loai_hanh_dong: str = "",
        trang_thai: str = "",
        tu_khoa: str = "",
    ) -> dict:
        queryset = NhatKyKiemToan.objects.select_related("tai_khoan").order_by("-id")
        if bang_tac_dong:
            queryset = queryset.filter(bang_tac_dong=bang_tac_dong)
        if loai_hanh_dong:
            queryset = queryset.filter(loai_hanh_dong=loai_hanh_dong)
        if trang_thai:
            queryset = queryset.filter(trang_thai=trang_thai)
        if tu_khoa:
            queryset = queryset.filter(
                Q(tai_khoan__ten_dang_nhap__icontains=tu_khoa)
                | Q(dia_chi_ip__icontains=tu_khoa)
                | Q(du_lieu_moi__icontains=tu_khoa)
            )

        tong = queryset.count()
        bat_dau = (trang - 1) * kich_thuoc
        du_lieu = list(
            queryset[bat_dau : bat_dau + kich_thuoc].values(
                "id",
                "tai_khoan_id",
                "tai_khoan__ten_dang_nhap",
                "tai_khoan__ho_ten",
                "bang_tac_dong",
                "ban_ghi_id",
                "loai_hanh_dong",
                "trang_thai",
                "du_lieu_cu",
                "du_lieu_moi",
                "dia_chi_ip",
                "thoi_gian_thuc_hien",
            )
        )
        return {"tong": tong, "trang": trang, "kich_thuoc": kich_thuoc, "ket_qua": du_lieu}

    @staticmethod
    def lay_thong_ke_he_thong(hoc_ky_id: int | None = None) -> dict:
        with connection.cursor() as cursor:
            cursor.execute(
                """
                SELECT
                    (SELECT COUNT(*) FROM dbo.tai_khoan WHERE dang_hoat_dong = 1) AS tong_tai_khoan,
                    (SELECT COUNT(*) FROM dbo.sinh_vien) AS tong_sinh_vien,
                    (SELECT COUNT(*) FROM dbo.giang_vien) AS tong_giang_vien,
                    (SELECT COUNT(*) FROM dbo.hoc_phan WHERE dang_ap_dung = 1) AS tong_hoc_phan,
                    (SELECT COUNT(*) FROM dbo.lop_hoc_phan) AS tong_lop_hoc_phan,
                    (SELECT COUNT(*) FROM dbo.dang_ky_hoc_phan WHERE trang_thai = N'DA_DANG_KY') AS tong_dang_ky_hieu_luc,
                    (SELECT COUNT(*) FROM dbo.nhat_ky_kiem_toan) AS tong_nhat_ky,
                    (SELECT COUNT(*) FROM dbo.nhat_ky_kiem_toan WHERE trang_thai = N'THAT_BAI') AS tong_su_co_that_bai
                """
            )
            cot_tong = [c[0] for c in cursor.description]
            tong_quan = dict(zip(cot_tong, cursor.fetchone()))

            if not hoc_ky_id:
                cursor.execute(
                    "SELECT TOP 1 id FROM dbo.hoc_ky ORDER BY dang_mo_dang_ky DESC, nam_hoc_bat_dau DESC, thu_tu_hoc_ky DESC"
                )
                row_hk = cursor.fetchone()
                hoc_ky_id = row_hk[0] if row_hk else None

            thong_ke_lop = []
            if hoc_ky_id:
                cursor.execute("EXEC dbo.sp_thong_ke_ket_qua_hoc_ky @hoc_ky_id = %s", [hoc_ky_id])
                cot_lop = [c[0] for c in cursor.description]
                for row in cursor.fetchall():
                    item = dict(zip(cot_lop, row))
                    if item["diem_trung_binh"] is not None:
                        item["diem_trung_binh"] = float(item["diem_trung_binh"])
                    item["ty_le_dat_phan_tram"] = float(item["ty_le_dat_phan_tram"])
                    thong_ke_lop.append(item)

            cursor.execute(
                """
                SELECT vai_tro, COUNT(*) AS so_luong
                FROM dbo.tai_khoan
                GROUP BY vai_tro
                ORDER BY so_luong DESC
                """
            )
            phan_bo_vai_tro = [{"vai_tro": r[0], "so_luong": r[1]} for r in cursor.fetchall()]

        return {
            "hoc_ky_id": hoc_ky_id,
            "tong_quan": tong_quan,
            "phan_bo_vai_tro": phan_bo_vai_tro,
            "thong_ke_lop": thong_ke_lop,
        }
