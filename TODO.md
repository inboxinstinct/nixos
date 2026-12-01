# TODO

## Secure Boot with Lanzaboote

**Status: DONE 2026-12-01.** Secure Boot enforced (user mode), booting via lanzastub 1.2.0; DBX intact (21,532 bytes).
Keys in /var/lib/sbctl. Enrolled with `--microsoft` (2011 + 2023 Microsoft CAs). Remaining: Windows check (D1–D2 below).
Note: `sbctl enroll-keys` needed `chattr -i` on the KEK and db efivars first.

Goal: turn Secure Boot back on (Windows 11 wants it) with NixOS still booting.
Uses [Lanzaboote](https://github.com/nix-community/lanzaboote) (v1.2.0 as of 2026-11-30).
Board: ASUS ROG Strix B650E-F. Windows is on `nvme0n1` with its own ESP; NixOS is on `nvme1n1`.

**BitLocker:** not in use (checked 2026-12-01: all Windows partitions are plain NTFS, none encrypted),
so no recovery key is needed. But Windows 11 can auto-enable *Device encryption* once Secure Boot
and TPM are on and you're signed in with a Microsoft account. After step 5, check
Settings → Privacy & security → Device encryption in Windows. If it turned on, turn it off or save
the recovery key (account.microsoft.com/devicerecoverykey) before changing firmware settings again.

1. **Config:** add the flake input `github:nix-community/lanzaboote/v1.2.0`
   (with `inputs.nixpkgs.follows = "nixpkgs"`), the module
   `lanzaboote.nixosModules.lanzaboote`, `pkgs.sbctl`, then:
   ```nix
   boot.loader.systemd-boot.enable = lib.mkForce false;
   boot.lanzaboote = { enable = true; pkiBundle = "/var/lib/sbctl"; };
   ```
2. **Before rebuilding:** `sudo sbctl create-keys`, then `rebuild`, then
   `sudo sbctl verify` (unsigned `kernel-*` files are expected).
3. **BIOS:** Boot → Secure Boot → Key Management → delete **only the Platform Key (PK)**.
   Do NOT "clear all keys" (that wipes the dbx revocation list).
   Set OS Type to "Windows UEFI mode".
4. **In NixOS:** `sudo sbctl enroll-keys --microsoft`.
   `--microsoft` is required: the Windows bootloader and GPU option ROM are Microsoft-signed.
5. **Reboot** and check that `bootctl status` shows `Secure Boot: enabled (user)`.
   Boot Windows once to confirm it still starts, then do the Device encryption check above.

## Switching between Windows and NixOS

- With Secure Boot on, the systemd-boot `windows` entry (which uses the EDK2 UEFI shell)
  won't work because the shell is unsigned.
- Plan: put NixOS first in the BIOS boot order, press **F8** at power-on to pick Windows.
- Optional: a `reboot-windows` command (`efibootmgr --bootnext <Windows entry>`) to restart
  straight into Windows once.
