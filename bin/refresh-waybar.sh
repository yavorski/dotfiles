#!/usr/bin/env bash

# Reload all modules - Redraw flicker
# pkill -SIGUSR2 waybar

# pacman update
pkill -RTMIN+8 waybar

# disk updates - will not work - the built-in modules supports signals only on click
pkill -RTMIN+12 waybar
pkill -RTMIN+16 waybar
