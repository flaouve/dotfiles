#!/usr/bin/env bash
set -euo pipefail

# RTL8852BE (rtw89) Wi-Fi ping / Bluetooth coexistence duzeltme betigi
# Kullanim:
#   ./fix-wifi-rtw89.sh              # Aktif Wi-Fi baglantisini otomatik bulur
#   ./fix-wifi-rtw89.sh "AgAdi"      # Belirtilen NetworkManager profilini duzenler

run_root() {
    if [[ "${EUID}" -eq 0 ]]; then
        "$@"
    else
        run0 "$@"
    fi
}

CONN_NAME="${1:-}"
if [[ -z "${CONN_NAME}" ]]; then
    CONN_NAME="$(nmcli -t -f NAME,TYPE connection show --active | awk -F: '$2=="802-11-wireless"{print $1; exit}')"
fi

if [[ -n "${CONN_NAME}" ]]; then
    echo "[1/3] '${CONN_NAME}' profili 5 GHz'e sabitleniyor ve guc tasarrufu kapatiliyor..."
    nmcli connection modify "${CONN_NAME}" 802-11-wireless.band a 802-11-wireless.powersave 2
    nmcli connection up "${CONN_NAME}"
else
    echo "[UYARI] Aktif Wi-Fi baglantisi bulunamadi. Profil adini arguman olarak verebilirsiniz:"
    echo "        $0 \"AgAdi\""
    echo "        Global NetworkManager ve rtw89 ayarlari yine de uygulanacak."
fi

echo "[2/3] Global NetworkManager Wi-Fi guc tasarrufu kapatiliyor..."
run_root bash -c 'printf "[connection]\nwifi.powersave = 2\n" > /etc/NetworkManager/conf.d/wifi-powersave-off.conf && nmcli general reload conf'

echo "[3/3] Realtek rtw89 surucu guc/ASPM ayarlari yaziliyor..."
run_root bash -c 'printf "options rtw89_core disable_ps_mode=Y\noptions rtw89_pci disable_aspm_l1=Y disable_aspm_l1ss=Y disable_clkreq=Y\n" > /etc/modprobe.d/rtw89.conf'

echo
echo "Tamamlandi!"
echo "- /etc/NetworkManager/conf.d/wifi-powersave-off.conf"
echo "- /etc/modprobe.d/rtw89.conf"
echo "Not: rtw89.conf ayarlarinin devreye girmesi icin sistemi bir kez yeniden baslatin (reboot)."
