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
    desktop=missing
    for _ in {1..60}; do
        pgrep -u test -x plasmashell >/dev/null && desktop=active && break
        sleep 2
    done
    echo "desktop ${desktop}"
    sleep 20
    # Stays on the screen for the picture that boot.py takes.
    as_test=(runuser -u test -- env "XDG_RUNTIME_DIR=/run/user/$(id -u test)")
    "${as_test[@]}" systemd-run --user --quiet lukos-control-center updates
    "${as_test[@]}" systemd-run --user --quiet lukos-store
    "${as_test[@]}" "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$(id -u test)/bus" \
        notify-send --expire-time=0 --app-name="LUK OS" "Notification" "This is how one looks."
    sleep 10
    errors=$(journalctl -b -o cat --no-pager _COMM=plasmashell + _COMM=lukos-control-c + _COMM=lukos-store | grep -E "org[./]lukos" | sort -u)
    echo "widget-errors $(grep -c . <<<"${errors}")"
    sed '/^$/d; s/^/log /' <<<"${errors}"
fi
echo "firewall $(firewall-cmd --get-default-zone)"
echo "listening $(ss -Hltun | awk '{print $1 "/" $5}' | sort -u | paste -sd ' ')"
echo "os $(. /etc/os-release && echo "${PRETTY_NAME}")"
echo "kernel $(uname -r)"
echo "boot $(systemd-analyze time | head -1)"
