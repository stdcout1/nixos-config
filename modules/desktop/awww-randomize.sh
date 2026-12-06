#!/bin/bash

# This script will randomly go through the files of a directory, setting it
# up as the wallpaper at regular intervals
#
# NOTE: this script is in bash (not posix shell), because the RANDOM variable
# we use is not defined in posix

if [[ $# -lt 1 ]] || [[ ! -d $1 ]]; then
	echo "Usage:
	$0 <dir containing images>"
	exit 1
fi

# Edit below to control the images transition
export AWWW_TRANSITION_FPS=60
export AWWW_TRANSITION_STEP=2

# This controls (in seconds) when to switch to the next image
INTERVAL=300

while true; do
	# An empty directory used to spin this loop at 100% CPU forever (the inner
	# `while read` never ran). Bail out and retry later instead.
	if ! find "$1" -maxdepth 1 -type f -print -quit | grep -q .; then
		echo "awww-randomize: no images in $1, sleeping ${INTERVAL}s" >&2
		sleep $INTERVAL
		continue
	fi

	find "$1" -maxdepth 1 -type f \
		| while read -r img; do
			echo "$((RANDOM % 1000)):$img"
		done \
		| sort -n | cut -d':' -f2- \
		| while read -r img; do
			awww img "$img"
			sleep $INTERVAL
		done
done
