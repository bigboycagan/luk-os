# Runs in the installed system of the installation test, after guest_report.sh.
echo "efi-mount $(findmnt -n -o PARTLABEL /boot/efi)"
echo "windows-mounted $(findmnt --noheadings --output SOURCE | grep -cE '^/dev/vda[1-5]$')"
echo "encrypted $(lsblk --noheadings --raw --output TYPE,MOUNTPOINTS | grep -c '^crypt .*/sysroot')"

hash="$(getent shadow cagan | cut -d: -f2)"
if [[ "$(openssl passwd -6 -salt "$(cut -d'$' -f3 <<<"${hash}")" "parola 123")" == "${hash}" ]]; then
    echo "password works"
fi
echo "person $(getent passwd cagan | cut -d: -f1,5,6)"
echo "administrator $(id --name --groups cagan | grep -cw wheel)"
echo "computer $(hostname)"
echo "language $(. /etc/locale.conf && echo "${LANG}")"
echo "time-zone $(timedatectl show --property Timezone --value)"
echo "keyboard $("${as_user[@]}" "DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus" \
    gdbus call --session --dest org.kde.keyboard --object-path /Layouts \
    --method org.kde.KeyboardLayouts.getLayoutsList)"

names="$(for number in $(efibootmgr | sed -n 's/^BootOrder: //p' | tr , ' '); do
    efibootmgr | sed -nE "s/^Boot${number}\*? ([^\t]*).*/\1/p"
done)"
echo "first-boot $(head -1 <<<"${names}")"
echo "second-boot $(sed -n 2p <<<"${names}")"
echo "luk-entries $(grep -cx 'LUK OS' <<<"${names}")"
