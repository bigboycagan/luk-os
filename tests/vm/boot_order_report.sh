# Runs in the dual-boot test machine, after guest_report.sh. LUKOS_BOOT_ENTRY
# holds installer/boot-entry.sh.
disk="/dev/$(lsblk --noheadings --raw --output PKNAME,PARTLABEL | awk '$2 == "LUKOS-EFI" { print $1 }')"
echo "efi-mount $(findmnt -n -o PARTLABEL /boot/efi)"
echo "mounted $(lsblk --noheadings --raw --output PARTN,MOUNTPOINTS "${disk}" | awk 'NF > 1 { print $1 }' | paste -sd ' ')"

# The firmware of a new virtual machine does not know about Windows.
efibootmgr --quiet --create --disk "${disk}" --part 1 \
    --label "Windows Boot Manager" --loader '\EFI\Microsoft\Boot\bootmgfw.efi'
bash -c "${LUKOS_BOOT_ENTRY}" boot-entry "${disk}" 2>&1 | sed 's/^/log /'
bash -c "${LUKOS_BOOT_ENTRY}" boot-entry "${disk}" 2>&1 | sed 's/^/log /'
names="$(for number in $(efibootmgr | sed -n 's/^BootOrder: //p' | tr , ' '); do
    efibootmgr | sed -nE "s/^Boot${number}\*? ([^\t]*).*/\1/p"
done)"
echo "first-boot $(head -1 <<<"${names}")"
echo "last-boot $(tail -1 <<<"${names}")"
echo "luk-entries $(grep -cx 'LUK OS' <<<"${names}")"
