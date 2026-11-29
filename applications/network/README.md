# Nuke Wi-Fi

The Wi-Fi window of Nuke OS. A click on the network icon in the panel opens
it (nm-tray, patched: on Wayland a tray applet cannot open its own pop-up
menu), and it is in the menu as **Wi-Fi**.

- Lists the networks in range (strongest first, the connected one on top),
  with signal strength and whether they are secured or saved.
- **Connect** asks for the password of a new WPA/WPA2/WPA3-Personal network
  and saves it; a wrong password is not kept, so the next try asks again.
  Open and OWE networks connect directly.
- **Disconnect**, **Forget** (deletes a saved network), **Hidden network…**,
  and the Wi-Fi on/off switch.
- **Advanced…** opens nmtui for everything else: work and school networks
  that need a user name (802.1X), static addresses, VPNs, editing saved
  connections.

It talks to NetworkManager over D-Bus with NetworkManagerQt: passwords are
never passed on a command line. Saving a network for all users is allowed
without a password for administrators in their own session (polkit rule
`50-nukeos-networkmanager.rules`).
