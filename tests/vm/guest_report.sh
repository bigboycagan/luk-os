# Runs inside the booted virtual machine and prints one "key value" per line.
# boot.py passes it in at start, so the image itself is not changed.
echo "state $(timeout 240 systemctl is-system-running --wait)"
systemctl --failed --plain --no-legend | while read -r unit _; do
    echo "failed ${unit}"
    journalctl -b -u "${unit}" -o cat -n 15 --no-pager | sed 's/^/log /'
done
echo "selinux $(getenforce)"
echo "login $(systemctl is-active display-manager.service)"
if id test >/dev/null 2>&1; then
    for _ in {1..60}; do
        desktop="$(systemctl --user --machine=test@ is-active plasma-plasmashell.service)"
        [[ "${desktop}" == active ]] && break
        sleep 2
    done
    echo "desktop ${desktop}"
fi
echo "firewall $(firewall-cmd --get-default-zone)"
echo "listening $(ss -Hltun | awk '{print $1 "/" $5}' | sort -u | paste -sd ' ')"
echo "os $(. /etc/os-release && echo "${PRETTY_NAME}")"
echo "kernel $(uname -r)"
echo "boot $(systemd-analyze time | head -1)"
