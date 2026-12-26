# Dual boot with Windows

Windows stays installed, stays the default, and its boot files are not changed.
This page is the specification for the installer in `installer/`. **It is under
development.** Do not install LUK OS on a computer with Windows until every test
below passes.

## The problem

A normal Fedora installation reuses the Windows EFI partition. It adds its own
folder there and also overwrites the shared fallback loader,
`EFI\Boot\bootx64.efi`. It then puts itself first in the boot order. Both break
the rules of this project.

The tool that installs the bootloader, bootupd, is a second hazard. In a test on
25 December 2026 with version 0.3.2, it wrote to the mounted LUK OS EFI partition
when there was one. With none mounted it silently took the first EFI partition on
the disk, which was the Windows one, and replaced its `EFI\Boot\bootx64.efi`.
Fedora runs this tool automatically at every start.

## Rules

1. LUK OS creates its own EFI partition in free space. It never mounts the
   Windows EFI partition for writing.
2. The installer uses only unallocated space. It does not offer to shrink,
   delete or format an existing partition. The owner makes room beforehand with
   Windows Disk Management.
3. After installation the boot order is written so that Windows Boot Manager is
   first and LUK OS second.
4. Windows is not started through the LUK OS boot menu. Starting it that way
   changes what the TPM measures and can trigger BitLocker recovery.
5. LUK OS is started from the firmware boot menu, or from Windows with
   Settings > System > Recovery > Advanced startup > Use a device.

6. bootupd runs only after checking that the LUK OS EFI partition is mounted.
   Its automatic service is masked in the image. Until LUK OS has its own checked
   update step, the bootloader is not updated.
7. systemd's automatic partition mounting is off, because it would mount the
   first EFI partition. `fstab` names the LUK OS one.

## Required tests, in a virtual machine

The test disk holds an EFI partition with Microsoft's folder layout, an NTFS
partition with known files, and free space.

- Partition table entries of the existing partitions are identical afterwards.
- A checksum of the whole existing EFI partition is identical afterwards.
- A checksum of the NTFS partition is identical afterwards.
- Windows is first in the firmware boot order after installing, after an update
  and after a rollback.
- With no free space, the installer stops without writing anything.

Results so far, repeated by GitHub Actions for every change:

| Test | Result |
| --- | --- |
| Existing partitions and their table entries unchanged by the installer on the USB image | under test |
| The installer undoes its own partitions when the system is not signed with the right key | under test |
| The installed, encrypted system starts from its own boot entry | under test |
| The same after starting and using LUK OS | passed |
| Windows first, LUK OS last in the boot order | passed |
| Full disk, MBR disk and second installation refused | passed on disk files |
| Boot order after an update and after a rollback | not tested |
| A real Windows 11 installation | not tested |

The stand-in for Windows is its partition layout with test files, not Windows
itself.

These are followed by one run with a real Windows 11 installation in a virtual
machine, then a separate physical disk, and only then the laptop.

## Before installing on the laptop

1. Back up personal files to another device.
2. Save the BitLocker recovery key somewhere other than this computer.
3. Turn off Fast Startup in Windows, so that its file system is fully closed.
4. Create a Windows recovery USB stick.
5. Shrink the Windows partition in Disk Management. 200 GB is a sensible size
   for a system with several games; this is an estimate, not a measured minimum.

## Removing LUK OS

Delete only the LUK OS partitions in Disk Management and remove the LUK OS
firmware entry. Windows is unaffected because nothing of it was changed. This
procedure also needs to be tested before release.
