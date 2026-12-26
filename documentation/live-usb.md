# Try or install LUK OS from a USB stick

The USB image starts LUK OS without installing it, and can install it. **It is
under development and has only been used in a virtual machine.** Do not install it
on a computer with Windows before the tests in [dual-boot.md](dual-boot.md) are
complete.

## What it does to the computer

Unless you start the installer, nothing is written to the computer's own disks:

- The session's user has no administrator rights, so Windows drives cannot be
  opened or changed from it. The installer is the one exception, and it can only
  add partitions to free space.
- Encrypted, RAID and LVM disks are not opened, and maintenance of disks is off.
- The loader that would add an entry to the firmware's boot menu is left out.

Everything you do is kept in memory and is gone after a restart. The user is
`luk` with an empty password; press Enter if the screen is locked.

## Limits

- It uses Fedora's kernel, because Secure Boot does not accept Bazzite's before
  its key is added to the computer. That kernel has no NVIDIA driver, so graphics
  are slower than on an installed system. Do not judge games by it.
- The Store shows applications but cannot install them without administrator
  rights.
- It needs a computer with UEFI and 8 GB of memory, and a stick of 8 GB.

## Make the stick

The stick is erased. The computer is not.

1. Open the latest successful run under
   [Actions](https://github.com/bigboycagan/luk-os/actions/workflows/build.yml),
   sign in to GitHub, and download `usb-image` at the bottom of the page. It is
   kept for seven days.
2. Unpack the ZIP file. Compare the checksum in PowerShell with the one in
   `luk-os.iso.sha256`:

   ```
   Get-FileHash luk-os.iso
   ```

3. Write `luk-os.iso` to the stick with
   [Fedora Media Writer](https://fedoraproject.org/workstation/download) or
   Rufus in DD mode. Check twice that the chosen drive is the stick.

## Start it

1. If Windows encrypts its drives with BitLocker, have the recovery key at hand
   first. Changing firmware settings can make Windows ask for it.
2. In Windows choose Settings > System > Recovery > Advanced startup, then Use a
   device, then the stick. Secure Boot stays on.
3. Choose Try or install LUK OS.

## Install it

Install LUK OS is on the desktop and in the launcher. Prepare the computer first,
as described in [dual-boot.md](dual-boot.md).

1. Connect to the internet. The installer downloads the current system, about
   5 GB, and refuses it unless it carries the LUK OS signature.
2. The installer asks for language, keyboard, disk, account and disk encryption.
   It lists only disks with 64 GB of unallocated space in one piece as usable.
3. If Secure Boot is on, it shows a code at the end. The next start shows a blue
   screen once: choose Enroll MOK, Continue, Yes, type the code, and Reboot. This
   makes the firmware accept the kernel, and Secure Boot stays on.
4. Choose LUK OS in the start menu. If you choose nothing, Windows starts after 10
   seconds.

If the installation fails or the download stops, the installer removes the
partitions it had added. After a power cut it cannot; delete the partitions named
LUKOS-EFI, LUKOS-BOOT and LUKOS-ROOT in Windows Disk Management.

## Go back

To go back, shut down, remove the stick and start the computer. Windows is still
the default.
