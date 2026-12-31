#!/bin/bash

CPU_LIMIT=${CPU_LIMIT:-80}     # percent
MEM_LIMIT=${MEM_LIMIT:-80}     # percent
DISK_LIMIT=${DISK_LIMIT:-80}   # percent
PROC_LIMIT=${PROC_LIMIT:-500}  # number of processes
LOG_FILE=${LOG_FILE:-system_health.log}

status=0

log() {
    echo "$(date '+%F %T') $*" | tee -a "$LOG_FILE"
}

check() {  # name value limit unit
    if [ "$2" -gt "$3" ]; then
        log "ALERT: $1 is $2$4 (limit $3$4)"
        status=1
    else
        log "OK: $1 is $2$4"
    fi
}

# Prints "busy total" CPU time from /proc/stat
cpu_times() {
    awk '/^cpu /{idle=$5+$6; total=0; for(i=2;i<=9;i++) total+=$i; print total-idle, total}' /proc/stat
}

read -r busy1 total1 <<< "$(cpu_times)"
sleep 1
read -r busy2 total2 <<< "$(cpu_times)"
delta=$((total2 - total1))
cpu=$(( delta > 0 ? 100 * (busy2 - busy1) / delta : 0 ))
check "CPU usage" "$cpu" "$CPU_LIMIT" "%"

mem=$(awk '/^MemTotal/{t=$2} /^MemAvailable/{a=$2} END{printf "%d", (t-a)*100/t}' /proc/meminfo)
check "Memory usage" "$mem" "$MEM_LIMIT" "%"

while read -r used mount; do
    check "Disk usage on $mount" "${used%\%}" "$DISK_LIMIT" "%"
done < <(df -P -x tmpfs -x devtmpfs -x squashfs 2>/dev/null | awk 'NR>1{print $5, $6}')

procs=$(ps -e --no-headers | wc -l)
check "Running processes" "$procs" "$PROC_LIMIT" ""

log "Top 5 processes by CPU:"
ps -eo pid,comm,%cpu,%mem --sort=-%cpu | head -n 6 | tee -a "$LOG_FILE"

exit "$status"
