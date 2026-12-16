#!/bin/sh

# run check on config
$HOME/.config/mango/scripts/mango_config_checker.sh

# reload
mmsg dispatch reload_config
