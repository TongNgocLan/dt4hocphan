import os
import re
from pathlib import Path
from django.contrib.auth.hashers import make_password
from django.core.management.base import BaseCommand
from django.db import connection
from dang_ky.models import TaiKhoan


DANH_SACH_BANG_KIEM_TRA = [
    "khoa",
    "nganh_hoc",
    "tai_khoan",
    "sinh_vien",
    "giang_vien",
    "hoc_phan",
    "tien_quyet",
    "hoc_ky",
    "phong_hoc",
    "lop_hoc_phan",
    "lich_hoc",
    "dang_ky_hoc_phan",
    "ket_qua_hoc_tap",
    "thang_diem",
    "nhat_ky_kiem_toan",
]


def tach_cac_batch_tsql(noi_dung: str) -> list[str]:
    # Tach script T-SQL theo dong GO doc lap va bo qua lenh USE khong can thiet khi da ket noi dung DB
    cac_khoi = re.split(r"^\s*GO\s*$", noi_dung, flags=re.IGNORECASE | re.MULTILINE)
    ket_qua: list[str] = []
    for khoi in cac_khoi:
        sach = khoi.strip()
        if not sach:
            continue
        if re.fullmatch(r"USE\s+\[?dt4hocphan\]?\s*;?", sach, flags=re.IGNORECASE):
            continue
        ket_qua.append(sach)
    return ket_qua


class Command(BaseCommand):
    help = "Nap du lieu mau tieng Viet idempotent vao dt4hocphan va cap nhat mat khau bam Argon2."

    def handle(self, *args, **options):
        thu_muc_seed = Path(os.environ.get("SEED_SQL_DIR", "/sql/seed"))
        if not thu_muc_seed.exists():
            thu_muc_seed = Path(__file__).resolve().parents[4] / "sql" / "seed"

        ds_tap_tin = [
            thu_muc_seed / "001_du_lieu_danh_muc.sql",
            thu_muc_seed / "002_du_lieu_giao_dich_va_hieu_nang.sql",
        ]

        with connection.cursor() as cursor:
            for tap_tin in ds_tap_tin:
                self.stdout.write(f"Dang thuc thi {tap_tin.name}...")
                noi_dung = tap_tin.read_text(encoding="utf-8")
                for batch in tach_cac_batch_tsql(noi_dung):
                    cursor.execute(batch)

        # Bam mat khau Argon2 mot lan duy nhat cho cac tai khoan moi duoc nap tu SQL
        so_cap_nhat = TaiKhoan.objects.filter(mat_khau_bam="SEED_PLACEHOLDER_HASH").count()
        if so_cap_nhat > 0:
            mat_khau_mac_dinh = os.environ.get("SEED_DEMO_PASSWORD", "Dt4@Demo2025!")
            bam_argon2 = make_password(mat_khau_mac_dinh)
            TaiKhoan.objects.filter(mat_khau_bam="SEED_PLACEHOLDER_HASH").update(mat_khau_bam=bam_argon2)
        self.stdout.write(f"So tai khoan duoc bam mat khau Argon2 moi: {so_cap_nhat}")

        self.stdout.write("Thong ke so dong cac bang trong dt4hocphan:")
        with connection.cursor() as cursor:
            for ten_bang in DANH_SACH_BANG_KIEM_TRA:
                cursor.execute(f"SELECT COUNT(*) FROM dbo.{ten_bang}")
                so_dong = cursor.fetchone()[0]
                self.stdout.write(f"  - {ten_bang}: {so_dong}")
