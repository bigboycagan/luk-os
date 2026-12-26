# Runs inside the booted virtual machine and prints one "key value" per line.
# boot.py passes it in at start, so the image itself is not changed.
echo "state $(timeout 240 systemctl is-system-running --wait)"
systemctl --failed --plain --no-legend | while read -r unit _; do
    echo "failed ${unit}"
    journalctl -b -u "${unit}" -o cat -n 15 --no-pager | sed 's/^/log /'
done
echo "selinux $(getenforce)"
echo "login $(systemctl is-active display-manager.service)"
user="$(id --user --name 1000 2>/dev/null)"
if [[ -n "${user}" ]]; then
    desktop=missing
    for _ in {1..60}; do
        pgrep -u "${user}" -x plasmashell >/dev/null && desktop=active && break
        sleep 2
    done
    echo "desktop ${desktop}"
    sleep 20
    # Plasma gives the keys to neither when two shortcuts want them.
    echo "meta-a-owners $(grep -cE '=(.*\\t)?Meta\+A(,|\\t)' "$(getent passwd 1000 | cut -d: -f6)/.config/kglobalshortcutsrc")"
    # Stays on the screen for the picture that boot.py takes.
    as_user=(runuser -u "${user}" -- env "XDG_RUNTIME_DIR=/run/user/1000")
    "${as_user[@]}" systemd-run --user --quiet lukos-control-center updates
    "${as_user[@]}" systemd-run --user --quiet lukos-store
    "${as_user[@]}" "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus" \
        notify-send --expire-time=0 --app-name="LUK OS" "Notification" "This is how one looks."
    # The Control Center offers this for games in Steam.
    "${as_user[@]}" "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus" gamemoderun sleep 12 &
    sleep 8
    echo "game-mode $("${as_user[@]}" "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus" gamemoded --status)"
    echo "game-profile $(tuned-adm active | sed 's/.*: //')"
    wait
    sleep 8
    echo "profile-afterwards $(tuned-adm active | sed 's/.*: //')"
    errors=$(journalctl -b -o cat --no-pager _COMM=plasmashell + _COMM=lukos-control-c + _COMM=lukos-store | grep -E "org[./]lukos" | sort -u)
    echo "widget-errors $(grep -c . <<<"${errors}")"
    sed '/^$/d; s/^/log /' <<<"${errors}"
fi
echo "firewall $(firewall-cmd --get-default-zone)"
echo "listening $(ss -Hltun | awk '{print $1 "/" $5}' | sort -u | paste -sd ' ')"
echo "os $(. /etc/os-release && echo "${PRETTY_NAME}")"
echo "kernel $(uname -r)"
echo "updates-from $(bootc status --json 2>/dev/null | jq -r '.spec.image | "\(.image) \(.signature)"')"
echo "boot $(systemd-analyze time | head -1)"
