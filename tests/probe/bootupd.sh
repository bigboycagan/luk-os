set -e
cd /work; rm -f d.raw; truncate -s 200G d.raw
printf 'label: gpt\nsize=100M,type=C12A7328-F81F-11D2-BA4B-00A0C93EC93B\nsize=16M,type=E3C9E316-0B5C-4DB8-817D-F92DF00215AE\nsize=60G,type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7\n' | sfdisk -q d.raw
python3 /src/installer/partition.py d.raw --write
L=$(losetup -Pf --show d.raw); trap 'umount -R /run/t 2>/dev/null; losetup -d $L' EXIT; sleep 1
lsblk -o NAME,PARTTYPE $L
mkfs.fat -n WINESP ${L}p1 >/dev/null; mkfs.fat -n LUKESP ${L}p4 >/dev/null; mkfs.ext4 -q ${L}p5; mkfs.btrfs -q -f ${L}p6
mkdir -p /run/udev; (/usr/lib/systemd/systemd-udevd --daemon; udevadm trigger -s block --action=add; udevadm settle -t 10) || true; lsblk -o NAME,PARTTYPE $L; mkdir -p /run/w; mount ${L}p1 /run/w; mkdir -p /run/w/EFI/Microsoft/Boot /run/w/EFI/Boot; echo win > /run/w/EFI/Boot/bootx64.efi; echo mgr > /run/w/EFI/Microsoft/Boot/bootmgfw.efi; umount /run/w; sync
sha256sum ${L}p1
mkdir -p /run/t; mount ${L}p6 /run/t; mkdir /run/t/boot; mount ${L}p5 /run/t/boot; mkdir /run/t/boot/efi; mount ${L}p4 /run/t/boot/efi
bootupctl backend install --help | tail -25
bootupctl backend install --src-root / --write-uuid ${1:+$1} --device $L /run/t || echo "INSTALL FAILED"
echo "== adopt/update path"; cat /usr/lib/systemd/system/bootloader-update.service; cat /run/t/boot/bootupd-state.json 2>/dev/null | head -c 600; echo; find /run/t/boot -maxdepth 3 | head -30
sync; umount /run/t/boot/efi || true; blockdev --flushbufs ${L}p1
echo "== after"; sha256sum ${L}p1
mount ${L}p1 /run/w; echo "-- windows esp"; find /run/w -type f; umount /run/w; mount ${L}p4 /run/w; echo "-- luk esp"; find /run/w -type f; umount /run/w
