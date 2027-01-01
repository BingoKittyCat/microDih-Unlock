# microDih Unlock

A macOS tool for getting persistent root access on AT&T/Cisco **DPH-153-AT** and **DPH-154 MicroCells**.

microDih basically automates the whole rooting process. It sets up the temporary network and provisioning environment the MicroCell expects, gets a root callback, installs persistent SSH access, sets a root password, and then cleans everything up when it's done.

This is mainly meant for research, preservation, and messing around with MicroCells that you own or have permission to modify.

## Supported Hardware

Currently supported:

- AT&T/Cisco MicroCell DPH-153-AT
- AT&T/Cisco MicroCell DPH-154

### What you need

- A Mac
- A dedicated wired Ethernet connection
- Built-in Ethernet or a USB Ethernet adapter
- Administrator access on the Mac
- Python 3 and the other dependencies installed by the setup process

Connect the MicroCell directly to the Ethernet port/adapter you're going to use.

## Quick Start

Clone or download the repo and open Terminal in the project folder.

First, make everything executable:

```bash
chmod +x root.sh scripts/*.sh
```

Then just run:

```bash
./root.sh
```

That's all you should need for a normal run.

If something isn't working or you just want to see exactly what it's doing, run it in debug mode:

```bash
./root.sh -d
```

That gives you the detailed DHCP, DNS, NTP, ACS, HTTP, and callback logs.

Run `root.sh` as your normal macOS account. It'll ask for administrator access when it actually needs it.

**Important:** when macOS gives you a `Password:` prompt, it wants your **Mac login password**. It is NOT asking for the new root password you chose for the MicroCell.

## What It Does

The script walks you through pretty much everything.

It will:

1. Find your wired Ethernet interfaces while ignoring stuff like Wi-Fi and Thunderbolt Bridge.
2. Ask which interface the MicroCell is directly connected to.
3. Ask for the MicroCell MAC address. You can just press Return and let it detect the MAC automatically from DHCP.
4. Ask you to choose and confirm the new persistent root password.
5. Set up the temporary networking and provisioning services.
6. Tell you when to power-cycle/reset the MicroCell.
7. Detect the MicroCell, its IP, and the management endpoints it's trying to use.
8. Get the root callback.
9. Install persistent SSH access and your root password.
10. Verify everything actually works and give you the SSH commands you'll need afterward.

Don't randomly reboot the MicroCell halfway through. If it needs to be power-cycled, the script will tell you.

## When It's Done

A successful run should eventually end with something like:

```text
Stage 8: Connecting to root SSH after reboot
Root SSH login succeeded; installing the password now.

Stage 9: Installing the persistent root password
Root password installed; all temporary lab services are stopped.

Stage 10: Complete
```

At that point, the MicroCell has persistent root SSH access and the root password you picked.

Stage 10 gives you two SSH commands.

The first one uses the generated private key and is ready to copy/paste while the MicroCell is still directly connected to your Mac.

The second one is for password SSH after you move the MicroCell onto your normal network. It'll contain:

```text
192.168.1.X
```

Just replace that with whatever IP your router gives the MicroCell.

## Generated Files

microDih creates its working files in:

```text
work/
cert-backups/
```

The one-shot runner puts its diagnostics and service logs in:

```text
work/one-shot/
```

This stuff can include:

- SSH keys
- Runtime configuration
- Certificates and certificate backups
- Diagnostics
- Logs

**Don't delete the project folder after you're done.** Your generated SSH private key is in there, and you'll probably want that later.

Also, obviously, don't upload your generated private keys to GitHub.

## Project Layout

```text
microDih-Unlock/
├── .gitignore
├── LICENSE
├── README.md
├── root.sh
└── scripts/
    ├── 00-configure.sh
    ├── 01-install.sh
    ├── 02-network-services.sh
    ├── 03-listener.sh
    ├── 04-acs.sh
    ├── 05-key-server.sh
    ├── 06-ssh-femto.sh
    ├── 07-set-root-password.sh
    ├── 08-test-password-login.sh
    ├── 09-remove-aliases.sh
    ├── 10-diagnose-link.sh
    ├── certpatch.sh
    ├── common.sh
    ├── create-lab-certs.sh
    ├── femto-install-key.sh
    ├── ntp_server.py
    └── patch-acs.sh
```

For a normal root, you don't need to manually run all of these.

Just use:

```bash
./root.sh
```

The stuff inside `scripts/` is what the main runner uses for each stage. There are also some helpers in there for things like direct SSH access, password login testing, and diagnostics.

## How It Works

These MicroCells were built to connect back to AT&T's provisioning infrastructure when they boot.

Obviously, that infrastructure isn't exactly useful for this anymore.

microDih creates a temporary local environment that provides the parts of that infrastructure needed for the rooting process. It handles the DHCP, DNS, NTP, management/provisioning services, certificates, HTTP server, and root callback without making you manually set all of that up.

Once it gets root, it installs a generated SSH key and sets up persistent access so you can still get back into the MicroCell after it reboots.

The temporary services are shut down when the process finishes.

## Acknowledgements

This project wouldn't exist without the work already done on these MicroCells.

### nickvsnetworking/DPH153-AT

The original DPH153-AT project did a ton of the work figuring out the DPH-153, its CWMP/ACS provisioning environment, getting root access, and eventually getting the thing working with private 3G infrastructure.

Project:

https://github.com/nickvsnetworking/DPH153-AT

### dondaplayer1/dph154

Donda figured out how to adapt the DPH153-AT work to the DPH-154, including the provisioning setup, root callback method, persistent SSH setup, and persistent root password.

Project:

https://github.com/dondaplayer1/dph154

microDih takes the work from both of those projects and turns it into an automated macOS workflow instead of making you manually set up every part of the process.

Huge thanks to both of them for doing the research that made this possible.

## Disclaimer

This is for research, preservation, and experimenting with hardware you own or have permission to modify.

This project isn't affiliated with AT&T, Cisco, or ip.access, and obviously none of them support it.

There's always a chance of breaking something when you're modifying embedded hardware, so keep backups of anything you care about.

## License

microDih Unlock is released under the **GNU General Public License v3.0 (GPL-3.0)**.

See `LICENSE` for the full license.
