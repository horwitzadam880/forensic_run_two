#!/usr/bin/bash
set -euo pipefail

RDP_USER="capture"
CAPTURE_DIR="/home/${RDP_USER}/vm_output"
PROFILE_DIR="/home/${RDP_USER}/chrome-profile"
CONTAINER_OUTPUT_DIR="/home/${RDP_USER}/output"
VPN_USER=$(gcloud secrets versions access latest --secret="vpn-user" --project="hopeful-text-494620-c1")
VPN_PASS=$(gcloud secrets versions access latest --secret="vpn-pass" --project="hopeful-text-494620-c1")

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
apt-get install -y xfce4 dbus-x11 xrdp docker.io auditd audispd-plugins ffmpeg xinput x11-utils gawk chromium-browser openvpn

# 3. Create the RDP user (idempotent) and set password without echoing to logs
if ! id -u "${RDP_USER}" >/dev/null 2>&1; then
  useradd -m -s /bin/bash -G docker,sudo "${RDP_USER}"
else
  usermod -aG docker,sudo "${RDP_USER}"
fi

printf '%s:%s\n' "${RDP_USER}" "${RDP_PASS}" | chpasswd
unset RDP_PASS

mkdir -p "$CAPTURE_DIR" "$PROFILE_DIR" "$CONTAINER_OUTPUT_DIR"
chown -R "${RDP_USER}:${RDP_USER}" "/home/${RDP_USER}"

# setup openvpn
VPN_USER="5KS4wQTnJ8KBXEPU"
VPN_PASS="jSntuNFE7nvJmfJ5n8eSzhA8rRi37oXt"
printf '%s\n%s\n' "$VPN_USER" "$VPN_PASS" > /etc/openvpn/client/auth.txt

chmod 600 /etc/openvpn/client/auth.txt

cat << 'EOF' > /etc/openvpn/client/vpn.conf
# ==============================================================================
# Copyright (c) 2023 Proton AG (Switzerland)
# Email: contact@protonvpn.com
#
# The MIT License (MIT)
#
# Permission is hereby granted, free of charge, to any person obtaining a copy
# of this software and associated documentation files (the "Software"), to deal
# in the Software without restriction, including without limitation the rights
# to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
# copies of the Software, and to permit persons to whom the Software is
# furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all
# copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
# IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
# FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
# AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
# LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR # OTHERWISE, ARISING
# FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS
# IN THE SOFTWARE.
# ==============================================================================

# The server you are connecting to is using a circuit in order to separate entry IP from exit IP
# The same entry IP allows to connect to multiple exit IPs in the same data center.

# If you want to explicitly select the exit IP corresponding to server NL-FREE#15 you need to
# append a special suffix to your OpenVPN username.
# Please use "5KS4wQTnJ8KBXEPU+b:0" in order to enforce exiting through NL-FREE#15.

# If you are a paying user you can also enable the ProtonVPN ad blocker (NetShield) or Moderate NAT:
# Use: "5KS4wQTnJ8KBXEPU+b:0+f1" to enable anti-malware filtering
# Use: "5KS4wQTnJ8KBXEPU+b:0+f2" to additionally enable ad-blocking filtering
# Use: "5KS4wQTnJ8KBXEPU+b:0+nr" to enable Moderate NAT
# Note that you can combine the "+nr" suffix with other suffixes.

client
dev tun
proto udp

remote 89.39.107.113 80
remote 89.39.107.113 1194
remote 89.39.107.113 4569
remote 89.39.107.113 5060
remote 89.39.107.113 51820

remote-random
resolv-retry infinite
nobind

cipher AES-256-GCM

setenv CLIENT_CERT 0
tun-mtu 1500
mssfix 0
persist-key
persist-tun

reneg-sec 0

remote-cert-tls server
auth-user-pass /etc/openvpn/client/auth.txt


<ca>
-----BEGIN CERTIFICATE-----
MIIFnTCCA4WgAwIBAgIUCI574SM3Lyh47GyNl0WAOYrqb5QwDQYJKoZIhvcNAQEL
BQAwXjELMAkGA1UEBhMCQ0gxHzAdBgNVBAoMFlByb3RvbiBUZWNobm9sb2dpZXMg
QUcxEjAQBgNVBAsMCVByb3RvblZQTjEaMBgGA1UEAwwRUHJvdG9uVlBOIFJvb3Qg
Q0EwHhcNMTkxMDE3MDgwNjQxWhcNMzkxMDEyMDgwNjQxWjBeMQswCQYDVQQGEwJD
SDEfMB0GA1UECgwWUHJvdG9uIFRlY2hub2xvZ2llcyBBRzESMBAGA1UECwwJUHJv
dG9uVlBOMRowGAYDVQQDDBFQcm90b25WUE4gUm9vdCBDQTCCAiIwDQYJKoZIhvcN
AQEBBQADggIPADCCAgoCggIBAMkUT7zMUS5C+NjQ7YoGpVFlfbN9HFgG4JiKfHB8
QxnPPRgyTi0zVOAj1ImsRilauY8Ddm5dQtd8qcApoz6oCx5cFiiSQG2uyhS/59Zl
5wqIkw1o+CgwZgeWkq04lcrxhhfPgJZRFjrYVezy/Z2Ssd18s3/FFNQ+2iV1KC2K
z8eSPr50u+l9vEKsKiNGkJTdlWjoDKZM2C15i/h8Smi+PdJlx7WMTtYoVC1Fzq0r
aCPDQl18kspu11b6d8ECPWghKcDIIKuA0r0nGqF1GvH1AmbC/xUaNrKgz9AfioZL
MP/l22tVG3KKM1ku0eYHX7NzNHgkM2JKnBBannImQQBGTAcvvUlnfF3AHx4vzx7H
ahpBz8ebThx2uv+vzu8lCVEcKjQObGwLbAONJN2enug8hwSSZQv7tz7onDQWlYh0
El5fnkrEQGbukNnSyOqTwfobvBllIPzBqdO38eZFA0YTlH9plYjIjPjGl931lFAA
3G9t0x7nxAauLXN5QVp1yoF1tzXc5kN0SFAasM9VtVEOSMaGHLKhF+IMyVX8h5Iu
IRC8u5O672r7cHS+Dtx87LjxypqNhmbf1TWyLJSoh0qYhMr+BbO7+N6zKRIZPI5b
MXc8Be2pQwbSA4ZrDvSjFC9yDXmSuZTyVo6Bqi/KCUZeaXKof68oNxVYeGowNeQd
g/znAgMBAAGjUzBRMB0GA1UdDgQWBBR44WtTuEKCaPPUltYEHZoyhJo+4TAfBgNV
HSMEGDAWgBR44WtTuEKCaPPUltYEHZoyhJo+4TAPBgNVHRMBAf8EBTADAQH/MA0G
CSqGSIb3DQEBCwUAA4ICAQBBmzCQlHxOJ6izys3TVpaze+rUkA9GejgsB2DZXIcm
4Lj/SNzQsPlZRu4S0IZV253dbE1DoWlHanw5lnXwx8iU82X7jdm/5uZOwj2NqSqT
bTn0WLAC6khEKKe5bPTf18UOcwN82Le3AnkwcNAaBO5/TzFQVgnVedXr2g6rmpp9
gdedeEl9acB7xqfYfkrmijqYMm+xeG2rXaanch3HjweMDuZdT/Ub5G6oir0Kowft
lA1ytjXRg+X+yWymTpF/zGLYfSodWWjMKhpzZtRJZ+9B0pWXUyY7SuCj5T5SMIAu
x3NQQ46wSbHRolIlwh7zD7kBgkyLe7ByLvGFKa2Vw4PuWjqYwrRbFjb2+EKAwPu6
VTWz/QQTU8oJewGFipw94Bi61zuaPvF1qZCHgYhVojRy6KcqncX2Hx9hjfVxspBZ
DrVH6uofCmd99GmVu+qizybWQTrPaubfc/a2jJIbXc2bRQjYj/qmjE3hTlmO3k7V
EP6i8CLhEl+dX75aZw9StkqjdpIApYwX6XNDqVuGzfeTXXclk4N4aDPwPFM/Yo/e
KnvlNlKbljWdMYkfx8r37aOHpchH34cv0Jb5Im+1H07ywnshXNfUhRazOpubJRHn
bjDuBwWS1/Vwp5AJ+QHsPXhJdl3qHc1szJZVJb3VyAWvG/bWApKfFuZX18tiI4N0
EA==
-----END CERTIFICATE-----
</ca>

<tls-crypt>
-----BEGIN OpenVPN Static key V1-----
6acef03f62675b4b1bbd03e53b187727
423cea742242106cb2916a8a4c829756
3d22c7e5cef430b1103c6f66eb1fc5b3
75a672f158e2e2e936c3faa48b035a6d
e17beaac23b5f03b10b868d53d03521d
8ba115059da777a60cbfd7b2c9c57472
78a15b8f6e68a3ef7fd583ec9f398c8b
d4735dab40cbd1e3c62a822e97489186
c30a0b48c7c38ea32ceb056d3fa5a710
e10ccc7a0ddb363b08c3d2777a3395e1
0c0b6080f56309192ab5aacd4b45f55d
a61fc77af39bd81a19218a79762c3386
2df55785075f37d8c71dc8a42097ee43
344739a0dd48d03025b0450cf1fb5e8c
aeb893d9a96d1f15519bb3c4dcb40ee3
16672ea16c012664f8a9f11255518deb
-----END OpenVPN Static key V1-----
</tls-crypt>
EOF
chmod 600 /etc/openvpn/client/vpn.conf

# Prevent SSH/RDP lockout (Example: GCP IAP range)
DEFAULT_GW=$(ip route | awk '/default/ {print $3; exit}')
DEFAULT_DEV=$(ip route | awk '/default/ {print $5; exit}')
ip route replace 35.235.240.0/20 via "$DEFAULT_GW" dev "$DEFAULT_DEV"

# Replace UTC time with VPN timezone
timedatectl set-timezone Europe/Amsterdam

systemctl enable --now openvpn-client@vpn

# Setup google ops agent
export PROJECT_NUMBER="999211356122"
export PROJECT_ID="hopeful-text-494620-c1"
export LOG_BUCKET="auditd-worm-logs-dev2"
export LOCATION="us-central1"
export RETENTION_DAYS=1

# 1. Create the custom log bucket
gcloud logging buckets create "$LOG_BUCKET" \
  --location="$LOCATION" \
  --retention-days="$RETENTION_DAYS" \
  --project="$PROJECT_ID"

# 2. Permanently lock it (irreversible)
gcloud logging buckets update "$LOG_BUCKET" \
  --location="$LOCATION" \
  --locked \
  --project="$PROJECT_ID"

# principalSet://storage.googleapis.com/projects/${PROJECT_NUMBER}/locations/${LOCATION}/buckets/${LOG_BUCKET} \

# 3. Route auditd_raw logs into the locked bucket
gcloud logging sinks create auditd-raw-to-locked-bucket \
  "storage.googleapis.com/projects/${PROJECT_NUMBER}/locations/${LOCATION}/buckets/${LOG_BUCKET}" \
  --log-filter='logName:"logs/auditd_raw"' \
  --project="$PROJECT_ID"

curl -sSO https://dl.google.com/cloudagents/add-google-cloud-ops-agent-repo.sh
sudo bash add-google-cloud-ops-agent-repo.sh --also-install

cat <<'CONFIG' > /etc/google-cloud-ops-agent/config.yaml
logging:
  receivers:
    auditd_raw:
      type: files
      include_paths:
        - /var/log/audit/audit.log
  service:
    pipelines:
      auditd_pipeline:
        receivers: [auditd_raw]
CONFIG

systemctl restart google-cloud-ops-agent
 
# Setup auditd

rm -f /etc/audit/rules.d/audit.rules
cp /usr/share/doc/auditd/examples/rules/10-base-config.rules /etc/audit/rules.d/
cp /usr/share/doc/auditd/examples/rules/30-stig.rules /etc/audit/rules.d/

cat <<'RULES' > /etc/audit/rules.d/50-custom.rules
-b 8192

-a always,exit -F arch=b64 -S execve -k capture_exec
-a always,exit -F arch=b32 -S execve -k capture_exec

# Capture artifacts & audit log watches
-w /home/capture/output -p wa -k capture_files
-w /home/capture/vm_output -p wa -k capture_files
-w /home/capture/chrome-profile -p wa -k capture_files
-w /var/log/audit/ -p wa -k audit_tamper
-w /etc/audit/ -p wa -k audit_tamper

RULES

cat <<'RULES' > /etc/audit/rules.d/99-finalize.rules
# Lock rules until reboot
-e 2
RULES

cat <<'CONF' > /etc/audit/auditd.conf
#
# This file controls the configuration of the audit daemon
#
local_events = yes
write_logs = yes
log_file = /var/log/audit/audit.log
log_group = adm
log_format = ENRICHED
flush = INCREMENTAL_ASYNC
freq = 50
max_log_file = 200
num_logs = 20
priority_boost = 4
name_format = NONE
##name = mydomain
max_log_file_action = KEEP_LOGS
space_left = 75
space_left_action = SYSLOG
verify_email = yes
action_mail_acct = root
admin_space_left = 50
admin_space_left_action = SUSPEND
disk_full_action = HALT
disk_error_action = HALT
use_libwrap = yes
##tcp_listen_port = 60
tcp_listen_queue = 5
tcp_max_per_addr = 1
##tcp_client_ports = 1024-65535
tcp_client_max_idle = 0
transport = TCP
krb5_principal = auditd
##krb5_key_file = /etc/audit/audit.key
distribute_network = no
q_depth = 2000
overflow_action = SYSLOG
max_restarts = 10
plugin_dir = /etc/audit/plugins.d
end_of_event_timeout = 2
CONF

if ! grep -q "pam_tty_audit.so" /etc/pam.d/common-session; then
  echo "session required pam_tty_audit.so enable=*" >> /etc/pam.d/common-session
fi

augenrules --load
systemctl enable --now auditd

auditctl -l | grep -E "capture_files|audit_tamper"

# screen recording 

cat <<'RECORDER' > /usr/local/bin/start-screen-rec.sh
#!/usr/bin/env bash
mkdir -p /home/capture/vm_output/screen_recording
TS=$(date -u +"%Y%m%dT%H%M%SZ")
RES=$(xdpyinfo | awk '/dimensions:/ {print $2}')

# Log every X11 keypress, mouse click, and cursor coordinate with UTC timestamps
xinput test-xi2 --root | gawk '{ print strftime("%Y-%m-%dT%H:%M:%S%z"), $0; fflush(); }' \
  > "/home/capture/vm_output/screen_recording/x11_input_${TS}.log" 2>&1 &

# Record entire RDP desktop at its exact active resolution
exec ffmpeg -y \
  -video_size "${RES:-1920x1080}" \
  -framerate 15 \
  -f x11grab \
  -i "${DISPLAY:-:10.0}" \
  -c:v libx264 -preset ultrafast -crf 23 \
  "/home/capture/vm_output/screen_recording/screen_${TS}.mkv" \
  > "/home/capture/vm_output/screen_recording/ffmpeg_${TS}.log" 2>&1
RECORDER
chmod +x /usr/local/bin/start-screen-rec.sh

cat <<'DESKTOP' > /etc/xdg/autostart/screen-recorder.desktop
[Desktop Entry]
Type=Application
Name=Forensic Screen & Input Recorder
Exec=/usr/local/bin/start-screen-rec.sh
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
DESKTOP

# browser set up

echo "[5/5] Adding Chromium forensic launcher helper..."
cat <<'BROWSER' > /usr/local/bin/start-forensic-browser.sh
#!/usr/bin/env bash
mkdir -p /home/capture/output /home/capture/chrome-profile
exec env SSLKEYLOGFILE="/home/capture/capture/sslkeys.log" chromium-browser \
  --remote-debugging-port=9222 \
  --remote-debugging-address=127.0.0.1 \
  --user-data-dir="/home/capture/chrome-profile"
BROWSER
chmod +x /usr/local/bin/start-forensic-browser.sh

# . Configure XFCE session for xrdp and fix Ubuntu's ssl-cert permission quirk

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








