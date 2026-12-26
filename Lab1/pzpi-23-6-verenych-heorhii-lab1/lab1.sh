#!/usr/bin/env bash
# Лабораторна робота №1: команди в порядку виконання (Debian 12).
# Сценарій створює групу devops_team і користувача devuser, запускати в навчальній ВМ.

# --- 00 system
cat /etc/os-release | head -4
uname -srm

# --- 01 tree
mkdir -p ~/devops_lab/app ~/devops_lab/logs ~/devops_lab/config
cat > ~/devops_lab/config/app.conf <<'EOF'
ENVIRONMENT=production
PORT=8080
LOG_LEVEL=debug
MAX_CONNECTIONS=100
EOF
grep -E 'debug|production' ~/devops_lab/config/app.conf
cp ~/devops_lab/config/app.conf ~/devops_lab/app/app.conf.bak
touch ~/devops_lab/logs/app.log
ln -s ~/devops_lab/logs/app.log ~/devops_lab/app.log
ls -lR ~/devops_lab

# --- 02 users
sudo groupadd --system devops_team
sudo useradd --create-home --shell /bin/bash devuser
sudo usermod --append --groups devops_team devuser
getent group devops_team
id devuser
getent passwd devuser

# --- 03 perms
sudo chown -R devuser:devops_team ~/devops_lab
sudo chmod 750 ~/devops_lab
stat -c '%a %A %U:%G %n' ~/devops_lab
sudo chmod u=rwx,g=rx,o= ~/devops_lab
stat -c '%a %A %U:%G %n' ~/devops_lab
ls ~/devops_lab
sudo ls -l ~/devops_lab

# --- 04 process
chmod o+x ~
sudo -u devuser bash -c "nohup bash -c 'while true; do date \"+%F %T\" >> $HOME/devops_lab/logs/timestamp.log; sleep 5; done' >/dev/null 2>&1 &"
sleep 16
pgrep -u devuser -af 'while true'
ps aux | grep '[w]hile true'
sudo cat ~/devops_lab/logs/timestamp.log

# --- 05 top
top -b -n 1 -o %MEM | head -n 20

# --- 06 kill
PID=$(pgrep -u devuser -f 'while true' | head -n 1); echo "PID=$PID"
sudo kill -15 "$PID"
sleep 1
pgrep -u devuser -f 'while true' || echo 'процес завершено сигналом SIGTERM'
if pgrep -u devuser -f 'while true' >/dev/null; then sudo pkill -9 -u devuser -f 'while true'; else echo 'SIGKILL не потрібен'; fi

# --- 07 journal
sudo journalctl -u ssh --no-pager | tail -n 20

# --- 08 errors
sudo journalctl -p err -b --no-pager | tail -n 20

# --- 09 conf
sudo find /etc -type f -name '*.conf' | wc -l
