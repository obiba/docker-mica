#!/bin/bash

CONF=$MICA_HOME/conf/application-prod.yml

# Replace every occurrence of search with value in application-prod.yml, literally: both go through
# ENVIRON and index(), so any character in them (, / | & \) is written as is.
replace_literal () {
	S="$1" V="$2" awk '{
		s = $0; out = ""
		while ((i = index(s, ENVIRON["S"])) > 0) {
			out = out substr(s, 1, i - 1) ENVIRON["V"]
			s = substr(s, i + length(ENVIRON["S"]))
		}
		print out s
	}' "$CONF" > /tmp/application-prod.yml && mv -f /tmp/application-prod.yml "$CONF"
}

# Set "key:" under the top-level "section:" to value, as a YAML single-quoted scalar, so values with
# ": ", " #" or quotes stay one string.
set_yaml_value () {
	S="$1" K="$2" V="'${3//\'/\'\'}'" awk '
		/^[^ \t#]/ { insec = (index($0, ENVIRON["S"] ":") == 1) }
		insec && match($0, "^[ \t]+" ENVIRON["K"] ":") { print substr($0, 1, RLENGTH) " " ENVIRON["V"]; next }
		{ print }
	' "$CONF" > /tmp/application-prod.yml && mv -f /tmp/application-prod.yml "$CONF"
}

# Legacy parameters
if [ -n "$MONGO_PORT_27017_TCP_ADDR" ]
then
	MONGO_HOST=$MONGO_PORT_27017_TCP_ADDR
fi
if [ -n "$MONGO_PORT_27017_TCP_PORT" ]
then
  MONGO_PORT=$MONGO_PORT_27017_TCP_PORT
fi
if [ -n "$OPAL_PORT_8443_TCP_ADDR" ]
then
	OPAL_HOST=$OPAL_PORT_8443_TCP_ADDR
fi
if [ -n "$OPAL_PORT_8443_TCP_PORT" ]
then
  OPAL_PORT=$OPAL_PORT_8443_TCP_PORT
fi
if [ -n "$AGATE_PORT_8444_TCP_ADDR" ]
then
	AGATE_HOST=$AGATE_PORT_8444_TCP_ADDR
fi
if [ -n "$AGATE_PORT_8444_TCP_PORT" ]
then
  AGATE_PORT=$AGATE_PORT_8444_TCP_PORT
fi

# Configure administrator password
adminpw=$(java -jar /usr/share/mica2/tools/lib/obiba-password-hasher-*-cli.jar "$MICA_ADMINISTRATOR_PASSWORD")
cat $MICA_HOME/conf/shiro.ini | sed -e "s|^administrator\s*=.*,|administrator=\"$adminpw\",|" > /tmp/shiro.ini && \
    mv /tmp/shiro.ini $MICA_HOME/conf/shiro.ini

# Configure anonymous password
anonympw=$(java -jar /usr/share/mica2/tools/lib/obiba-password-hasher-*-cli.jar "$MICA_ANONYMOUS_PASSWORD")
cat $MICA_HOME/conf/shiro.ini | sed -e "s|^anonymous\s*=.*|anonymous=\"$anonympw\"|" > /tmp/shiro.ini && \
    mv /tmp/shiro.ini $MICA_HOME/conf/shiro.ini

# Configure MongoDB
if [ -n "$MONGODB_URI" ]
then
	replace_literal localhost:27017/mica "$MONGODB_URI"
elif [ -n "$MONGO_HOST" ]
	then
  MGP=27017
	if [ -n "$MONGO_PORT" ]
	then
		MGP=$MONGO_PORT
	fi
	MGURI="$MONGO_HOST:$MGP"
	MGDB=mica
	if [ -n "$MONGO_DB" ]
	then
		MGDB=$MONGO_DB
	fi
	if [ -n "$MONGO_USER" ] && [ -n "$MONGO_PASSWORD" ]
	then
		MGURI="$MONGO_USER:$MONGO_PASSWORD@$MGURI/$MGDB?authSource=admin"
	else
		MGURI="$MGURI/$MGDB"
	fi
	replace_literal localhost:27017/mica "$MGURI"
fi

# Configure Opal
if [ -n "$OPAL_URL" ]
	then
	set_yaml_value opal url "$OPAL_URL"
elif [ -n "$OPAL_HOST" ]
	then
	OPAL_URL="http://$OPAL_HOST:${OPAL_PORT:-8080}"
	set_yaml_value opal url "$OPAL_URL"
fi

# Configure Opal credentials
if [ -n "$OPAL_USERNAME" ]
	then
	set_yaml_value opal username "$OPAL_USERNAME"
fi
if [ -n "$OPAL_PASSWORD" ]
	then
	set_yaml_value opal password "$OPAL_PASSWORD"
fi

# Configure Agate
if [ -n "$AGATE_URL" ]
	then
	set_yaml_value agate url "$AGATE_URL"
elif [ -n "$AGATE_HOST" ]
	then
	AGATE_URL="http://$AGATE_HOST:${AGATE_PORT:-8081}"
	set_yaml_value agate url "$AGATE_URL"
fi
