#!/system/bin/sh
# Duo GSI touch boost: raise GPU min clock and GPU bus floor while fingers/pen are down,
# release HOLD seconds after the last contact lifts.
MODDIR=${0%/*}
# Magisk runs this with busybox ash, whose grep lacks --line-buffered. Re-run under the
# platform shell (mksh) and use toybox/system tools by absolute path.
if [ -z "$TB_REEXEC" ]; then TB_REEXEC=1 exec /system/bin/sh "$0" "$@"; fi
export PATH=/system/bin:/system/xbin:$PATH
LOG=$MODDIR/boost.log
. "$MODDIR/config.sh"

GPU=/sys/class/kgsl/kgsl-3d0/devfreq/min_freq
GPUBW=/sys/class/devfreq/soc:qcom,gpubw/min_freq

log() { echo "$(date '+%m-%d %H:%M:%S') $*" >> "$LOG"; }
boost()   { echo "$BOOST_GPU_MIN" > $GPU; echo "$BOOST_GPUBW_MIN" > $GPUBW; }
unboost() { echo "$IDLE_GPU_MIN" > $GPU;  echo "$IDLE_GPUBW_MIN" > $GPUBW; }

find_touch() {
  for d in /sys/class/input/event*; do
    [ "$(cat $d/device/name 2>/dev/null)" = "$TOUCH_NAME" ] && { echo /dev/input/${d##*/}; return; }
  done
}

# Wait for boot to finish so we don't fight init/vendor scripts.
[ -z "$TB_INPUT" ] && until [ "$(getprop sys.boot_completed)" = 1 ]; do sleep 5; done
: > "$LOG"

source_events() {
  if [ -n "$TB_INPUT" ]; then cat "$TB_INPUT"
  else /system/bin/getevent -q "$(find_touch)"
  fi
}

while :; do
  dev=$(find_touch); log "start: touch=$dev"
  down=0; boosted=0
  # Only ABS_MT_TRACKING_ID lines (contact down = id, contact up = ffffffff).
  source_events | /system/bin/grep --line-buffered ' 0039 ' | while :; do
    if [ $boosted = 1 ] && [ $down -le 0 ]; then
      if ! read -t "$HOLD" line; then unboost; boosted=0; down=0; continue; fi
    else
      read line || break
    fi
    case "$line" in
      *ffffffff) down=$((down-1)) ;;
      *) down=$((down+1)); [ $boosted = 0 ] && { boost; boosted=1; } ;;
    esac
  done
  unboost
  [ -n "$TB_INPUT" ] && exit 0
  log "event stream ended, restarting in 5s"; sleep 5
done
