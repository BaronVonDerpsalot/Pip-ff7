@echo off
rem Runs the fancy world trial (THE-104) in the Forward+ renderer without touching project.godot:
rem --rendering-method overrides the project's Compatibility setting for this run only.
rem Keypad 1 / 3 / 7 / 9 (or the d-pad left / down / up / right) toggle SSAO, volumetric fog, SDFGI, depth of field.
set GODOT=C:\Games\Godot\Godot_v4.7.2-stable_win64_console.exe
"%GODOT%" --rendering-method forward_plus --path "%~dp0.." res://scenes/fancy_world_test.tscn
pause
