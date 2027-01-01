# How to try Vanta from Windows 11

This guide is for a normal Windows 11 user. It shows how to:

1. download Vanta from the GitHub release page,
2. check the SHA-256 fingerprint,
3. join the three parts into one ISO file,
4. make a Vanta USB stick with Rufus (optional),
5. start Vanta in VirtualBox.

**Try it in VirtualBox first.** In VirtualBox, Vanta runs in a window and
cannot touch your real files. You can also write the ISO to a USB stick and
install Vanta to a real disk (Step 5). The installer erases the chosen disk,
so back up your files first.

## What you need

- A Windows 11 PC with **8 GB RAM** and **30 GB free disk space**.
- Internet. The download is about **4.5 GB** in three parts.
- About 30 minutes.
- **VirtualBox**, free from `https://www.virtualbox.org/`. Install it with the
  normal installer and the default options.
- **7-Zip**, free from `https://www.7-zip.org/`. Install it with the normal
  installer. 7-Zip is used to check the SHA-256 fingerprint.
- Optional: a **USB stick with 8 GB or more** and **Rufus**, free from
  `https://rufus.ie/`. A USB stick is **not** needed for VirtualBox. You can
  boot VirtualBox from the ISO file directly.

> **Warning:** Rufus erases the whole USB stick. Save your files from the USB
> stick to another place first.

## Step 1: Download Vanta from the release page

1. Open the release page in your browser:
   `https://github.com/ardyntech91/vanta/releases/tag/v1.0`
2. Find the **Assets** section. If the list is closed, click **Assets** to open
   it.
3. Click each of these files to download it:
   - `vanta-iso.part1`
   - `vanta-iso.part2`
   - `vanta-iso.part3`
   - `vanta-iso.parts.sha256`
   - `live-image-amd64.hybrid.iso.sha256`
   - `Join-Vanta-ISO.bat`
4. Make one folder for all six files. For example, open **File Explorer**,
   open **Downloads**, right-click in an empty place, click **New** →
   **Folder**, and name it `Vanta`.
5. Move all six downloaded files into `Downloads\Vanta`.
6. Do not rename the files.

The three part files are about 1.5 GB each. GitHub may show a warning that the
file is large. Click **Download** to continue.

## Step 2: Check the SHA-256 fingerprint

A SHA-256 value is a fingerprint of a file. If one byte of the file changes,
the whole value changes. Your value must match the value in the checksum
file. Letters can be upper or lower case. Spaces do not matter.

### Check the three parts with 7-Zip

1. Open `Downloads\Vanta` in **File Explorer**.
2. Right-click `vanta-iso.part1`.
3. Click **7-Zip** → **CRC SHA** → **SHA-256**.
4. Wait for the window. It shows the SHA-256 value. Keep the window open.
5. Open `vanta-iso.parts.sha256` with Notepad. (Right-click the file →
   **Open with** → **Notepad**.)
6. Find the line for `vanta-iso.part1`. Compare its value with the value in
   the 7-Zip window.
7. Close the 7-Zip window. Repeat steps 2 to 6 for `vanta-iso.part2` and
   `vanta-iso.part3`.

**If a value does not match:** delete that part, download it again, and check
it again. Do not use a part that does not match.

### Or check with Command Prompt

1. Open `Downloads\Vanta` in **File Explorer**.
2. Click in the address bar at the top. Type `cmd` and press Enter.
3. Type this command and press Enter:
   ```bat
   certutil -hashfile vanta-iso.part1 SHA256
   ```
4. Compare the second line of output with the line for `vanta-iso.part1` in
   `vanta-iso.parts.sha256`.
5. Do the same for `vanta-iso.part2` and `vanta-iso.part3`.

## Step 3: Join the three parts into one ISO file

1. Open `Downloads\Vanta`. Check that `Join-Vanta-ISO.bat` and the three
   `vanta-iso.part*` files are in this same folder.
2. Double-click `Join-Vanta-ISO.bat`.
3. If Windows asks for permission, click **Run**. If you see **Open File -
   Security Warning**, click **More info** → **Run anyway**.
4. A black window opens and says `Joining the three parts. This takes a
   minute...`. Wait until it says `Done. The ISO is:
   live-image-amd64.hybrid.iso`. Press any key to close the window.
5. A new file `live-image-amd64.hybrid.iso` appears. It is about 4.5 GB.

If double-clicking the `.bat` file does not work, use this manual method:

1. In `Downloads\Vanta`, click the address bar, type `cmd`, and press Enter.
2. Type this command and press Enter:
   ```bat
   copy /b vanta-iso.part1+vanta-iso.part2+vanta-iso.part3 live-image-amd64.hybrid.iso
   ```
3. Wait for `1 file(s) copied.`.

**Note:** 7-Zip cannot join these `.part1`, `.part2`, `.part3` files. Use
`Join-Vanta-ISO.bat` or the `copy /b` command above. 7-Zip is for the SHA-256
check and can open the finished ISO to look inside it.

### Check the finished ISO

1. Right-click `live-image-amd64.hybrid.iso`.
2. Click **7-Zip** → **CRC SHA** → **SHA-256**.
3. Open `live-image-amd64.hybrid.iso.sha256` with Notepad.
4. The two SHA-256 values must be the same.

Or use this command in Command Prompt:

```bat
certutil -hashfile live-image-amd64.hybrid.iso SHA256
```

If the value does not match, delete the ISO, the three parts, and the `.bat`
file. Download all files again and start from Step 2.

## Step 4: Start Vanta in VirtualBox (recommended)

You do not need a USB stick for this. VirtualBox reads the ISO file directly.

1. Open **VirtualBox**.
2. Click **New**.
3. On the **Name and Operating System** page:
   - **Name:** `Vanta Live`
   - **ISO Image:** click the folder icon (or the drop-down arrow → **Other**)
     and pick `Downloads\Vanta\live-image-amd64.hybrid.iso`.
   - **Type:** `Linux`
   - **Version:** `Debian (64-bit)` (or `Debian 13 (64-bit)` if shown).
   - If you see **Skip Unattended Installation**, tick it. This keeps
     VirtualBox from installing anything by itself.
4. Click **Next**.
5. On the **Hardware** page, set:
   - **Base Memory:** `4096 MB`
   - **Processors:** `2`
6. Click **Next**.
7. On the **Virtual Hard Disk** page, choose **Do Not Add a Virtual Hard Disk**
   if you see it. If you do not see it, choose **Create a Virtual Hard Disk
   Now** and keep the default size. Click **Next**.
8. Click **Finish**.
9. Select the `Vanta Live` VM. Click **Settings**.
10. Click **Display**. Set **Video Memory** to `128 MB`. Leave **Enable 3D
    Acceleration** off. Click **OK**.
11. Click **Start** (the green arrow).
12. A black window opens. The Vanta boot menu shows for 5 seconds and starts
    the first entry by itself. The first start can take 1 to 3 minutes. A
    black screen for a while is normal.
13. KDE starts, logs in as user `vanta` by itself, and shows the Vanta desktop
    with the dark Vanta wallpaper and the bottom panel.

### Shut down the virtual machine

- When you are done, open the application menu (bottom left) → **Shut Down**
  → **Shut Down**. Or close the VM window and click **Power off the machine**
  → **OK**.
- To install Vanta to a real disk, use the USB stick steps in Step 5.

## Step 5: Make a Vanta USB stick with Rufus (or balenaEtcher)

Use this to start a real PC from a USB stick and to install Vanta to a real
disk. For balenaEtcher, select the ISO file, pick the USB stick and click
**Flash**. You do not need this for VirtualBox.

1. Plug in the USB stick. Make sure it has 8 GB or more.
2. Save all files you want to keep from the USB stick to another place.
3. Open **Rufus**.
4. In **Device**, pick your USB stick. Check the drive letter and size.
5. Click **SELECT** (in some versions the button is **Disk or ISO image
   (Please select)** and then **SELECT**).
6. Pick `Downloads\Vanta\live-image-amd64.hybrid.iso` and click **Open**.
7. Set these options:
   - **Boot selection:** `Disk or ISO image`
   - **Partition scheme:** `GPT`
   - **Target system:** `UEFI (non CSM)`
   - **File system:** `FAT32`
   - Leave **Cluster size** as it is.
8. Click **START**.
9. Click **OK** when Rufus warns that all data on the USB stick will be lost.
10. If Rufus asks how to write the image, choose **Write in ISO Image mode
    (Recommended)** and click **OK**.
11. Wait until the status says **READY**. Click **CLOSE**.
12. In the Windows taskbar, click the USB icon and click **Eject** before you
    remove the USB stick.

Do not use 7-Zip to copy files from the ISO to the USB stick. The stick will
not start that way. Use Rufus.

### Start a real PC from the USB stick

1. Plug the USB stick into the PC.
2. Turn on the PC. Press the boot menu key many times. The key is often
   `F12`, `F10`, `F11`, `Esc` or `Del`.
3. Pick the USB stick entry. On a UEFI PC it has `UEFI` in its name; on a Legacy/BIOS PC pick the plain USB entry.
4. Pick the first Vanta boot menu entry, or wait 5 seconds.
5. To install Vanta, click **Install Vanta** on the live desktop and follow the Calamares steps: language, keyboard, disk, user name and password. The installer erases the chosen disk. Then reboot, remove the USB stick, and log in with the password you set.

### Optional: start the USB stick in VirtualBox

VirtualBox cannot pick a USB stick with the normal ISO file picker. It needs a
small helper file that points to the physical USB disk. These steps are more
advanced.

1. Plug in the Vanta USB stick.
2. Right-click the **Start** button and click **Disk Management**. Find the
   USB stick in the list. Its name starts with `Disk` and a number. For
   example, `Disk 2`. (Disk 0 is usually your Windows disk.) Write down the
   number. Do not change any disk settings in this window.
3. Click **Start**, type `cmd`, right-click **Command Prompt**, and click
   **Run as administrator**.
4. Make a helper file on your Desktop. Change `PhysicalDrive2` to your USB
   disk number:
   ```bat
   "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe" internalcommands createrawvmdk -filename "%USERPROFILE%\Desktop\vanta-usb.vmdk" -rawdisk \\.\PhysicalDrive2
   ```
   You must see the line `RAW host disk access VMDK file ... created
   successfully.`.
5. In VirtualBox, create a VM like in Step 4, but leave **ISO Image** empty,
   tick **Skip Unattended Installation**, and choose **Do Not Add a Virtual
   Hard Disk**.
6. Select the VM → **Settings** → **System** → **Motherboard**. Tick **Enable
   EFI (special OSes only)**. Click **OK**.
7. Select the VM → **Settings** → **Storage**. Click **Controller: SATA** (or
   **Controller: IDE**). Click the hard disk icon with the green plus. Click
   **Choose a disk file...**. Pick `vanta-usb.vmdk` on your Desktop. Click
   **Open**, then **OK**.
8. Click **Start** (green arrow). The USB stick boots Vanta inside VirtualBox. Keep this session live only; for a real install, start the PC from the USB stick directly.
9. When done, shut down Vanta. Remove `vanta-usb.vmdk` from the VM storage
   before you unplug the USB stick.

If Windows says the file is in use, close File Explorer and other windows that
show the USB stick, then try again.

## If Vanta does not start in VirtualBox

- **Black screen for more than 4 minutes:** close the VM window, click
  **Power off the machine** → **OK**. Start the VM again. In the boot menu,
  pick the fail-safe live entry.
- **"No bootable medium found":** the ISO is not attached. Select the VM →
  **Settings** → **Storage**. Attach the ISO under **Controller: IDE**
  (click **Empty** → disk icon → **Choose a disk file...** → pick the ISO →
  **Open**). Click **OK**.
- **The window is too small:** click **View** → **Full-screen Mode**.
- **The mouse is captured:** press the **Host key** at the bottom right of the
  VM window (usually Right Ctrl).
- **A value does not match:** do not start Vanta. Download the parts again.

## Safety notes

- Download Vanta only from `https://github.com/ardyntech91/vanta/releases/tag/v1.0`.
- Back up your files before you install Vanta to a real disk or write a USB stick.
- Do not share your real folders with the VirtualBox VM.
- The Vanta ISO is not signed yet. The SHA-256 value only proves that your
  download is complete and matches the checksum file.
