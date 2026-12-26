# Runs at every start of the installed system in the installation test, after
# guest_report.sh. Each start does one step: update to the published system,
# return to the previous version, final check.
state=/var/lib/lukos-upgrade-test
mkdir -p "${state}"

digest() { bootc status --format json | jq -r ".status.$1.image.imageDigest // empty"; }
names() {
    for number in $(efibootmgr | sed -n 's/^BootOrder: //p' | tr , ' '); do
        efibootmgr | sed -nE "s/^Boot${number}\*? ([^\t]*).*/\1/p"
    done | head -2 | paste -sd,
}

if [[ ! -e "${state}/first" ]]; then
    digest booted >"${state}/first"
    if bootc upgrade --quiet 2>&1 | sed 's/^/log /'; then
        digest staged >"${state}/second"
        echo "published $(cat "${state}/second")"
        systemctl reboot
        exit
    fi
elif [[ ! -e "${state}/returned" ]]; then
    if [[ -s "${state}/second" && "$(digest booted)" == "$(cat "${state}/second")" ]]; then
        echo "upgraded yes"
    fi
    echo "order-after-upgrade $(names)"
    touch "${state}/returned"
    # What the Control Center runs.
    rpm-ostree rollback 2>&1 | sed 's/^/log /'
    systemctl reboot
    exit
else
    if [[ "$(digest booted)" == "$(cat "${state}/first")" ]]; then
        echo "returned yes"
    fi
    echo "order-after-return $(names)"
fi
