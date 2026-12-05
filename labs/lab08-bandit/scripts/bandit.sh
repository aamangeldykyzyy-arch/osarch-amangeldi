#!/usr/bin/env bash
# bandit.sh - connect to a Bandit level by its number

if [[ $# -ne 1 ]]; then
    echo "usage: $0 <level>" >&2
    exit 1
fi

if [[ ! "$1" =~ ^[0-9]+$ ]]; then
    echo "error: level must be a number, got '$1'" >&2
    exit 1
fi

level="$1"
ssh "bandit${level}@bandit.labs.overthewire.org" -p 2220
