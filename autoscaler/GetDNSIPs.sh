#!/bin/sh
#: Name:        GetDNSIPs.sh
#: Purpose:     This script will get a list of all ip addresses registered and active with the DNS provider
#: Author:      Peter Winter
#: Date:        16/12/2026
#: Version:     1.0
#:
#: Usage:       GetDNSIPs.sh [options]
#:              GetDNSIPs.sh [-h|--help]
###################################################################################
# License Agreement:
# This file is part of The Wintersys Agile Deployment Toolkit.
# The Agile Deployment Toolkit is free software: you can redistribute it and/or modify
# it under the terms of the GNU General Public License as published by
# the Free Software Foundation, either version 3 of the License, or
# (at your option) any later version.
# The Agile Deployment Toolkit is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
# You should have received a copy of the GNU General Public License
# along with The Agile Deployment Toolkit.  If not, see <http://gnu.org>.
if [ -r /home/homedir.dat ]; then
        HOME="$(cat /home/homedir.dat)"
        [ -r "${HOME}/utilities/config/Environment.sh" ] && . "${HOME}/utilities/config/Environment.sh"

if [ "${1}" = "-h" ] || [ "${1}" = "--help" ]
then
        "${GREP:-grep}" '^#:' "$0" | "${CUT:-cut}" -c 4-
        exit 0
fi

fi

if [ "$(${HOME}/services/datastore/config/wrapper/ListFromDatastore.sh "config" "INSTALLED_SUCCESSFULLY")" = "" ]
then
	exit
fi

WEBSITE_URL="$(${HOME}/utilities/config/ExtractConfigValue.sh 'WEBSITEURL')"
ALGORITHM="$(${HOME}/utilities/config/ExtractConfigValue.sh 'ALGORITHM')"
CLOUDHOST="$(${HOME}/utilities/config/ExtractConfigValue.sh 'CLOUDHOST')"
DNS_CHOICE="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DNSCHOICE')"
DNS_SECURITY_KEY="$(${HOME}/utilities/config/ExtractConfigValues.sh 'DNSSECURITYKEY' stripped | "${SED}" 's/ /:/g')"
DNS_USERNAME="$(${HOME}/utilities/config/ExtractConfigValue.sh 'DNSUSERNAME')"

#zonename="$(/bin/echo ${WEBSITE_URL} | /usr/bin/awk -F'.' '{$1=""}1' | /bin/sed 's/^ //g' | /bin/sed 's/ /./g')"
#zoneid="$(${HOME}/services/dns/GetZoneID.sh "${zonename}" "${DNS_USERNAME}" "${DNS_SECURITY_KEY}" "${DNS_CHOICE}")"

dnsips=""
#Iterate across all the ip addresses registered with the dns provider
for ip in $(${HOME}/services/dns/GetIPAddresses.sh "${WEBSITE_URL}")
do
	dnsips=${dnsips}${ip}" "
done

dnsips="$(${ECHO} ${dnsips} | ${SED} 's/ $//g')"

"${ECHO}" ${dnsips}
