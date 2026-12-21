cd /home/user/Pip-ff7 && tar --exclude=.git --exclude=.godot --exclude='*.import' -cf - lines scripts scenes tests assets/fonts data | tar -xf - -C /tmp/copy
