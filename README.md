# linux-fundamentals-project- 70182481

Portfolio website of **Shoaib Rafiq** — a 4th-semester BS Robotics & Artificial
Intelligence student at the University of Lahore — deployed and hardened on an
AWS EC2 Ubuntu server as a Docker container.

- GitHub repository: https://github.com/ShoaibRafiq21/myportfoliosite.git
- Live website: `http://52.64.68.126/` (public IP of the EC2 instance; it can
  change if the instance is stopped and started again, so check the EC2 console
  before the viva)

## Project overview

- Static 4-page portfolio (Home, About, Projects, Contact) with one stylesheet,
  light/dark themes, a typewriter hero line, a tech marquee, animated skill
  bars, a learning timeline and richer project cards.
- Packaged into a Docker image based on `nginx:alpine` and served on port 80.
- Deployed on a hardened Ubuntu EC2 instance (SSH key login only, UFW firewall).
- Routine work automated with three Bash scripts and cron jobs.

## Repository structure

```
myportfoliosite/
├── site/
│   ├── index.html          Home page (name + introduction + skills)
│   ├── about.html          Education, journey timeline and interests
│   ├── projects.html       Two projects with short descriptions
│   ├── contact.html        Email and GitHub links
│   ├── style.css           Single stylesheet (light + dark theme)
│   ├── script.js           Theme toggle, typewriter and scroll reveal
│   ├── health.txt          Contains "OK" (used by healthcheck.sh)
│   └── images/             Profile and project illustrations
├── scripts/
│   ├── deploy.sh           Build image, replace container, run health check
│   ├── healthcheck.sh      Check /health.txt returns HTTP 200
│   └── backup.sh           Back up the site folder, keep last 3 backups
├── evidence/               Command outputs and Lynis report (no secrets)
├── Dockerfile
├── .dockerignore
├── .gitignore
└── README.md
```

## Build and run the container

Run these commands from the repository root (Docker must be installed and your
user must be in the `docker` group):

```bash
# Build the image with a version tag
docker build -t portfolio-site:1.0 .

# Verify the image exists
docker images

# Run the container: named, auto-restart, only port 80 published
docker run -d --name portfolio --restart unless-stopped -p 80:80 portfolio-site:1.0

# Check that it is running
docker ps

# Verify nginx serves the site and the health file
curl -I http://localhost/
curl -I http://localhost/health.txt
```

Open `http://<PUBLIC_IP>` in a browser to view the portfolio.

## Deploy on EC2

```bash
# 1. Connect to the server from your own machine
ssh -i ~/.ssh/firstkey.pem ubuntu@<PUBLIC_IP>

# 2. Clone the repository on the EC2 instance
git clone https://github.com/ShoaibRafiq21/myportfoliosite.git
cd myportfoliosite

# 3. Make the scripts executable
chmod 750 scripts/*.sh

# 4. Deploy with the automation script (builds, replaces container, health check)
./scripts/deploy.sh 1.0

# 5. Test from the outside
curl -I http://<PUBLIC_IP>/health.txt
```

## Scripts

| Script | What it does | Exit codes |
|---|---|---|
| `scripts/deploy.sh [TAG]` | Builds `portfolio-site:<TAG>`, stops and removes the old `portfolio` container, starts the new one, and calls `healthcheck.sh` with up to 10 retries while nginx starts. | 0 ok, 1 health check failed, 2 bad input/environment, 3 build failed, 4 container failed |
| `scripts/healthcheck.sh [URL]` | Requests `/health.txt` with `curl`; 200 = healthy. Appends one dated line per run to `~/logs/healthcheck.log`. | 0 healthy, 1 unhealthy, 2 bad input |
| `scripts/backup.sh [DIR]` | Creates `~/backups/site-backup-<timestamp>.tar.gz` from the site folder and keeps the 3 newest archives. | 0 ok, 1 backup failed, 2 bad input |

## Cron jobs

```cron
# Every 5 minutes: health check, output appended to a log file
*/5 * * * * /home/ubuntu/myportfoliosite/scripts/healthcheck.sh >> /home/ubuntu/logs/healthcheck-cron.log 2>&1

# Every night at 02:00: backup, output appended to a log file
0 2 * * * /home/ubuntu/myportfoliosite/scripts/backup.sh >> /home/ubuntu/logs/backup-cron.log 2>&1
```

Make sure `/home/ubuntu/logs` exists before the cron jobs run.

## Hardening measures

Applied to the EC2 Ubuntu server (command outputs in `evidence/`):

1. System updated and automatic security updates enabled with
   `unattended-upgrades` (`20auto-upgrades` set to `1`, service enabled).
2. SSH restricted: `PermitRootLogin no` and `PasswordAuthentication no`, plus
   `X11Forwarding no`, `AllowTcpForwarding no`, `AllowAgentForwarding no`,
   `MaxAuthTries 3`, `MaxSessions 2`, `ClientAliveCountMax 2`,
   `TCPKeepAlive no` and `LogLevel VERBOSE` (key login tested before and after).
3. UFW enabled: default deny incoming, allow outgoing, allow SSH (22) and
   HTTP (80) only.
4. Only the needed ports are open; Docker publishes only port 80. Docker
   bypasses UFW rules, so ports are checked with `ss -tulpn` and `docker ps`.
5. Unnecessary packages removed (`modemmanager`, `open-vm-tools`, `fwupd`,
   `udisks2`, `ubuntu-fan`, plus orphaned dependencies via `apt-get autoremove
   --purge`) and unused services disabled/masked (`multipathd`, `apport`,
   `pollinate`). Reasons: no modem or VMware tools on EC2, firmware updates are
   handled by AWS, headless server has no removable disks, single EBS volume
   needs no multipath, crash reporting and entropy seeding are not needed.
6. SSH login monitoring: failed logins and most active source addresses
   extracted from the auth log with `grep`, `awk`, `sort`, `uniq -c` and
   `journalctl -u ssh`.
7. Least privilege: `.pem` key file permission restricted on the laptop
   (`icacls`, equivalent of 400), scripts 750, no secrets in the repository or
   the Docker image.
8. Lynis audit run (hardening index 73) and suggestions applied: SSH hardening
   (SSH-7408) and default `UMASK 027` in `/etc/login.defs` (AUTH-9328). The
   full report is saved as `evidence/lynis-report.dat`.

## Evidence

The `evidence/` folder holds command outputs used in the report and viva:

- `r1-ec2.txt` — user, hostname, OS, Docker version, security group summary
- `r2-docker.txt` — images, running container, `curl -I` for the site and health file
- `r3-scripts-cron.txt` — crontab, script permissions, test runs and exit codes
- `r4-01-updates.txt` — updates and unattended-upgrades configuration
- `r4-02-ssh.txt` — effective SSH settings (`sshd -T`) and hardening file
- `r4-03-04-firewall-ports.txt` — `ufw status verbose`, `ss -tulpn`, `docker ps`
- `r4-05-services.txt` — removed packages and disabled services
- `r4-06-login-monitoring.txt` — failed-login pipeline output
- `r4-07-least-privilege.txt` — permissions, ignore files and image contents
- `r4-08-lynis.txt` — Lynis hardening index and applied suggestions
- `lynis-report.dat` — full Lynis report

It never contains the `.pem` key, passwords or any other secret.

## Notes

- Replace ` 70182481` with the actual roll number before submission and rename
  the GitHub repository to `myportfoliosite` if the
  instructor requires that naming.
- The contact page uses `Babuchaudhary7576888@gmail.com` and `github.com/ShoaibRafiq21`.
- Never commit the `.pem` key file; it is excluded by `.gitignore` and
  `.dockerignore`.
