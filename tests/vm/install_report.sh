# Runs in the live system of the installation test, after guest_report.sh. vda
# is the computer's disk. LUKOS_TEST_KEY holds the key of the test registry.
installer=/usr/lib/lukos-installer/install.py
as_person() { "${as_user[@]}" systemd-run --user --quiet --wait --pipe pkexec "${installer}" "$@"; }
last() { jq -rs "last | $1 // \"none\"" "$2"; }

printf '[[registry]]\nprefix="ghcr.io/bigboycagan"\nlocation="10.0.2.2:5000/bigboycagan"\ninsecure=true\n' \
    >/etc/containers/registries.conf.d/99-lukos-test.conf
sed 's|ghcr.io/|10.0.2.2:5000/|' /etc/containers/registries.d/luk-os.yaml \
    >/etc/containers/registries.d/lukos-test.yaml

# The firmware of a new virtual machine does not know about Windows.
efibootmgr --quiet --create --disk /dev/vda --part 1 \
    --label "Windows Boot Manager" --loader '\EFI\Microsoft\Boot\bootmgfw.efi'

nm-online --quiet --timeout=60
as_person --list >/run/disks
echo "disk-offered $(last '.disks | map(select(.usable) | .path) | join(" ")' /run/disks)"

choices='{"disk": "/dev/vda", "user": "cagan", "name": "Çağan", "password": "parola 123",
    "hostname": "deneme", "language": "tr_TR.UTF-8", "keyboard": "tr",
    "timezone": "Europe/Istanbul", "passphrase": "gizli disk"}'

# Signed with this test's key, which the image does not know yet.
as_person <<<"${choices}" >/run/refused
echo "refused $(last .error /run/refused)"
echo "partitions-after-refusal $(sfdisk --dump /dev/vda | grep -c start=)"

printf '%s\n' "${LUKOS_TEST_KEY}" >/etc/pki/containers/luk-os.pub
start=${SECONDS}
as_person <<<"${choices}" >/run/installed
echo "installed $(last .step /run/installed)"
echo "installation-seconds $((SECONDS - start))"
grep -hv '"download"' /run/refused /run/installed | sed 's/^/log /'
echo "left-mounted $(findmnt --noheadings --output SOURCE | grep -cE '^/dev/(vda|mapper)')"

# Stands in for choosing LUK OS in the firmware's boot menu.
efibootmgr --quiet --bootnext "$(efibootmgr | sed -nE 's/^Boot([0-9A-F]{4})\*? LUK OS.*/\1/p')"
efibootmgr | sed 's/^/log /'
