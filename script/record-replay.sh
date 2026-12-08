LOG_FILE=$XDG_STATE_HOME/instant-replay.log

if [[ $HOST == "BrianNixDesktop" ]]; then
	timedatectl >> $LOG_FILE ;
	exec gpu-screen-recorder \
		-w DP-1 \
		-c mp4 \
		-q high \
		-cursor yes \
		-a "device:default_output" \
		-a "app-inverse:Firefox" \
		# -a "device:default_input" \
		-r 60 \
		-restart-replay-on-save yes \
		-df yes \
		-sc /home/brian/.config/script/replay.sh \
		-v no \
		-o /home/brian/Videos \
		&>> $LOG_FILE ;
else
	echo "This computer is not allowed to start instant-replay" >> $LOG_FILE ;
fi
