# Arch Linux

Arch Linux - Full disk encryption install (LVM on LUKS2 + UKI + Secure Boot + TPM2)

## Disable beep

```bash
rmmod pcspkr
```

## Remap CAPS-LOCK to CTRL

```bash
echo "keymaps 0-127" > kbd-map
echo "keycode 58 = Control" >> kbd-map
loadkeys kbd-map
```

## Network

Ensure your network interface is listed and enabled, for example with `ip-link(8)`:

```bash
ip link
```

### Connect to wi-fi

```bash
iwctl device list
iwctl station <wlan0> scan
iwctl station <wlan0> get-networks
iwctl station <wlan0> connect <SSID>
```

### Connect to ethernet

Ethernet is configured automatically via `systemd-networkd` on the Arch live ISO.

### Check network

```bash
ping 1.1.1.1 -c 4
```

## SSH Remote Installation <sup>[ optional ]</sup>

Enable ssh service from the live iso installation media and start screen session

```bash
passwd
ip addr
systemctl start sshd
screen -S share-screen
```

SSH to remote host and shared screen session

```bash
ssh root@192.168.0.42
screen -x share-screen
```

## Local Install with `tmux` <sup>[ optional ]</sup>

Copy-paste commands directly on the TTY (no SSH or mouse needed):

* Tab 1 - open this guide in `vim`
* Tab 2 - run the installation shell

```bash
curl -L https://github.com/yavorski/dotfiles/archive/main.tar.gz | tar xz
cd dotfiles-main
tmux -f tmux/tmux.conf
vim -u .vimrc -c 'set notermguicolors' -R arch-linux.md
```

Create tab 2 for the installation shell with <kbd>Ctrl-b</kbd> <kbd>c</kbd>.

Copy-paste workflow (`tmux/tmux.conf` uses `base-index 1`):

* <kbd>Ctrl-b</kbd> <kbd>c</kbd> - create tab 2 (install shell)
* <kbd>V</kbd> then <kbd>Space</kbd> <kbd>Y</kbd> - in tab 1 (`vim`), select command lines and copy to `tmux` buffer
* <kbd>Ctrl-b</kbd> <kbd>2</kbd> - switch to tab 2 (install shell)
* <kbd>Ctrl-b</kbd> <kbd>]</kbd> - paste
* <kbd>Ctrl-b</kbd> <kbd>1</kbd> - switch back to tab 1 (guide)
* <kbd>Ctrl-b</kbd> <kbd>[</kbd> / <kbd>q</kbd> - enter / exit scroll mode (tab 2)

## Configure Mirrorlist

Stop the live ISO's `reflector.service` so it doesn't overwrite the list, then pick the fastest HTTPS mirrors nearby:

```bash
systemctl stop reflector.service
reflector --protocol https --country 'BG,RO,GR,RS,HU,AT,DE' --age 12 --fastest 10 --sort rate --save /etc/pacman.d/mirrorlist
pacman -Syy
```

## Console Font <sup>[ optional ]</sup>

```bash
setfont ter-v16b
```

## Verify the `UEFI/BOOT` mode

Check UEFI bitness (should print `64`) and efivars:

```bash
cat /sys/firmware/efi/fw_platform_size
ls /sys/firmware/efi/efivars
```

## Clock

Update the system clock

```bash
timedatectl set-ntp true
timedatectl status
```

## Format `NVME/SSD` <sup>[ optional, destructive ]</sup>

NVMe-only - skip for SATA SSDs (`/dev/sda`).

Check if your NVMe supports `4096` byte sectors (`data_size` = `4096`, `ms` = `0`):

```bash
nvme id ns -v /dev/nvme0n1 | grep -E -A 16 "^lbaf +ms"
```

* No `4096` row (512B-only drive) -> **Skip**
* `4096` row already has `in_use` = `yes` -> **Skip** (unless you want to wipe the whole drive)
* `4096` row with `ms = 0` is available -> **Format to 4K** using its `lbaf` number (erases all data):

```bash
# Format drive to 4K sectors using the lbaf number from the table above (wipes all data)
# Example: nvme format --lbaf=1 /dev/nvme0n1
nvme format --lbaf=<N> /dev/nvme0n1

# verify: the 4096 row should now show in_use = yes
nvme id ns -v /dev/nvme0n1 | grep -E -A 16 "^lbaf +ms"
```

## Disk Partitioning

* `LVM` on `LUKS` on a partition with `TPM2` and `Secure Boot`
* https://wiki.archlinux.org/title/Dm-crypt/Encrypting_an_entire_system#LUKS_on_a_partition_with_TPM2_and_Secure_Boot

```bash
fdisk -l
```

The following partitions are required

|        | Mount point | Partition        | Partition type | Encryption | Size          |
| ------ | ----------- | ---------------- | -------------- | ---------- | ------------- |
| `/efi` | `/mnt/efi`  | `/dev/nvme0n1p1` | EFI System     |            | 4GB           |
| `/`    | `/mnt`      | `/dev/nvme0n1p2` | Linux LVM      | luks2      | 256GB+ (rest) |

## Start `fdisk`

```bash
fdisk /dev/nvme0n1
```

0. Create new partition table

  * <kbd>g</kbd> - create new GPT partition table

1. Create `EFI` partition

  * <kbd>n</kbd> - Add new partition
  * <kbd>1</kbd> - Partition number
  * <kbd>Enter</kbd> - For first sector
  * <kbd>+4G</kbd> - For last sector
  * <kbd>t</kbd> - Change partition type
  * <kbd>1</kbd> - Partition type - `(1) EFI System` (or `uefi`)

2. Create `LVM` partition

  * <kbd>n</kbd> - Add new partition
  * <kbd>2</kbd> - Partition number
  * <kbd>Enter</kbd> - For first sector
  * <kbd>+256G</kbd> | <kbd>Enter</kbd> - For last sector
  * <kbd>t</kbd> - Change partition type
  * <kbd>2</kbd> - Number of partition
  * <kbd>44</kbd> - Partition type - `(44) Linux LVM` (or `lvm`)

3. Save changes

  * <kbd>p</kbd> - print partition table
  * <kbd>w</kbd> - write table to disk and exit

## Setup LVM & Encryption

```bash
cryptsetup -y -v luksFormat --type luks2 --sector-size 4096 /dev/nvme0n1p2
cryptsetup open --type luks --allow-discards --perf-no_read_workqueue --perf-no_write_workqueue --persistent /dev/nvme0n1p2 lvm

pvcreate --dataalignment 1m /dev/mapper/lvm
vgcreate vg /dev/mapper/lvm

lvcreate -L 32G vg -n lv-swap
lvcreate -L 128G vg -n lv-root
lvcreate -l 100%FREE -n lv-home vg
```

> [!NOTE]
> When re-opening an existing LVM-on-LUKS layout in recovery, activate the volume group with `vgscan && vgchange -ay`.

## Make FS

```bash
mkswap /dev/vg/lv-swap
swapon /dev/vg/lv-swap

mkfs.ext4 -b 4096 /dev/vg/lv-root
mount /dev/vg/lv-root /mnt

mkfs.ext4 -b 4096 /dev/vg/lv-home
mount --mkdir /dev/vg/lv-home /mnt/home

mkfs.vfat -F32 /dev/nvme0n1p1
mount --mkdir -o uid=0,gid=0,fmask=0077,dmask=0077 /dev/nvme0n1p1 /mnt/efi
```

## Install Arch Linux

```bash
# -i: prompt for confirmation
# -K: initialize a fresh pacman keyring in /mnt
pacstrap -iK /mnt base base-devel vim
genfstab -U /mnt >> /mnt/etc/fstab
```

---

## Enter `arch-chroot`

---

# Install base system

```bash
# -S: systemd mode so bootctl install creates the UEFI NVRAM boot entry
arch-chroot -S /mnt

echo KEYMAP=us > /etc/vconsole.conf
echo FONT=ter-v16b >> /etc/vconsole.conf

pacman -S linux linux-headers linux-firmware mkinitcpio efibootmgr lvm2 e2fsprogs dosfstools tpm2-tss terminus-font

# Install CPU microcode (choose one):
# pacman -S amd-ucode
# pacman -S intel-ucode
```

## Configure `mkinitcpio`

```bash
vim /etc/mkinitcpio.conf
```

* Add to HOOKS -> `systemd`, `microcode`, `keyboard`, `sd-vconsole`, `sd-encrypt`, `lvm2`

File `/etc/mkinitcpio.conf` should look like this:

```bash
# /etc/mkinitcpio.conf
BINARIES=()
HOOKS=(base systemd autodetect microcode modconf kms keyboard sd-vconsole block sd-encrypt lvm2 filesystems fsck)
```

> [!WARNING]
> Do not regenerate the initramfs yet - configure `/etc/cmdline.d/`, `systemd-ukify`, `linux.preset`, and `bootctl install` first.

## Set kernel command line

`mkinitcpio` reads kernel parameters from all `*.conf` files in `/etc/cmdline.d/` (ignoring `#` comment lines).

```bash
mkdir -p /etc/cmdline.d
cat <<EOF > /etc/cmdline.d/root.conf
rd.luks.name=$(blkid --match-tag UUID --output value /dev/nvme0n1p2)=lvm
rd.luks.options=tpm2-device=auto,tpm2-measure-pcr=yes
root=/dev/vg/lv-root
rw
rootfstype=ext4
EOF

# verify UUID was populated (not empty)
cat /etc/cmdline.d/root.conf
```

`/etc/cmdline.d/root.conf` should look like:

```ini
# /etc/cmdline.d/root.conf
rd.luks.name=<DEVICE-UUID>=lvm
rd.luks.options=tpm2-device=auto,tpm2-measure-pcr=yes
root=/dev/vg/lv-root
rw
rootfstype=ext4
```

> [!IMPORTANT]
> `tpm2-measure-pcr=yes` disables automatic libcryptsetup token plugins, so `tpm2-device=auto` **must** be set alongside it for TPM2 unlock to work.
> It extends PCR 15 with the LUKS volume key right after unlocking root so an empty PCR 15 policy (`15:sha256=0000...0`) cannot be unsealed again after early boot.

## Configure `systemd-ukify`

```bash
pacman -S systemd-ukify
mkdir -p /etc/kernel
vim /etc/kernel/uki.conf
```

Enter the following configuration:

* Uses a dedicated `-initrd` key pair so `/etc/systemd/tpm2-pcr-public-key.pem` stays reserved for all-phase host-OS policies.
* Enables `SignInitrdPCRs=yes` for NvPCR initialization.

```ini
# /etc/kernel/uki.conf
# --------------------
[UKI]
OSRelease=@/etc/os-release
PCRBanks=sha256
PCRPKey=/etc/systemd/tpm2-pcr-public-key-initrd.pem
SignInitrdPCRs=yes

[PCRSignature:initrd]
Phases=enter-initrd
PCRPublicKey=/etc/systemd/tpm2-pcr-public-key-initrd.pem
PCRPrivateKey=/etc/systemd/tpm2-pcr-private-key-initrd.pem
```

> [!NOTE]
> Since `sbctl` handles Secure Boot signing, do not set `SecureBootSigningTool`, `SecureBootPrivateKey`, or `SecureBootCertificate` in `/etc/kernel/uki.conf`.

Generate the key pair for the PCR policy:

```bash
ukify genkey --config=/etc/kernel/uki.conf
```

Modify `/etc/mkinitcpio.d/linux.preset` to build UKIs directly on `/efi`:

```bash
vim /etc/mkinitcpio.d/linux.preset
```

```ini
# /etc/mkinitcpio.d/linux.preset
# ------------------------------
ALL_kver="/boot/vmlinuz-linux"
PRESETS=('default' 'fallback')

default_uki="/efi/EFI/Linux/arch-linux.efi"
default_options="--splash /usr/share/systemd/bootctl/splash-arch.bmp"

fallback_uki="/efi/EFI/Linux/arch-linux-fallback.efi"
fallback_options="--skiphooks autodetect"
```

## Configure the boot loader & generate UKIs

Install `systemd-boot` (this also creates `/efi/EFI/Linux`):

```bash
bootctl install
mkdir -p /efi/EFI/Linux
```

Generate the `UKI`s and remove legacy initramfs images from `/boot`:

```bash
mkinitcpio -p linux
rm -f /boot/initramfs-linux.img /boot/initramfs-linux-fallback.img
```

Verify the `UKI` contains the `.pcrsig` and `.pcrpkey` sections:

```bash
ukify inspect /efi/EFI/Linux/arch-linux.efi
```

---

### Configure password

```bash
passwd
```

### Configure locale

```bash
ln -sf /usr/share/zoneinfo/Europe/Sofia /etc/localtime
hwclock --systohc
systemctl enable systemd-timesyncd

vim /etc/locale.gen
# uncomment:
# bg_BG.UTF-8 UTF-8
# en_GB.UTF-8 UTF-8
# en_US.UTF-8 UTF-8

locale-gen
echo LANG=en_US.UTF-8 > /etc/locale.conf
echo LC_TIME=en_GB.UTF-8 >> /etc/locale.conf
```

### Configure network

Using `iwd` for Wi-Fi management, `systemd-networkd` for `IP`/`DHCP` configuration (wired + wireless), and `systemd-resolved` for DNS (`1.1.1.1` + `8.8.8.8`).

```bash
pacman -S iwd
echo arch > /etc/hostname
```

Configure `/etc/hosts` (avoid `.local`, which is reserved for mDNS):

```bash
vim /etc/hosts
```

```ini
# /etc/hosts
127.0.0.1 localhost
::1       localhost
127.0.1.1 arch.localdomain arch
```

Configure `iwd` (Wi-Fi management only; let `systemd-networkd` handle DHCP/routing):

```bash
mkdir -p /etc/iwd
vim /etc/iwd/main.conf
```

```ini
# /etc/iwd/main.conf
[General]
EnableNetworkConfiguration=false
```

Configure `systemd-networkd` for Ethernet and Wi-Fi.
`UseDNS=no` keeps DHCP from overriding `systemd-resolved`'s `1.1.1.1` / `8.8.8.8` servers:

```bash
vim /etc/systemd/network/20-wired.network
```

```ini
# /etc/systemd/network/20-wired.network
[Match]
Name=en*

[Link]
RequiredForOnline=no

[Network]
DHCP=yes

[DHCPv4]
RouteMetric=100
UseDNS=no

[DHCPv6]
UseDNS=no

[IPv6AcceptRA]
RouteMetric=100
UseDNS=no
```

```bash
vim /etc/systemd/network/25-wireless.network
```

```ini
# /etc/systemd/network/25-wireless.network
[Match]
Name=wl*

[Link]
RequiredForOnline=no

[Network]
DHCP=yes
IgnoreCarrierLoss=3s

[DHCPv4]
RouteMetric=600
UseDNS=no

[DHCPv6]
UseDNS=no

[IPv6AcceptRA]
RouteMetric=600
UseDNS=no
```

Configure `systemd-resolved` with Cloudflare (`1.1.1.1`) and Google (`8.8.8.8`) DNS + DNSSEC + opportunistic DNS-over-TLS:

```bash
mkdir -p /etc/systemd/resolved.conf.d
vim /etc/systemd/resolved.conf.d/dns.conf
```

```ini
# /etc/systemd/resolved.conf.d/dns.conf
[Resolve]
DNS=1.1.1.1#cloudflare-dns.com 1.0.0.1#cloudflare-dns.com 8.8.8.8#dns.google 8.8.4.4#dns.google
DNSOverTLS=opportunistic
DNSSEC=allow-downgrade
```

Enable network services:

```bash
systemctl enable iwd
systemctl enable systemd-networkd
systemctl enable systemd-resolved
```

### Exit `arch-chroot`

```bash
exit
```

Point `/mnt/etc/resolv.conf` to `systemd-resolved`'s stub resolver.
Must be done outside `arch-chroot`, since `arch-chroot` bind-mounts `/etc/resolv.conf`:

```bash
ln -sf /run/systemd/resolve/stub-resolv.conf /mnt/etc/resolv.conf

# optional: copy saved Wi-Fi profile from the live ISO so Wi-Fi auto-connects on first boot
cp -a /var/lib/iwd /mnt/var/lib/
```

## Reboot into `UEFI`

```bash
umount -R /mnt
systemctl reboot --firmware-setup
```

* Enable `Secure Boot`, turn on `Setup Mode` and `Clear All Keys`.
* Save changes, boot into Arch, and login as `root`.

> [!NOTE]
> If you did not copy `/var/lib/iwd` before rebooting, reconnect to Wi-Fi once and verify DNS:
>
> ```bash
> iwctl station <wlan0> connect <SSID>
> resolvectl status
> ```

## Secure Boot

* Sign the boot loader executables and the UKIs to enable Secure Boot.
* https://wiki.archlinux.org/title/Unified_Extensible_Firmware_Interface/Secure_Boot#Assisted_process_with_sbctl

```bash
pacman -S sbctl
sbctl status
sbctl create-keys

# if it fails, remove --firmware-builtin or --tpm-eventlog; add --ignore-immutable if efivars are immutable
sbctl enroll-keys --microsoft --firmware-builtin --tpm-eventlog

sbctl status
sbctl verify
```

Sign all the files reported by `sbctl verify`:

```bash
sbctl sign --save /efi/EFI/BOOT/BOOTX64.EFI
sbctl sign --save /efi/EFI/systemd/systemd-bootx64.efi
sbctl sign --save /efi/EFI/Linux/arch-linux.efi
sbctl sign --save /efi/EFI/Linux/arch-linux-fallback.efi
```

The `--save` flag registers the files so `sbctl`'s pacman and `mkinitcpio` hooks automatically re-sign them on kernel, `systemd`, or `mkinitcpio` updates.

Sign `systemd-boot`'s source binary and enable automatic bootloader updates on `systemd` upgrades:

```bash
sbctl sign --save --output /usr/lib/systemd/boot/efi/systemd-bootx64.efi.signed /usr/lib/systemd/boot/efi/systemd-bootx64.efi
systemctl enable systemd-boot-update.service
```

Reboot and verify that `Secure Boot` is enabled:

```bash
reboot
bootctl
```

> [!TIP]
> Should show: `Secure Boot: enabled (user)`.
> Some motherboards leave Secure Boot disabled after key enrollment - if it shows `disabled (user)`, re-enable Secure Boot in UEFI setup before enrolling TPM2.

## TPM Check & PCR States

Check `TPM` support and current PCR values:

```bash
systemd-analyze has-tpm2
systemd-analyze pcrs
```

Choose which PCRs to bind. A `PCR` is a TPM register measuring specific boot state:

| PCR | Name               | Description                                     | Will change                                                          |
| --- | ------------------ | ----------------------------------------------- | -------------------------------------------------------------------- |
| 0   | platform-code      | Core System Firmware - Executable Code          | On UEFI/firmware/microcode update                                    |
| 1   | platform-config    | Core System Firmware Data - UEFI Settings       | On UEFI/BIOS settings, boot order, or SMBIOS change                  |
| 3   | external-config    | Option ROM / UEFI Driver Configuration Data     | On hardware changes or device firmware/config updates                |
| 5   | boot-loader-config | Boot Manager Config (`loader.conf`) & GPT Table | On `loader.conf` or GPT partition table changes                      |
| 7   | secure-boot-policy | Secure Boot State and its keys                  | On Secure Boot enable/disable or Secure Boot keys/cert update        |
| 11  | kernel-boot        | UKI PE sections & boot phases                   | On kernel/initrd/cmdline/UKI changes (handled via signed PCR policy) |
| 15  | system-identity    | LUKS volume key, machine-id, filesystem         | Extended after root LUKS unlock (`tpm2-measure-pcr=yes`)             |

## Enroll LUKS key in TPM

> [!WARNING]
> Make sure Secure Boot is active in **user** mode before binding to PCR 7.
> Binding only to pre-boot PCRs (0–7) leaves a rogue-OS attack vector.
> Combine PCR 7 + signed PCR 11 (`initrd` policy) + empty PCR 15 (+ optional PIN) to mitigate it.

```bash
systemd-cryptenroll --tpm2-device=list

# Recommended: enroll a high-entropy recovery key and store it safely offline
systemd-cryptenroll /dev/nvme0n1p2 --recovery-key

# Check current slots
systemd-cryptenroll /dev/nvme0n1p2

# Balanced (PCR 7 + signed PCR 11 initrd policy + empty PCR 15, no PIN):
systemd-cryptenroll \
  --wipe-slot=tpm2 \
  --tpm2-device=auto \
  --tpm2-with-pin=no \
  --tpm2-public-key-policyref=initrd \
  --tpm2-public-key=/etc/systemd/tpm2-pcr-public-key-initrd.pem \
  --tpm2-pcrs=7+15:sha256=0000000000000000000000000000000000000000000000000000000000000000 \
  /dev/nvme0n1p2

# Strict (PIN + PCR 0/1/3/5/7 + signed PCR 11 initrd policy + empty PCR 15):
systemd-cryptenroll \
  --wipe-slot=tpm2 \
  --tpm2-device=auto \
  --tpm2-with-pin=yes \
  --tpm2-public-key-policyref=initrd \
  --tpm2-public-key=/etc/systemd/tpm2-pcr-public-key-initrd.pem \
  --tpm2-pcrs=0+1+3+5+7+15:sha256=0000000000000000000000000000000000000000000000000000000000000000 \
  /dev/nvme0n1p2

# Verify bound PCRs, public key, policyref, and PIN:
cryptsetup luksDump /dev/nvme0n1p2 | grep -E 'tpm2-(hash-pcrs|pubkey|pin)'

systemctl reboot
```

> [!CAUTION]
> Binding to PCR `0`, `1`, `3`, or `5` increases security, but TPM unlock will fall back to LUKS passphrase when they change:
>
> * **PCR 0:** UEFI/firmware update
> * **PCR 1:** BIOS settings or boot order change
> * **PCR 3:** hardware or Option ROM config change
> * **PCR 5:** GPT partition table or `loader.conf` change
>
> When that happens, unlock with your passphrase or recovery key and re-run `systemd-cryptenroll --wipe-slot=tpm2 ...`.

## TPM key removal & troubleshooting

Remove the `TPM2` keyslot (and its `PIN`) from the `LUKS2` device:

```bash
systemd-cryptenroll --wipe-slot=tpm2 /dev/nvme0n1p2
```

Equivalent manual removal:

```bash
cryptsetup luksDump /dev/nvme0n1p2
# look for systemd-tpm2 keyslot
# example -> 1: systemd-tpm2 -> Keyslot: 2
cryptsetup luksKillSlot /dev/nvme0n1p2 2
cryptsetup token remove --token-id 1 /dev/nvme0n1p2
```

After removal you can enroll the `TPM` again.
There is no need to generate a new `recovery-key` as the previous one is still enrolled.

> [!NOTE]
> Routine kernel/`mkinitcpio` updates do **not** require re-enrolling `TPM2` (PCR 11 uses a signed policy).
> Re-enrollment is only needed if an update changes a hash-bound PCR (`0`, `1`, `3`, `5`, `7`), e.g. a new initrd separator measurement.

---

# Arch Linux Post Install

Installation is ready now. Everything below is optional.

---

```bash
pacman -Syu
```

## Microcode

If you skipped `microcode` during base install, install it now (`mkinitcpio` and `sbctl` hooks will rebuild and re-sign the `UKI`s automatically):

* [Arch Wiki - Microcode](https://wiki.archlinux.org/title/Microcode)

```bash
# For AMD CPUs:
pacman -S amd-ucode

# For Intel CPUs:
pacman -S intel-ucode
```

## Install GPU drivers

GPU Drivers and video acceleration

* [https://wiki.archlinux.org/title/AMDGPU](https://wiki.archlinux.org/title/AMDGPU)
* [https://wiki.archlinux.org/title/Intel_graphics](https://wiki.archlinux.org/title/Intel_graphics)
* [https://wiki.archlinux.org/title/Hardware_video_acceleration](https://wiki.archlinux.org/title/Hardware_video_acceleration)

### AMD GPU

```bash
pacman -S mesa vulkan-radeon vulkan-mesa-layers
```

### Intel GPU

```bash
pacman -S mesa vulkan-intel intel-media-driver
```

### Verify (AMD & Intel)

```bash
pacman -S libva-utils vulkan-tools
vulkaninfo | grep -i "vulkan api"
vainfo
```

## PipeWire

Modern Linux audio/video server (replaces PulseAudio and JACK).
Required for desktop sound, Bluetooth audio, and Wayland screen sharing.

* [PipeWire - Arch Wiki](https://wiki.archlinux.org/title/PipeWire)

```bash
pacman -S pipewire pipewire-alsa pipewire-audio pipewire-jack pipewire-pulse wireplumber
```

## Improve SSD perf and lifespan

Enable weekly SSD TRIM so unused blocks are reclaimed, keeping write performance fast and reducing flash wear:

```bash
systemctl enable --now fstrim.timer
```

Verify DM-Crypt TRIM and workqueue flags (already persisted during `cryptsetup open`):

```bash
dmsetup table
cryptsetup luksDump /dev/nvme0n1p2 | grep 'Flags'
```

## [Zswap](https://wiki.archlinux.org/title/Zswap)

Compressed RAM cache in front of disk swap (`lv-swap`).
Keeps swapped pages in compressed memory first, improving responsiveness under memory pressure and reducing SSD writes.

* Enabled by default in Arch's `linux`, `linux-lts`, and `linux-zen` kernels (`CONFIG_ZSWAP_DEFAULT_ON=y`) - no cmdline drop-in needed.

> [!CAUTION]
> Do not use `zswap` with `zram` (`zram` is not enabled by default on Arch).

Verify:

```bash
dmesg | grep -i zswap
```

Should show:

> `zswap: loaded using pool zstd`

## Silent Boot

`FONT=` in `/etc/vconsole.conf` can cause a brief screen flash with `silent boot` and `sd-vconsole`.
Comment it out **before** running `mkinitcpio -p linux` below so the change is baked into the `UKI`.

To suppress boot messages, add a drop-in under `/etc/cmdline.d/` (omit `amdgpu.seamless=1` on Intel GPUs):

```bash
cat <<EOF > /etc/cmdline.d/silent-boot.conf
amdgpu.seamless=1
quiet
loglevel=3
systemd.show_status=auto
rd.udev.log_level=3
EOF
```

```bash
mkinitcpio -p linux
```

<details>
  <summary>Full combined cmdline reference (<code>root.conf</code> + <code>silent-boot.conf</code>)</summary>

```ini
# /etc/cmdline.d/root.conf (all options combined)
rd.luks.name=<DEVICE-UUID>=lvm
rd.luks.options=tpm2-device=auto,tpm2-measure-pcr=yes
root=/dev/vg/lv-root
rw
rootfstype=ext4
amdgpu.seamless=1
quiet
loglevel=3
systemd.show_status=auto
rd.udev.log_level=3
```
</details>

## Power Management (`power-profiles-daemon`)

Switches between `power-saver`, `balanced`, and `performance` profiles cleanly without breaking Wi-Fi/USB devices.

* Do not use `tlp` or `powertop --auto-tune` alongside `power-profiles-daemon`.

```bash
pacman -S power-profiles-daemon python-gobject
systemctl enable --now power-profiles-daemon.service

# check / switch profiles
powerprofilesctl list
powerprofilesctl set balanced
```

---

## [Security](https://wiki.archlinux.org/title/Security)

Basic Firewall

```bash
pacman -S ufw
ufw enable
ufw status verbose
systemctl enable --now ufw
```

Verify `systemd-resolved` DNS, DNSSEC, and DNS-over-TLS:

```bash
resolvectl status
```

## Check for errors

```bash
systemctl --failed
journalctl -p 3 -xb
```

## Add user

`sudo` is already installed via `base-devel`.

```bash
useradd -m -G wheel <user>
passwd <user>
EDITOR=vim visudo
# uncomment: %wheel ALL=(ALL:ALL) ALL
```

---

## Additions

---

## Cron `crontab`

Cronie

```bash
pacman -S cronie brightnessctl
systemctl enable --now cronie.service
crontab -e
crontab -l
```

Cron list

```ini
@reboot brightnessctl --device platform::micmute set 0
```

## Dev Tools

```bash
pacman -S fish fisher
pacman -S git git-delta
pacman -S curl wget rsync
pacman -S procs htop bottom
pacman -S bat man-db tldr
pacman -S tree eza lsd zoxide
pacman -S duf dust
pacman -S fx tokei
pacman -S fd fzf skim ripgrep the_silver_searcher
pacman -S helix neovim neovide
pacman -S starship
pacman -S alacritty kitty ghostty
pacman -S fastfetch
pacman -S gcc clang cmake python rust nodejs npm typescript zig
```

## Fonts

```bash
pacman -S ttf-ibm-plex ttf-jetbrains-mono ttf-ubuntu-font-family

pacman -S terminus-font gnu-free-fonts cantarell-fonts powerline-fonts otf-font-awesome noto-fonts-emoji adobe-source-code-pro-fonts

pacman -S ttf-intone-nerd ttf-ubuntu-mono-nerd ttf-ibmplex-mono-nerd ttf-jetbrains-mono-nerd ttf-nerd-fonts-symbols-mono ttf-nerd-fonts-symbols-common
```

## Paru AUR Helper

Switch to non-root user:

```bash
git clone https://aur.archlinux.org/paru-bin.git && cd paru-bin && makepkg -si && paru --gendb
```

AUR fonts:

```bash
paru -S ttf-intel-one-mono
```

## Sway Window Manager

* [Sway - Arch wiki](https://wiki.archlinux.org/title/Sway)
* [Sway - Github wiki](https://github.com/swaywm/sway/wiki)

```bash
pacman -S sway swaybg swayimg swayidle swaylock swaync waybar nwg-bar
```

## Hyprland Window Manager

* [Hyprland - wiki](https://wiki.hypr.land/)
* [Hyprland - Arch wiki](https://wiki.archlinux.org/title/Hyprland)

```bash
pacman -S hyprland hypridle hyprlock hyprcursor hyprutils hyprpaper hyprwayland-scanner
pacman -S fuzzel cosmic-files waybar nwg-bar nwg-look swaync wl-clipboard adwaita-cursors
pacman -S xdg-desktop-portal-gtk xdg-desktop-portal-hyprland
```

## Login / Display Manager

### Ly

```bash
pacman -S ly
systemctl enable ly@tty2.service
systemctl disable getty@tty2.service
```

### Lemurs

```bash
pacman -S lemurs
systemctl disable display-manager.service
systemctl enable lemurs.service
```

## Browser

Keyring (`gnome-keyring` + `libsecret` - skip deprecated `libgnome-keyring`):

```bash
pacman -S gnome-keyring libsecret
systemctl --user start gnome-keyring-daemon.socket
```

Install browser(s):

```bash
pacman -S chromium
paru -S brave-bin google-chrome
```

Copy Wayland, VA-API, and keyring flags (`chrome/*-flags.conf`):

```bash
cp chrome/*-flags.conf ~/.config/
```

Verify:

```bash
systemctl --user status gnome-keyring-daemon.socket
secret-tool search --all application brave
```

* `brave://gpu` -> `Video Decode: Hardware accelerated`, `Ozone platform: wayland`
* `brave://media-internals` -> `kVideoDecoderName: VaapiVideoDecoder`, `kIsPlatformVideoDecoder: true`

---

## Info `pacman`

* `pacman -Ss <keyword>` - search package
* `pacman -R <package-name>` - remove pkg
* `pacman -Rs <package-name>` - remove pkg with dependencies
* `pacman -Q` - list all installed packages
* `pacman -Qi <package-name>` - info and reason for installation
* `pacman -Qm [package-name]` - list foreign (AUR) packages
* `pacman -Qdt` - list all packages no longer required as dependencies
* `pacman -Qet` - list all packages explicitly installed and not required as dependencies
* `pacman -R $(pacman -Qdtq)` - remove all of these unnecessary packages
* `pacman -Rns $(pacman -Qdtq)` - remove all of these unnecessary packages with their now-orphaned dependencies + skip config backups
* `pactree <package-name>` - view the dependency tree of a package

### Configure `pacman` options

```bash
vim /etc/pacman.conf
```

* `Color` - enable color output
* `ParallelDownloads` - adjust appropriately

### Info `paccache` & `checkupdates`

`pacman-contrib` provides `paccache` (cache cleanup) and `checkupdates` (safe non-root check for pending updates):

```bash
pacman -S pacman-contrib
checkupdates

# Pick one for automatic cache cleanup:
# Option 1: weekly systemd timer
systemctl enable --now paccache.timer

# Option 2: pacman hook (runs on every transaction)
# paru -S paccache-hook
```

* `pacman -Sc` - Remove cached packages not used
* `pacman -Scc` - Empty the entire `pacman` cache
* `paccache -d` - Perform a dry-run and show the number of candidate packages for deletion
* `paccache -r` - Remove all but the 3 most recent package versions from the `pacman` cache
* `paccache -rk 3` - Set the number of package versions to keep

## Misc

### Auto update `pacman` mirror list

```bash
sudo pacman -S reflector
sudo vim /etc/xdg/reflector/reflector.conf
```

```ini
# /etc/xdg/reflector/reflector.conf
--save /etc/pacman.d/mirrorlist
--protocol https
--country BG,RO,GR,RS,HU,AT,DE
--age 12
--fastest 10
--sort rate
```

```bash
sudo systemctl enable --now reflector.timer
```

### Make bootable usb with `dd`

Write to the whole block device (e.g. `/dev/sda`), **not** a partition (`/dev/sda1`):

```bash
sudo dd if=<file> of=<device> bs=16M status=progress oflag=sync
sudo dd if=arch-linux.iso of=/dev/sda bs=16M status=progress oflag=sync
```

### Update `uefi-bios`

* [geteltorito AUR](https://aur.archlinux.org/packages/geteltorito)
* [Bootable optical disk emulation](https://wiki.archlinux.org/title/Flashing_BIOS_from_Linux#Bootable_optical_disk_emulation)

```bash
geteltorito.pl -o <image>.img <image>.iso
geteltorito.pl -o uefi_bios.img r10ur26w.iso
sudo dd if=uefi_bios.img of=/dev/sda bs=512K oflag=sync
```

### Firmware Update `uefi-bios`

For `UEFI/BIOS` firmware:

```bash
# Install fwupd
sudo pacman -S fwupd

# Required under custom Secure Boot keys (sbctl):
# 1. Sign fwupd's EFI capsule updater so zz-sbctl.hook keeps it signed
sudo sbctl sign --save --output /usr/lib/fwupd/efi/fwupdx64.efi.signed /usr/lib/fwupd/efi/fwupdx64.efi

# 2. Disable shim expectation in /etc/fwupd/fwupd.conf:
# [uefi_capsule]
# DisableShimForSecureBoot=true
sudo systemctl restart fwupd.service

# Refresh metadata and check available firmware updates
fwupdmgr refresh
fwupdmgr get-devices
fwupdmgr get-updates

# Download and install updates (don't reboot yet)
fwupdmgr update --no-reboot-check

# Optional: remove TPM2 enrollment before reboot to skip one failed TPM unlock attempt
# (not required for safety as long as your LUKS passphrase / recovery key is enrolled)
sudo systemd-cryptenroll --wipe-slot=tpm2 /dev/nvme0n1p2

# Reboot to apply firmware update (unlock with passphrase if PCR 0/1/3/7 changed)
systemctl reboot

# Optional (USB) Install:
# 1. Disable Secure Boot
# 2. Boot and install UEFI updates from USB
# 3. Reboot and re-enable Secure Boot

# After reboot: re-enroll TPM2 with your chosen PCR policy
sudo systemd-cryptenroll \
  --wipe-slot=tpm2 \
  --tpm2-device=auto \
  --tpm2-with-pin=yes \
  --tpm2-public-key-policyref=initrd \
  --tpm2-public-key=/etc/systemd/tpm2-pcr-public-key-initrd.pem \
  --tpm2-pcrs=0+1+3+5+7+15:sha256=0000000000000000000000000000000000000000000000000000000000000000 \
  /dev/nvme0n1p2
```

## Links

* [Linux Kernel Docs](https://docs.kernel.org/)
* [Systemd - TPM2 PCR Measurements](https://systemd.io/TPM2_PCR_MEASUREMENTS)

* [Arch Wiki - Silent Boot](https://wiki.archlinux.org/title/Silent_boot)
* [Arch Wiki - Improve Performance](https://wiki.archlinux.org/title/Improving_performance)

* [Arch Wiki - UEFI - Secure Boot](https://wiki.archlinux.org/title/Unified_Extensible_Firmware_Interface/Secure_Boot#Assisted_process_with_sbctl)
* [Arch Wiki - Systemd Cryptenroll](https://wiki.archlinux.org/title/Systemd-cryptenroll)
* [Arch Wiki - Encrypt Entire System](https://wiki.archlinux.org/title/Dm-crypt/Encrypting_an_entire_system#LUKS_on_a_partition_with_TPM2_and_Secure_Boot)
* [Arch Wiki - UKI - Unified Kernel Image](https://wiki.archlinux.org/title/Unified_kernel_image)
* [Arch Wiki - TPM - Trusted Platform Module](https://wiki.archlinux.org/title/Trusted_Platform_Module)

* [Arch Wiki - TRIM](https://wiki.archlinux.org/title/Solid_state_drive#TRIM)
* [Arch Wiki - Advanced Format](https://wiki.archlinux.org/title/Advanced_Format#NVMe_solid_state_drives)
* [Arch Wiki - Partition Alignment](https://wiki.archlinux.org/title/Partitioning#Partition_alignment)
* [Arch Wiki - Discard/TRIM support for SSD](https://wiki.archlinux.org/title/Dm-crypt/Specialties#Discard/TRIM_support_for_solid_state_drives_(SSD))
* [Arch Wiki - Disable workqueue for increased SSD perf](https://wiki.archlinux.org/title/Dm-crypt/Specialties#Disable_workqueue_for_increased_solid_state_drive_(SSD)_performance)
