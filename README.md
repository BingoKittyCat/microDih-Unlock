# microDih Unlock

macOS setup and root-access workflow for authorized DPH-153-AT and DPH-154
hardware on a dedicated wired Ethernet connection.

## Run

Connect the femtocell directly to a wired Ethernet port or USB Ethernet adapter,
then open Terminal in this folder:

```bash
chmod +x root.sh scripts/*.sh
./root.sh
```

For detailed DHCP, DNS, NTP, ACS, HTTP, and callback logs:

```bash
./root.sh -d
```

Run `root.sh` as your normal macOS account. It requests administrator access
only when required. At the macOS `Password:` prompt, enter the password used to
log into your Mac—not the password you selected for the femtocell.

## What the runner asks

- It lists only wired Ethernet-capable interfaces; Wi-Fi and Thunderbolt Bridge
  are omitted.
- Select the interface directly connected to the femtocell.
- Press Return at the MAC prompt to detect the femtocell automatically from its
  DHCP request. Manual MAC entry remains available.
- Choose and confirm the new femtocell root password.
- Power-cycle or reset the femtocell only when Stage 4 requests it.

## Completion

The runner discovers the unit's address and rotating management endpoints,
installs persistent key-based root SSH, verifies a root login, installs the
chosen root password, and then stops its temporary lab services.

Stage 10 prints two commands:

1. The complete private-key command for the current direct Ethernet link.
2. A legacy-compatible password SSH command containing `192.168.1.X`; replace
   that placeholder with the address assigned by your router after moving the
   femtocell onto your LAN.

Generated keys, configuration, backups, and logs are under `work/` and
`cert-backups/`. Keep the package folder because it contains the matching SSH
private key.

## Layout

```text
microDih-Unlock/
├── LICENSE
├── README.md
├── root.sh
└── scripts/
    └── helper and diagnostic scripts
```

The normal workflow needs only `root.sh`. Advanced helpers remain available in
`scripts/`, including direct-link SSH and password-login testing.
