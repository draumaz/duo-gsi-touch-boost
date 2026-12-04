#!/system/bin/sh
echo 257000000 > /sys/class/kgsl/kgsl-3d0/devfreq/min_freq
echo 0 > /sys/class/devfreq/soc:qcom,gpubw/min_freq
