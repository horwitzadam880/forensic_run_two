#!/usr/bin/bash
set -euo pipefail

RDP_USER="capture"

# 1. Fetch password from GCP Secret Manager if running on GCP; fallback for local ISO test
if curl -sf -H "Metadata-Flavor: Google" http://google.internal --connect-timeout 2 >/dev/null 2>&1; then
  RDP_PASS="$(gcloud secrets versions access latest --secret="rdp-capture-password")"
else
  RDP_PASS="${RDP_PASSWORD:-LocalTestPass123!}"
fi

# 2. Install XFCE, xrdp, and Docker (if not already installed)

# automatically accepts default answers
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y xfce4 dbus-x11 xrdp docker.io

# 3. Create the RDP user (idempotent) and set password without echoing to logs
if ! id -u "${RDP_USER}" >/dev/null 2>&1; then
  useradd -m -s /bin/bash -G docker "${RDP_USER}"
else
  usermod -aG docker "${RDP_USER}"
fi

printf '%s:%s\n' "${RDP_USER}" "${RDP_PASS}" | chpasswd
unset RDP_PASS

# 4. Configure XFCE session for xrdp and fix Ubuntu's ssl-cert permission quirk

# On Ubuntu Server, xrdp does not know which desktop environment to start when a user logs in over RDP. 
# By default, Ubuntu's /etc/xrdp/startwm.sh looks for a window manager, fails to find GNOME 
# and drops onto a solid black or teal screen with a frozen mouse cursor and no taskbar or menus

# When xrdp authenticates your user, it checks the user's home directory (~/.xsession) before falling 
# back to system defaults. Writing xfce4-session into /home/<user>/.xsession (and making sure that file 
# is owned by <user>:<user>) tells xrdp explicitly: "Start the XFCE desktop manager for this user."

echo "xfce4-session" > "/home/${RDP_USER}/.xsession"
chown "${RDP_USER}:${RDP_USER}" "/home/${RDP_USER}/.xsession"
chmod 644 "/home/${RDP_USER}/.xsession"

# What it fixes: RDP encrypts your screen session using TLS certificates. On Ubuntu, xrdp defaults to 
# using the system's built-in snakeoil TLS private key (/etc/ssl/private/ssl-cert-snakeoil.key), which 
# is owned by the ssl-cert group.

# Why it breaks without this line: By default, Ubuntu's xrdp package installs the xrdp daemon user 
# without adding it to the ssl-cert group. When you try to connect with your RDP client, xrdp tries to 
# read the private key, hits a Permission denied error in /var/log/xrdp.log, and drops your connection 
# immediately. Adding xrdp to ssl-cert gives it read access to that key.
adduser xrdp ssl-cert
systemctl enable xrdp
systemctl restart xrdp








