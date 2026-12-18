#!/bin/bash

#
# Replaces localhost with ELASTICSEARCH_HOST in the site.properties of every
# mica-search-es8 plugin version installed.
#
# With --watch, keeps doing so for a while, to also catch a newer plugin version
# that Mica downloads and installs (with the default settings) at startup.
#

[ -z "$ELASTICSEARCH_HOST" ] && exit 0

patch_all() {
	for file in $MICA_HOME/plugins/mica-search-es8*/site.properties; do
		if [ -f "$file" ] && grep -q localhost "$file"; then
			echo "Modifying $file..."
			sed -i "s/localhost/$ELASTICSEARCH_HOST/g" "$file"
		fi
	done
}

patch_all

if [ "$1" == "--watch" ]; then
	# ponytail: polls for 10 minutes; a plugin started by Mica before being patched needs a restart
	for i in $(seq 600); do
		sleep 1
		patch_all
	done
fi
