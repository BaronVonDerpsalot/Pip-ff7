#!/bin/bash
# Bakes a district's map, and checks the race round it:  scratch/looks/bake.sh reach
NODE_PATH=$(npm root -g) node tools/town_map/bake.js tools/town_map/maps/$1.json data/town_maps/$1.json && python3 tools/town_map/lap.py data/town_maps/$1.json | tail -4
