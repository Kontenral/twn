#!/usr/bin/env bash
#List us user's processes
USER_ID=$(id -un)
echo "User id is: $USER_ID"

read -p "To sort by memomry usage, press m, to sort by cpu usage, press :" SORT_KEY
read -p "How many processes do you want to see? " NUM_PROCESSES

# Sort by MEM or CPU
if [[ "$SORT_KEY" == "m" ]]; then
    SORT_KEY="pmem"
elif [[ "$SORT_KEY" == "c" ]]; then
    SORT_KEY="pcpu"
else
    echo "Invalid input. Defaulting to sorting by memory usage."
    SORT_KEY="pmem"
fi

ps -o pid,pcpu,pmem,command -U $USER -u $USER --sort -"$SORT_KEY" | head -n "$(($NUM_PROCESSES+1))"