# Added to guest_report.sh on the live system, where vda is the computer's disk.
echo "disk-mounts $(findmnt --noheadings --output SOURCE | grep -c '^/dev/vda')"
if "${as_user[@]}" systemd-run --user --quiet --wait udisksctl mount --no-user-interaction --block-device /dev/vda3; then
    echo "user-mounts-disk yes"
else
    echo "user-mounts-disk no"
fi
"${as_user[@]}" sudo --non-interactive true 2>/dev/null && echo "user-is-admin yes" || echo "user-is-admin no"
echo "own-boot-entries $(efibootmgr | grep -ciE "fedora|luk")"
