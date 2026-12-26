# Runs at every start of the update test machine, after guest_report.sh. Each
# start does one step: update, return to the previous version, final check.
state=/var/lib/lukos-update-test
marker=/usr/share/lukos-update-test
mkdir -p "${state}"

version() { if [[ -e "${marker}" ]]; then echo second; else echo first; fi; }
kept() { if [[ -e /etc/lukos-update-test && -e "${state}/file" ]]; then echo yes; else echo no; fi; }

if [[ ! -e "${state}/updated" ]]; then
    echo "before-update $(version)"
    touch /etc/lukos-update-test "${state}/file" "${state}/updated"
    mkdir -p /run/update
    mount -o ro /dev/disk/by-label/lukos-update /run/update
    if bootc switch --quiet --transport oci /run/update:update 2>&1 | sed 's/^/log /'; then
        systemctl reboot
        exit
    fi
elif [[ ! -e "${state}/returned" ]]; then
    echo "after-update $(version)"
    echo "kept-by-update $(kept)"
    touch "${state}/returned"
    bootc rollback 2>&1 | sed 's/^/log /'
    systemctl reboot
    exit
else
    echo "after-rollback $(version)"
    echo "kept-by-rollback $(kept)"
fi
