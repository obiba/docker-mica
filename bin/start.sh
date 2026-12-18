#!/bin/bash

# Legacy parameters
if [ -n "$MONGO_PORT_27017_TCP_ADDR" ]
then
	MONGO_HOST=$MONGO_PORT_27017_TCP_ADDR
fi
if [ -n "$MONGO_PORT_27017_TCP_PORT" ]
then
  MONGO_PORT=$MONGO_PORT_27017_TCP_PORT
fi

# Make sure conf folder is available
if [ ! -d $MICA_HOME/conf ]
	then
	mkdir -p $MICA_HOME/conf
	cp -r /usr/share/mica2/conf/* $MICA_HOME/conf
	# So that application is accessible from outside of docker
	sed s/address:\ localhost//g $MICA_HOME/conf/application-prod.yml > /tmp/application-prod.yml && \
	    mv /tmp/application-prod.yml $MICA_HOME/conf/application-prod.yml
fi

# Make sure plugins folder is available
if [ ! -d $MICA_HOME/plugins ]
	then
	mkdir -p $MICA_HOME/plugins
	cp -r /usr/share/mica2/plugins/* $MICA_HOME/plugins
else
	# Upgrade the installed plugins to the bundled versions, keeping their settings
	for plugin in /usr/share/mica2/plugins/*/; do
		name=$(basename $plugin)
		# installed versions of the same plugin (folders are named <plugin>-<version>)
		installed=$(ls -d $MICA_HOME/plugins/${name%-*}-*/ 2>/dev/null | xargs -r -n1 basename | sort -V | tail -1)
		# skip a plugin that is not installed (e.g. uninstalled) or not older than the bundled one
		if [ -n "$installed" ] && [ "$(printf '%s\n' "$installed" "$name" | sort -V | tail -1)" == "$name" ] && [ "$installed" != "$name" ]
			then
			echo "Upgrading plugin $installed to $name..."
			cp -r $plugin $MICA_HOME/plugins/$name
			for settings in site.properties elasticsearch.yml; do
				[ -f $MICA_HOME/plugins/$installed/$settings ] && cp $MICA_HOME/plugins/$installed/$settings $MICA_HOME/plugins/$name/$settings
			done
		fi
	done
fi

# Upgrade configuration
if [[ -f $MICA_HOME/conf/application.yml && ! -f $MICA_HOME/conf/application-prod.yml ]]
	then
	if grep -q "profiles:" $MICA_HOME/conf/application.yml
		then
			cp $MICA_HOME/conf/application.yml $MICA_HOME/conf/application.yml.5.x
			cat $MICA_HOME/conf/application.yml.5.x | grep -v "profiles:" > $MICA_HOME/conf/application.yml
	fi
	mv -f $MICA_HOME/conf/application.yml $MICA_HOME/conf/application-prod.yml
fi

# Check if 1st run. Then configure database.
if [ -e /opt/mica/bin/first_run.sh ]
    then
    /opt/mica/bin/first_run.sh
    mv /opt/mica/bin/first_run.sh /opt/mica/bin/first_run.sh.done
fi

# Configure Elasticsearch
if [ -n "$ELASTICSEARCH_HOST" ]
then
	/opt/mica/bin/set_elasticsearch.sh
	/opt/mica/bin/set_elasticsearch.sh --watch > /dev/null &
fi

# Start mica
exec /usr/share/mica2/bin/mica2
