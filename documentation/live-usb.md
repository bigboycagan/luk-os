# Try LUK OS from a USB stick

The USB image starts LUK OS without installing it. **It is under development and
has only been started in a virtual machine.** There is no installer on it yet.

## What it does to the computer

Nothing is written to the computer's own disks:

- The session's user has no administrator rights and cannot get them, so Windows
  drives cannot be opened or changed from it.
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
3. Choose Try LUK OS.

To go back, shut down, remove the stick and start the computer. Windows is still
the default.
