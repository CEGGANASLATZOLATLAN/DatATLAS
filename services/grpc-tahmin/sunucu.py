import os
import sys
from concurrent import futures
from pathlib import Path

import grpc
import joblib
import pandas as pd

BURASI = Path(__file__).resolve().parent
PROTO_KLASOR = BURASI.parents[1] / "proto"
sys.path.append(str(PROTO_KLASOR))

protos, services = grpc.protos_and_services("tahmin.proto")

MODEL_YOLU = Path(os.getenv("MODEL_YOLU", BURASI / "model" / "tahmin_modeli.joblib"))
PORT = int(os.getenv("GRPC_PORT", "50051"))


class TahminServisi(services.TahminServisiServicer):
    def __init__(self, paket):
        self.model = paket["model"]
        self.tablolar = paket["tablolar"]
        self.bilgi = paket["bilgi"]
        self.ozellikler = self.bilgi["ozellikler"]
        self.tipik = self.tablolar["tipik"].set_index(["istasyon_id", "hafta_sonu", "saat"])["tipik_yolcu"]
        self.gunluk = self.tablolar["gunluk"].set_index("istasyon_id")["istasyon_gunluk_ort"]

    def _ozellik_satiri(self, istasyon_id, tarih, saat, sicaklik_c, yagis_mm, ozel_gun):
        sehir_kod = self.tablolar["istasyon_sehir"].get(istasyon_id)
        isodow = tarih.isocalendar()[2]
        hafta_sonu = int(isodow >= 6)
        tipik = float(self.tipik.get((istasyon_id, hafta_sonu, saat), 0.0))
        satir = {
            "sehir_no": self.tablolar["sehir_no"][sehir_kod],
            "saat": saat,
            "isodow": isodow,
            "ay": tarih.month,
            "hafta_sonu": hafta_sonu,
            "ozel_gun": int(ozel_gun),
            "sicaklik_c": sicaklik_c,
            "yagis_mm": yagis_mm,
            "tipik_yolcu": tipik,
            "istasyon_gunluk_ort": float(self.gunluk.get(istasyon_id, 0.0)),
        }
        return sehir_kod, tipik, {k: satir[k] for k in self.ozellikler}

    def _dogrula(self, istek, context, saat_kontrol=True):
        if istek.istasyon_id not in self.tablolar["istasyon_sehir"]:
            context.abort(grpc.StatusCode.NOT_FOUND, f"istasyon bulunamadı: {istek.istasyon_id}")
        try:
            tarih = pd.Timestamp(istek.tarih).date()
        except ValueError:
            context.abort(grpc.StatusCode.INVALID_ARGUMENT, f"tarih YYYY-MM-DD olmalı: {istek.tarih}")
        if saat_kontrol and not 0 <= istek.saat <= 23:
            context.abort(grpc.StatusCode.INVALID_ARGUMENT, f"saat 0-23 arası olmalı: {istek.saat}")
        return tarih

    def _tahmin_et(self, satirlar):
        df = pd.DataFrame(satirlar)[self.ozellikler]
        oranlar = self.model.predict(df)
        return [max(0, int(round(o * t))) for o, t in zip(oranlar, df["tipik_yolcu"])]

    @staticmethod
    def _aciklama(tahmin, tipik):
        if tipik <= 0:
            return "bu saat için geçmiş veri yok"
        fark = 100 * (tahmin - tipik) / tipik
        if abs(fark) < 5:
            return "tipik seviyede"
        return f"tipik seviyenin %{abs(fark):.0f} {'üstünde' if fark > 0 else 'altında'}"

    def YolcuTahmin(self, istek, context):
        tarih = self._dogrula(istek, context)
        sehir_kod, tipik, satir = self._ozellik_satiri(
            istek.istasyon_id, tarih, istek.saat, istek.sicaklik_c, istek.yagis_mm, istek.ozel_gun
        )
        tahmin = self._tahmin_et([satir])[0]
        return protos.TahminYaniti(
            istasyon_id=istek.istasyon_id, sehir_kod=sehir_kod, tarih=str(tarih), saat=istek.saat,
            tahmini_yolcu=tahmin, tipik_yolcu=int(round(tipik)), aciklama=self._aciklama(tahmin, tipik),
        )

    def GunlukProfil(self, istek, context):
        tarih = self._dogrula(istek, context, saat_kontrol=False)
        hava = {h.saat: h for h in istek.hava}
        satirlar, tipikler, sehir_kod = [], [], None
        for saat in range(24):
            h = hava.get(saat)
            sehir_kod, tipik, satir = self._ozellik_satiri(
                istek.istasyon_id, tarih, saat,
                h.sicaklik_c if h else 15.0, h.yagis_mm if h else 0.0, istek.ozel_gun,
            )
            satirlar.append(satir)
            tipikler.append(tipik)
        tahminler = self._tahmin_et(satirlar)
        saatler = [
            protos.TahminYaniti(
                istasyon_id=istek.istasyon_id, sehir_kod=sehir_kod, tarih=str(tarih), saat=s,
                tahmini_yolcu=t, tipik_yolcu=int(round(tp)), aciklama=self._aciklama(t, tp),
            )
            for s, (t, tp) in enumerate(zip(tahminler, tipikler))
        ]
        return protos.ProfilYaniti(
            istasyon_id=istek.istasyon_id, sehir_kod=sehir_kod, tarih=str(tarih),
            saatler=saatler, toplam_tahmin=sum(tahminler),
        )

    def ModelBilgisi(self, istek, context):
        b = self.bilgi
        return protos.ModelBilgi(
            model_turu=b["model_turu"], egitim_donemi=b["egitim_donemi"], test_donemi=b["test_donemi"],
            test_mae=b["test_mae"], test_r2=b["test_r2"], referans_mae=b["referans_mae"],
            ozellikler=b["ozellikler"], egitim_satir=b["egitim_satir"],
        )


def main():
    if not MODEL_YOLU.exists():
        sys.exit(f"model bulunamadı: {MODEL_YOLU}\nönce çalıştır: python3 services/grpc-tahmin/egit.py")
    paket = joblib.load(MODEL_YOLU)
    sunucu = grpc.server(futures.ThreadPoolExecutor(max_workers=4))
    services.add_TahminServisiServicer_to_server(TahminServisi(paket), sunucu)
    sunucu.add_insecure_port(f"[::]:{PORT}")
    sunucu.start()
    print(f"gRPC tahmin servisi :{PORT} portunda çalışıyor (model: {paket['bilgi']['model_turu']})")
    sunucu.wait_for_termination()


if __name__ == "__main__":
    main()
